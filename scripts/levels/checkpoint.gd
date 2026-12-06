extends Area2D
class_name Checkpoint

# Phase 3 - checkpoint. When the player walks through it, their
# respawn point moves here, and the checkpoint lights up. Falling
# after this respawns here instead of at the level start.

var _activated: bool = false

@onready var visual: Sprite2D = $Visual
@onready var label: Label = $Label

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if _activated:
		return
	if not body.is_in_group("player"):
		return
	_activated = true
	if body.has_method("set_spawn_position"):
		body.set_spawn_position(global_position + Vector2(0, 40))
	# Light up: gold instead of grey.
	if visual != null:
		visual.modulate = Color(1, 0.85, 0.3, 1)
	if label != null:
		label.text = "Checkpoint!"
