extends CharacterBody2D
class_name Player

# Phase 1 - Core feel prototype: movement, jump, sword, dodge, block.
# Arash comes next, one small step at a time.
# First pixel-art sprite: a blue knight. Still placeholder art,
# but now a real character shape instead of a plain rectangle.

@export var speed: float = 220.0
@export var jump_velocity: float = -420.0
@export var acceleration: float = 1400.0
@export var friction: float = 1800.0
@export var attack_damage: int = 1
@export var attack_cooldown: float = 0.35
@export var attack_duration: float = 0.15
@export var dodge_speed: float = 520.0
@export var dodge_duration: float = 0.18
@export var dodge_cooldown: float = 0.8
@export var max_health: int = 5

var health: int = 5
var facing: float = 1.0
var is_blocking: bool = false
var is_dodging: bool = false
var _cooldown_timer: float = 0.0
var _attack_timer: float = 0.0
var _dodge_timer: float = 0.0
var _dodge_cooldown_timer: float = 0.0
var _dodge_direction: float = 1.0
var _invuln_timer: float = 0.0
var _flash_timer: float = 0.0
var _hit_bodies: Array = []
var _spawn_position: Vector2 = Vector2.ZERO

@onready var sprite: Sprite2D = $Visual
@onready var sword_area: Area2D = $SwordArea
@onready var sword_visual: Sprite2D = $SwordArea/SwordVisual
@onready var block_visual: Sprite2D = $BlockVisual
@onready var hp_label: Label = $HpLabel

func _ready() -> void:
	health = max_health
	_spawn_position = global_position
	sword_area.monitoring = false
	sword_visual.visible = false
	block_visual.visible = false
	sword_area.body_entered.connect(_on_sword_body_entered)
	_update_hp_label()

func _physics_process(delta: float) -> void:
	# Fall out of the world: respawn at the start, with full health.
	# This happens if you walk / get knocked off the edge of the floor,
	# or fall off the platform and miss the floor below.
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

	# Block - hold L or right mouse. Stand still, no attack while blocking.
	is_blocking = Input.is_action_pressed("block") and is_on_floor() and not is_dodging
	block_visual.visible = is_blocking
	if is_blocking:
		block_visual.position = Vector2(20.0 * facing, -24.0)

	# Dodge - Shift or K. Quick dash with i-frames, ground only for now.
	if Input.is_action_just_pressed("dodge") and _dodge_cooldown_timer <= 0.0 and is_on_floor() and not is_dodging and not is_blocking:
		is_dodging = true
		_dodge_timer = dodge_duration
		_dodge_cooldown_timer = dodge_cooldown
		_invuln_timer = dodge_duration + 0.05
		_dodge_direction = facing
		# Dodge in the direction you are holding, if any.
		var dodge_input: float = Input.get_axis("move_left", "move_right")
		if dodge_input != 0.0:
			_dodge_direction = 1.0 if dodge_input > 0.0 else -1.0

	if is_dodging:
		_dodge_timer -= delta
		velocity.x = _dodge_direction * dodge_speed
		if _dodge_timer <= 0.0:
			is_dodging = false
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
	# Dodging gives i-frames.
	if _invuln_timer > 0.0:
		return
	# Blocking facing the attacker negates damage, with a small push.
	if is_blocking and facing == from_direction:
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
	global_position = _spawn_position
	velocity = Vector2.ZERO
	is_dodging = false
	is_blocking = false
	_attack_timer = 0.0
	_end_attack()
	_invuln_timer = 1.0
	_update_hp_label()
	hp_label.text = "HP: %d" % health

func _update_hp_label() -> void:
	hp_label.text = "HP: %d" % health
