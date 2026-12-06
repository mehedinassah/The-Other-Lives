extends CharacterBody2D
class_name Player

# Phase 1 - Core feel prototype: movement, jump, sword attack.
# Dodge/block and Arash come next, one small step at a time.
# No final art yet - the player is a placeholder coloured rectangle.

@export var speed: float = 220.0
@export var jump_velocity: float = -420.0
@export var acceleration: float = 1400.0
@export var friction: float = 1800.0
@export var attack_damage: int = 1
@export var attack_cooldown: float = 0.35
@export var attack_duration: float = 0.15

var facing: float = 1.0
var _cooldown_timer: float = 0.0
var _attack_timer: float = 0.0
var _hit_bodies: Array = []

@onready var sprite: ColorRect = $Visual
@onready var sword_area: Area2D = $SwordArea
@onready var sword_visual: ColorRect = $SwordArea/SwordVisual

func _ready() -> void:
	sword_area.monitoring = false
	sword_visual.visible = false
	sword_area.body_entered.connect(_on_sword_body_entered)

func _physics_process(delta: float) -> void:
	# Gravity (uses Godot project gravity so it stays consistent).
	if not is_on_floor():
		velocity.y += get_gravity().y * delta

	# Jump - only from the floor for now, no double jump in Phase 1.
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity

	# Left / right movement.
	var direction: float = Input.get_axis("move_left", "move_right")
	if direction != 0.0:
		velocity.x = move_toward(velocity.x, direction * speed, acceleration * delta)
		facing = 1.0 if direction > 0.0 else -1.0
		sprite.scale.x = facing
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)

	# Sword attack - J or left mouse click. One swing, with a short cooldown.
	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta
	if _attack_timer > 0.0:
		_attack_timer -= delta
		if _attack_timer <= 0.0:
			_end_attack()
	if Input.is_action_just_pressed("attack") and _cooldown_timer <= 0.0:
		_start_attack()

	move_and_slide()

func _start_attack() -> void:
	_cooldown_timer = attack_cooldown
	_attack_timer = attack_duration
	_hit_bodies.clear()
	sword_area.position = Vector2(28.0 * facing, -24.0)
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
