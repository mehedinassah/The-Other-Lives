extends StaticBody2D
class_name HazardSwitch

# Sword-hittable switch (Chapter 1, small hazard).
#
# A lever on a stone post. The player hits it with the sword and it
# opens the linked portcullis for a few seconds. It is re-hittable:
# hitting it again while the gate is open resets the gate's timer.
#
# The switch sits on collision layer 2 (like an enemy), so the
# player's sword Area2D (mask 2) detects it through take_damage -
# exactly the same path as hitting an enemy. It does NOT block the
# player (mask 0), so it never becomes a physics obstacle.
#
# Wiring: set portcullis_path to the portcullis in the scene, or
# connect the `hit` signal to the portcullis's open() yourself.

signal hit

@export var portcullis_path: NodePath = NodePath("")

var hit_count: int = 0

var _flash_timer: float = 0.0
var _initial_scale_x: float = 1.0

@onready var sprite: Sprite2D = $Visual

func _ready() -> void:
	add_to_group("resettable")
	# Fallback texture if the scene was built without one.
	if sprite != null and sprite.texture == null:
		var tex: Texture2D = load("res://assets/sprites/hazards/switch.png")
		if tex != null:
			sprite.texture = tex
	if sprite != null:
		_initial_scale_x = sprite.scale.x

func reset_to_initial() -> void:
	# Level reset (player respawn): the lever is un-pressed and ready
	# to be hit again. Every hit flips the lever's facing, so the
	# stored starting facing is restored, not just toggled back.
	# Idempotent: a never-hit switch just re-asserts its start state.
	hit_count = 0
	_flash_timer = 0.0
	if sprite != null:
		sprite.scale.x = _initial_scale_x
		sprite.modulate = Color(1, 1, 1, 1)

func _sfx() -> Node:
	return get_tree().get_first_node_in_group("sfx")

func take_damage(amount: int, from_direction: float, heavy: bool = false, launch: bool = false) -> void:
	# Same signature the player's sword calls on enemies. Every hit
	# counts, so the switch is always re-hittable.
	hit_count += 1
	_flash_timer = 0.3
	# The lever flips when hit.
	if sprite != null:
		sprite.scale.x = -sprite.scale.x
		sprite.modulate = Color(1, 0.85, 0.3, 1)
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_click"):
		sfx.play_click()
	hit.emit()
	if portcullis_path != NodePath(""):
		var gate: Node = get_node_or_null(portcullis_path)
		if gate != null and gate.has_method("open"):
			gate.open()

func _physics_process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0 and sprite != null:
			sprite.modulate = Color(1, 1, 1, 1)
