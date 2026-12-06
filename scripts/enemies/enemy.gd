extends CharacterBody2D
class_name Enemy

# Stage 1 (Master Prompt) - Animation states and transitions.
# The enemy now has distinct poses for idle, walk, windup, strike,
# hurt/stagger and death (lying flat, instead of just vanishing).
# Pose frames are TEMPORARY PLACEHOLDER pixel art - proper art can
# replace them later with the same filenames.
# It patrols, chases the player, and attacks. When the player is close,
# it winds up (yellow), then strikes. The player can dodge through the
# strike, or block it while facing it.

@export var max_health: int = 3
@export var respawn_time: float = 2.0
@export var attack_damage: int = 1
@export var attack_range: float = 90.0
@export var attack_cooldown: float = 2.0
@export var windup_time: float = 0.5
@export var strike_duration: float = 0.15
@export var patrol_speed: float = 45.0
@export var chase_speed: float = 80.0
@export var chase_range: float = 220.0
@export var patrol_left: float = 650.0
@export var patrol_right: float = 1150.0

const IDLE_TEX: Texture2D = preload("res://assets/sprites/enemy.png")
const WALK_A_TEX: Texture2D = preload("res://assets/sprites/enemy_walk_a.png")
const WALK_B_TEX: Texture2D = preload("res://assets/sprites/enemy_walk_b.png")
const WINDUP_TEX: Texture2D = preload("res://assets/sprites/enemy_windup.png")
const STRIKE_TEX: Texture2D = preload("res://assets/sprites/enemy_strike.png")
const HURT_TEX: Texture2D = preload("res://assets/sprites/enemy_hurt.png")
const DEAD_TEX: Texture2D = preload("res://assets/sprites/enemy_dead.png")

var health: int = 3
var _dead: bool = false
var _respawn_timer: float = 0.0
var _spawn_position: Vector2 = Vector2.ZERO
var _flash_timer: float = 0.0
var _attack_cooldown_timer: float = 1.0
var _windup_timer: float = 0.0
var _strike_timer: float = 0.0
var _is_winding_up: bool = false
var _hit_bodies: Array = []
var _player: Node2D = null
var _dodge_passable: bool = false
var _patrol_direction: float = -1.0
var _stagger_timer: float = 0.0
var _anim_timer: float = 0.0
var _walk_frame: bool = false

@onready var visual: Sprite2D = $Visual
@onready var hp_label: Label = $HpLabel
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var attack_area: Area2D = $AttackArea
@onready var attack_visual: Sprite2D = $AttackArea/AttackVisual

func is_striking() -> bool:
	return attack_area.monitoring

func set_dodge_passable(passable: bool) -> void:
	_dodge_passable = passable
	_update_collision()

func _update_collision() -> void:
	collision_shape.set_deferred("disabled", _dead or _dodge_passable)

func _ready() -> void:
	health = max_health
	_spawn_position = global_position
	attack_area.monitoring = false
	attack_visual.visible = false
	attack_area.body_entered.connect(_on_attack_body_entered)
	_update_hp_label()

func _physics_process(delta: float) -> void:
	# Fall out of the world: respawn at the spawn point.
	if global_position.y > 900.0:
		_respawn()
		return
	if _dead:
		_respawn_timer -= delta
		# A body that dies in the air must fall to the ground,
		# not float where it died.
		if not is_on_floor():
			velocity.y += get_gravity().y * delta
		move_and_slide()
		if _respawn_timer <= 0.0:
			_respawn()
		return
	if not is_on_floor():
		velocity.y += get_gravity().y * delta
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0 and not _is_winding_up:
			visual.modulate = Color(1, 1, 1, 1)
	if _stagger_timer > 0.0:
		_stagger_timer -= delta

	# Find the player in the same scene.
	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			_player = get_parent().get_node_or_null("Player")

	# Attack logic: windup, then strike, then cooldown.
	if _attack_cooldown_timer > 0.0:
		_attack_cooldown_timer -= delta
	if _is_winding_up:
		_windup_timer -= delta
		if _windup_timer <= 0.0:
			_is_winding_up = false
			_start_strike()
	elif _strike_timer > 0.0:
		_strike_timer -= delta
		if _strike_timer <= 0.0:
			_end_strike()
	elif _player != null and _attack_cooldown_timer <= 0.0:
		var distance: float = abs(_player.global_position.x - global_position.x)
		var vertical: float = abs(_player.global_position.y - global_position.y)
		if distance < attack_range and vertical < 80.0:
			_is_winding_up = true
			_windup_timer = windup_time
			visual.modulate = Color(1, 0.9, 0.3, 1)

	# Movement: stagger after a hit, stand still while winding up / striking,
	# chase the player when close, otherwise patrol back and forth.
	if _stagger_timer > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
	elif _is_winding_up or _strike_timer > 0.0:
		velocity.x = 0.0
	elif _player != null:
		var to_player: float = _player.global_position.x - global_position.x
		var distance: float = abs(to_player)
		var vertical: float = abs(_player.global_position.y - global_position.y)
		if distance < chase_range and vertical < 80.0:
			var direction: float = 1.0 if to_player > 0.0 else -1.0
			velocity.x = direction * chase_speed
			visual.scale.x = direction
		else:
			if global_position.x <= patrol_left:
				_patrol_direction = 1.0
			elif global_position.x >= patrol_right:
				_patrol_direction = -1.0
			velocity.x = _patrol_direction * patrol_speed
			visual.scale.x = _patrol_direction

	# Pose priority: dead > hurt > windup > strike > walk > idle.
	_update_animation(delta)

	move_and_slide()

