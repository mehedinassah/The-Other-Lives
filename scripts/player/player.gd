extends CharacterBody2D
class_name Player

# Stage 1 (Master Prompt) - Animation states and transitions.
# The player now has distinct poses for idle, walk, jump, fall, land,
# crouch, dodge, attack, hurt and death. Pose frames are TEMPORARY
# PLACEHOLDER pixel art (see assets/make_pose_sprites.py) - proper
# hand-drawn poses can replace them later with the same filenames.
#
# Combat rules, as set by the user 2026-12-06:
# - Block: hold L / right mouse, max 1 second per hold. While the shield
#   is up and you face the attacker, a normal enemy hit does NO damage.
#   After 1 second the shield breaks and you cannot block again for 1 second.
# - Dodge: Shift / K + a direction (D+Shift right, A+Shift left).
#   You dash a few blocks and pass THROUGH enemies in the way.
#   Dodge before the attack lands: no damage.
#   Dodge while an attack is already swinging: half damage.
# - Crouch: hold S / Down. Smaller hitbox, cannot move / jump / attack
#   while crouched. Used to duck under horizontal attacks (Stage 4).

@export var speed: float = 220.0
@export var jump_velocity: float = -420.0
@export var acceleration: float = 1400.0
@export var friction: float = 1800.0
@export var attack_damage: int = 1
@export var attack_cooldown: float = 0.35
@export var attack_duration: float = 0.15
@export var dodge_speed: float = 580.0
@export var dodge_duration: float = 0.25
@export var dodge_cooldown: float = 0.8
@export var block_max_time: float = 1.0
@export var block_cooldown: float = 1.0
@export var max_health: int = 5

const IDLE_TEX: Texture2D = preload("res://assets/sprites/player.png")
const WALK_A_TEX: Texture2D = preload("res://assets/sprites/player_walk_a.png")
const WALK_B_TEX: Texture2D = preload("res://assets/sprites/player_walk_b.png")
const JUMP_TEX: Texture2D = preload("res://assets/sprites/player_jump.png")
const FALL_TEX: Texture2D = preload("res://assets/sprites/player_fall.png")
const CROUCH_TEX: Texture2D = preload("res://assets/sprites/player_crouch.png")
const DODGE_TEX: Texture2D = preload("res://assets/sprites/player_dodge.png")
const ATTACK_TEX: Texture2D = preload("res://assets/sprites/player_attack.png")
const HURT_TEX: Texture2D = preload("res://assets/sprites/player_hurt.png")
const DEAD_TEX: Texture2D = preload("res://assets/sprites/player_dead.png")

var health: int = 5
var facing: float = 1.0
var is_blocking: bool = false
var is_dodging: bool = false
var is_crouching: bool = false
var is_dead: bool = false
var _cooldown_timer: float = 0.0
var _attack_timer: float = 0.0
var _dodge_timer: float = 0.0
var _dodge_cooldown_timer: float = 0.0
var _dodge_direction: float = 1.0
var _dodge_was_late: bool = false
var _invuln_timer: float = 0.0
var _flash_timer: float = 0.0
var _block_timer: float = 1.0
var _block_cooldown_timer: float = 0.0
var _was_blocking: bool = false
var _half_damage_accum: float = 0.0
var _anim_timer: float = 0.0
var _walk_frame: bool = false
var _land_timer: float = 0.0
var _death_timer: float = 0.0
var _was_in_air: bool = false
var _fall_velocity: float = 0.0
var _hit_bodies: Array = []
var _spawn_position: Vector2 = Vector2.ZERO

@onready var sprite: Sprite2D = $Visual
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var crouch_collision_shape: CollisionShape2D = $CrouchCollisionShape2D
@onready var sword_area: Area2D = $SwordArea
@onready var sword_visual: Sprite2D = $SwordArea/SwordVisual
@onready var block_visual: Sprite2D = $BlockVisual
@onready var hp_label: Label = $HpLabel

func _ready() -> void:
	health = max_health
	_block_timer = block_max_time
	_spawn_position = global_position
	sword_area.monitoring = false
	sword_visual.visible = false
	block_visual.visible = false
	sword_area.body_entered.connect(_on_sword_body_entered)
	_update_hp_label()

