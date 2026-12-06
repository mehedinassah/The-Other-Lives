extends CharacterBody2D
class_name Player

# Phase 1 - Core feel prototype: movement + jump only.
# Combat, dodge/block and Arash come next, one small step at a time.
# No final art yet - the player is a placeholder coloured rectangle.

@export var speed: float = 220.0
@export var jump_velocity: float = -420.0
@export var acceleration: float = 1400.0
@export var friction: float = 1800.0

@onready var sprite: ColorRect = $Visual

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
		# Face the direction we are moving.
		sprite.scale.x = 1.0 if direction > 0.0 else -1.0
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)

	move_and_slide()
