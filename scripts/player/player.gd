extends CharacterBody2D
class_name Player

# Phase 1 - Core feel prototype: movement, jump, sword, dodge, block.
# Arash comes next, one small step at a time.
# First pixel-art sprite: a blue knight. Still placeholder art,
# but now a real character shape instead of a plain rectangle.
#
# Combat rules, as set by the user 2026-12-06:
# - Block: hold L / right mouse, max 1 second per hold. While the shield
#   is up and you face the attacker, a normal enemy hit does NO damage.
#   After 1 second the shield breaks and you cannot block again for 1 second.
#   Block only works from the front - an attack from behind still hits.
# - Dodge: Shift / K + a direction (D+Shift right, A+Shift left).
#   You dash a few blocks and pass THROUGH enemies in the way.
#   Dodge before the attack lands: no damage.
#   Dodge while an attack is already swinging: half damage.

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

var health: int = 5
var facing: float = 1.0
var is_blocking: bool = false
var is_dodging: bool = false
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
var _hit_bodies: Array = []
var _spawn_position: Vector2 = Vector2.ZERO

@onready var sprite: Sprite2D = $Visual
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
	# Fall out of the world: respawn at the start, with full health.
	if global_position.y > 900.0:
		_respawn()
		return
	if not is_on_floor():
		velocity.y += get_gravity().y * delta

	# Timers.
	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta
	if _dodge_cooldown_timer > 0.0:
		_dodge_cooldown_timer -= delta
	if _block_cooldown_timer > 0.0:
		_block_cooldown_timer -= delta
	if _invuln_timer > 0.0:
		_invuln_timer -= delta
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			sprite.modulate = Color(1, 1, 1, 1)
	if _attack_timer > 0.0:
		_attack_timer -= delta
		if _attack_timer <= 0.0:
			_end_attack()

	# Block - hold L or right mouse, max 1 second. Stand still, no attack.
	# After 1 second the shield breaks and block is locked for 1 second.
	var want_block: bool = Input.is_action_pressed("block") and is_on_floor() and not is_dodging and _block_cooldown_timer <= 0.0
	if want_block:
		if not _was_blocking:
			_block_timer = block_max_time
		_block_timer -= delta
		if _block_timer <= 0.0:
			# Shield breaks: no block, 1 second cooldown before you can block again.
			is_blocking = false
			_block_timer = block_max_time
			_block_cooldown_timer = block_cooldown
		else:
			is_blocking = true
	else:
		is_blocking = false
		if _was_blocking:
			# Released early: next hold gets a fresh full second.
			_block_timer = block_max_time
	_was_blocking = is_blocking
	block_visual.visible = is_blocking
	if is_blocking:
		block_visual.position = Vector2(20.0 * facing, -24.0)
		# Shield fades as its 1 second runs out, so you can feel it ending.
		var remaining: float = clampf(_block_timer / block_max_time, 0.0, 1.0)
		block_visual.modulate = Color(1, 1, 1, 0.4 + 0.6 * remaining)

	# Dodge - Shift or K + direction. D+Shift dodges right, A+Shift left.
	if Input.is_action_just_pressed("dodge") and _dodge_cooldown_timer <= 0.0 and is_on_floor() and not is_dodging and not is_blocking:
		is_dodging = true
		_dodge_timer = dodge_duration
		_dodge_cooldown_timer = dodge_cooldown
		_dodge_direction = facing
		var dodge_input: float = Input.get_axis("move_left", "move_right")
		if dodge_input != 0.0:
			_dodge_direction = 1.0 if dodge_input > 0.0 else -1.0
		# Was an attack already swinging when we dodged? Then this is a
		# late dodge and a hit during it does half damage. Otherwise the
		# dodge was before the attack, and a hit during it does no damage.
		_dodge_was_late = _is_any_enemy_striking()
		_set_enemies_passable(true)

	if is_dodging:
		_dodge_timer -= delta
		velocity.x = _dodge_direction * dodge_speed
		if _dodge_timer <= 0.0:
			is_dodging = false
			_set_enemies_passable(false)
	else:
		# Jump - only from the floor for now, no double jump in Phase 1.
		if Input.is_action_just_pressed("jump") and is_on_floor() and not is_blocking:
			velocity.y = jump_velocity
		# Left / right movement. No movement while blocking.
		var direction: float = Input.get_axis("move_left", "move_right")
		if is_blocking:
			velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		elif direction != 0.0:
			velocity.x = move_toward(velocity.x, direction * speed, acceleration * delta)
			facing = 1.0 if direction > 0.0 else -1.0
			sprite.scale.x = facing
		else:
			velocity.x = move_toward(velocity.x, 0.0, friction * delta)

		# Sword attack - J or left mouse click. Not while blocking or dodging.
		if Input.is_action_just_pressed("attack") and _cooldown_timer <= 0.0 and not is_blocking:
			_start_attack()

	move_and_slide()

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
	# Brief protection right after respawning.
	if _invuln_timer > 0.0:
		return
	# Dodge: before the attack = no damage, while the attack is swinging = half.
	if is_dodging:
		if not _dodge_was_late:
			return
		# Half damage. Two half-hits add up to 1 HP lost.
		_half_damage_accum += float(amount) * 0.5
		if _half_damage_accum >= 1.0:
			var lost: int = int(_half_damage_accum)
			_half_damage_accum -= float(lost)
			health -= lost
			_update_hp_label()
			sprite.modulate = Color(1, 0.4, 0.4, 1)
			_flash_timer = 0.15
			if health <= 0:
				_respawn()
		return
	# Block: only from the front. from_direction is the knockback direction
	# (away from the attacker), so facing the attacker means facing is
	# the OPPOSITE of from_direction. That sign was the old bug - block
	# never worked because it compared facing == from_direction.
	if is_blocking and facing == -from_direction:
		velocity.x = from_direction * 120.0
		return
	health -= amount
	_update_hp_label()
	sprite.modulate = Color(1, 0.4, 0.4, 1)
	_flash_timer = 0.15
	velocity.x = from_direction * 220.0
	if health <= 0:
		_respawn()

func _respawn() -> void:
	health = max_health
	_half_damage_accum = 0.0
	global_position = _spawn_position
	velocity = Vector2.ZERO
	is_dodging = false
	is_blocking = false
	_set_enemies_passable(false)
	_attack_timer = 0.0
	_end_attack()
	_invuln_timer = 1.0
	sprite.texture = IDLE_TEX
	_update_hp_label()
	hp_label.text = "HP: %d" % health

func _update_hp_label() -> void:
	hp_label.text = "HP: %d" % health