func _physics_process(delta: float) -> void:
	# Dead: lie flat briefly, then respawn. No input while dead,
	# but gravity still applies - a body that dies in the air must
	# fall to the ground instead of floating where it died.
	if is_dead:
		_death_timer -= delta
		if not is_on_floor():
			velocity.y += get_gravity().y * delta
		move_and_slide()
		_update_animation(delta)
		if _death_timer <= 0.0:
			_respawn()
		return
	# Fall out of the world: respawn at the start, with full health.
	if global_position.y > 900.0:
		_respawn()
		return

	var was_on_floor: bool = is_on_floor()
	if not was_on_floor:
		velocity.y += get_gravity().y * delta
		_fall_velocity = velocity.y

	# Timers.
	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta
	if _dodge_cooldown_timer > 0.0:
		_dodge_cooldown_timer -= delta
	if _block_cooldown_timer > 0.0:
		_block_cooldown_timer -= delta
	if _invuln_timer > 0.0:
		_invuln_timer -= delta
	if _land_timer > 0.0:
		_land_timer -= delta
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			sprite.modulate = Color(1, 1, 1, 1)
	if _attack_timer > 0.0:
		_attack_timer -= delta
		if _attack_timer <= 0.0:
			_end_attack()

	# Crouch - hold S / Down, on the ground, not dodging / blocking.
	is_crouching = Input.is_action_pressed("crouch") and is_on_floor() and not is_dodging and not is_blocking
	_update_collision_shape()

	# Block - hold L or right mouse, max 1 second. Stand still, no attack.
	var want_block: bool = Input.is_action_pressed("block") and is_on_floor() and not is_dodging and not is_crouching and _block_cooldown_timer <= 0.0
	if want_block:
		if not _was_blocking:
			_block_timer = block_max_time
		_block_timer -= delta
		if _block_timer <= 0.0:
			is_blocking = false
			_block_timer = block_max_time
			_block_cooldown_timer = block_cooldown
		else:
			is_blocking = true
	else:
		is_blocking = false
		if _was_blocking:
			_block_timer = block_max_time
	_was_blocking = is_blocking
	block_visual.visible = is_blocking
	if is_blocking:
		block_visual.position = Vector2(20.0 * facing, -24.0)
		var remaining: float = clampf(_block_timer / block_max_time, 0.0, 1.0)
		block_visual.modulate = Color(1, 1, 1, 0.4 + 0.6 * remaining)

	# Dodge - Shift or K + direction. D+Shift dodges right, A+Shift left.
	if Input.is_action_just_pressed("dodge") and _dodge_cooldown_timer <= 0.0 and is_on_floor() and not is_dodging and not is_blocking and not is_crouching:
		is_dodging = true
		_dodge_timer = dodge_duration
		_dodge_cooldown_timer = dodge_cooldown
		_dodge_direction = facing
		var dodge_input: float = Input.get_axis("move_left", "move_right")
		if dodge_input != 0.0:
			_dodge_direction = 1.0 if dodge_input > 0.0 else -1.0
		_dodge_was_late = _is_any_enemy_striking()
		_set_enemies_passable(true)

	if is_dodging:
		_dodge_timer -= delta
		velocity.x = _dodge_direction * dodge_speed
		if _dodge_timer <= 0.0:
			is_dodging = false
			_set_enemies_passable(false)
	else:
		# Jump - only from the floor, not while blocking or crouching.
		if Input.is_action_just_pressed("jump") and is_on_floor() and not is_blocking and not is_crouching:
			velocity.y = jump_velocity
		# Left / right movement. No movement while blocking or crouching.
		var direction: float = Input.get_axis("move_left", "move_right")
		if is_blocking or is_crouching:
			velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		elif direction != 0.0:
			velocity.x = move_toward(velocity.x, direction * speed, acceleration * delta)
			facing = 1.0 if direction > 0.0 else -1.0
			sprite.scale.x = facing
		else:
			velocity.x = move_toward(velocity.x, 0.0, friction * delta)

		# Sword attack - J or left mouse click. Not while blocking, dodging or crouching.
		# Air attacks are allowed: jumping over an enemy and slashing down is a real option.
		if Input.is_action_just_pressed("attack") and _cooldown_timer <= 0.0 and not is_blocking and not is_crouching:
			_start_attack()

	_was_in_air = not was_on_floor
	move_and_slide()

	# Landing: a short squash when we hit the ground after falling.
	if _was_in_air and is_on_floor():
		_land_timer = 0.14 if _fall_velocity > 350.0 else 0.08
		_fall_velocity = 0.0

	_update_animation(delta)

func _update_collision_shape() -> void:
	# Crouching swaps to the smaller hitbox so horizontal attacks can
	# pass over. Two separate shapes are toggled instead of resizing
	# one shape every frame - resizing a live physics shape every
	# frame is unreliable and was a suspect in the frozen-in-air bug.
	collision_shape.disabled = is_crouching
	crouch_collision_shape.disabled = not is_crouching