func _update_animation(delta: float) -> void:
	visual.position = Vector2(0, -24)
	if _dead:
		visual.texture = DEAD_TEX
		visual.position = Vector2(0, -12)
		return
	if _flash_timer > 0.0:
		visual.texture = HURT_TEX
	elif _is_winding_up:
		visual.texture = WINDUP_TEX
	elif _strike_timer > 0.0:
		visual.texture = STRIKE_TEX
	elif is_on_floor() and absf(velocity.x) > 10.0 and _stagger_timer <= 0.0:
		_anim_timer -= delta
		if _anim_timer <= 0.0:
			_anim_timer = 0.14
			_walk_frame = not _walk_frame
			visual.texture = WALK_A_TEX if _walk_frame else WALK_B_TEX
	else:
		visual.texture = IDLE_TEX
		_anim_timer = 0.0

func _start_strike() -> void:
	_strike_timer = strike_duration
	_hit_bodies.clear()
	var direction: float = 1.0
	if _player != null:
		direction = 1.0 if _player.global_position.x > global_position.x else -1.0
	attack_area.position = Vector2(28.0 * direction, -24.0)
	attack_visual.scale.x = direction
	attack_area.monitoring = true
	attack_visual.visible = true
	visual.modulate = Color(1, 0.55, 0.2, 1)

func _end_strike() -> void:
	attack_area.monitoring = false
	attack_visual.visible = false
	visual.modulate = Color(1, 1, 1, 1)
	_attack_cooldown_timer = attack_cooldown

func _on_attack_body_entered(body: Node2D) -> void:
	if body in _hit_bodies:
		return
	if not body.has_method("take_damage"):
		return
	_hit_bodies.append(body)
	var direction: float = 1.0 if body.global_position.x > global_position.x else -1.0
	body.take_damage(attack_damage, direction)

func take_damage(amount: int, from_direction: float) -> void:
	if _dead:
		return
	health -= amount
	_update_hp_label()
	visual.modulate = Color(1.8, 1.8, 1.8, 1)
	_flash_timer = 0.12
	# A hit staggers it and interrupts a wind-up, so sword hits feel strong.
	_stagger_timer = 0.25
	if _is_winding_up:
		_is_winding_up = false
		_attack_cooldown_timer = 1.0
	velocity.x = from_direction * 160.0
	if health <= 0:
		_die()

func _die() -> void:
	_dead = true
	_is_winding_up = false
	_end_strike()
	_respawn_timer = respawn_time
	# Lie flat on the ground for the respawn delay, instead of vanishing.
	visual.visible = true
	visual.texture = DEAD_TEX
	visual.position = Vector2(0, -12)
	_update_collision()
	hp_label.text = "Defeated!"

func _respawn() -> void:
	_dead = false
	health = max_health
	global_position = _spawn_position
	velocity = Vector2.ZERO
	_is_winding_up = false
	_strike_timer = 0.0
	_stagger_timer = 0.0
	_patrol_direction = -1.0
	attack_area.monitoring = false
	attack_visual.visible = false
	visual.visible = true
	visual.texture = IDLE_TEX
	visual.position = Vector2(0, -24)
	visual.modulate = Color(1, 1, 1, 1)
	_dodge_passable = false
	_update_collision()
	_attack_cooldown_timer = 1.0
	_update_hp_label()

func _update_hp_label() -> void:
	hp_label.text = "HP: %d" % health