func _update_animation(delta: float) -> void:
	# Pose priority: dead > land squash > dodge > attack > hurt > block >
	# crouch > jump / fall > walk > idle. One pose at a time, so the
	# body always tells you what the character is doing.
	sprite.position = Vector2(0, -24)
	if is_dead:
		sprite.texture = DEAD_TEX
		sprite.position = Vector2(0, -12)
		return
	# Landing squash: wide and short for a moment, then back to normal.
	if _land_timer > 0.0:
		sprite.scale = Vector2(facing * 1.15, 0.85)
		sprite.texture = IDLE_TEX
		return
	sprite.scale = Vector2(facing, 1.0)
	if is_dodging:
		sprite.texture = DODGE_TEX
	elif _attack_timer > 0.0:
		sprite.texture = ATTACK_TEX
	elif _flash_timer > 0.0:
		sprite.texture = HURT_TEX
	elif is_blocking:
		sprite.texture = IDLE_TEX
	elif is_crouching:
		sprite.texture = CROUCH_TEX
	elif not is_on_floor():
		sprite.texture = JUMP_TEX if velocity.y < 0.0 else FALL_TEX
	elif absf(velocity.x) > 20.0:
		_anim_timer -= delta
		if _anim_timer <= 0.0:
			_anim_timer = 0.12
			_walk_frame = not _walk_frame
			sprite.texture = WALK_A_TEX if _walk_frame else WALK_B_TEX
	else:
		sprite.texture = IDLE_TEX
		_anim_timer = 0.0

func is_attacking() -> bool:
	return _attack_timer > 0.0

func _is_any_enemy_striking() -> bool:
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy.has_method("is_striking") and enemy.is_striking():
			return true
	return false

func _set_enemies_passable(passable: bool) -> void:
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy.has_method("set_dodge_passable"):
			enemy.set_dodge_passable(passable)

func _start_attack() -> void:
	_cooldown_timer = attack_cooldown
	_attack_timer = attack_duration
	_hit_bodies.clear()
	sword_area.position = Vector2(28.0 * facing, -24.0)
	sword_visual.scale.x = facing
	sword_area.monitoring = true
	sword_visual.visible = true

func _end_attack() -> void:
	sword_area.monitoring = false
	sword_visual.visible = false

func _on_sword_body_entered(body: Node2D) -> void:
	if body in _hit_bodies:
		return
	if not body.has_method("take_damage"):
		return
	_hit_bodies.append(body)
	body.take_damage(attack_damage, facing)

func take_damage(amount: int, from_direction: float) -> void:
	if is_dead:
		return
	if _invuln_timer > 0.0:
		return
	if is_dodging:
		if not _dodge_was_late:
			return
		_half_damage_accum += float(amount) * 0.5
		if _half_damage_accum >= 1.0:
			var lost: int = int(_half_damage_accum)
			_half_damage_accum -= float(lost)
			health -= lost
			_update_hp_label()
			sprite.modulate = Color(1, 0.4, 0.4, 1)
			_flash_timer = 0.15
			if health <= 0:
				_die()
		return
	if is_blocking and facing == -from_direction:
		velocity.x = from_direction * 120.0
		return
	health -= amount
	_update_hp_label()
	sprite.modulate = Color(1, 0.4, 0.4, 1)
	_flash_timer = 0.15
	velocity.x = from_direction * 220.0
	if health <= 0:
		_die()

func _die() -> void:
	is_dead = true
	_death_timer = 0.8
	is_dodging = false
	is_blocking = false
	_set_enemies_passable(false)
	_end_attack()
	velocity = Vector2.ZERO
	sprite.texture = DEAD_TEX
	sprite.position = Vector2(0, -12)
	hp_label.text = "HP: 0"

func _respawn() -> void:
	health = max_health
	_half_damage_accum = 0.0
	is_dead = false
	global_position = _spawn_position
	velocity = Vector2.ZERO
	is_dodging = false
	is_blocking = false
	is_crouching = false
	_set_enemies_passable(false)
	_attack_timer = 0.0
	_end_attack()
	_invuln_timer = 1.0
	_land_timer = 0.0
	sprite.texture = IDLE_TEX
	sprite.position = Vector2(0, -24)
	sprite.scale = Vector2(facing, 1.0)
	sprite.modulate = Color(1, 1, 1, 1)
	_update_collision_shape()
	_update_hp_label()
	hp_label.text = "HP: %d" % health

func _update_hp_label() -> void:
	hp_label.text = "HP: %d" % health
