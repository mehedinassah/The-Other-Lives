extends StaticBody2D
class_name DropThroughPlatform

# Stage 1 (2026-12-09) — reusable one-way / drop-through platform.
#
# A one-way platform (Godot's built-in one-way collision): the player
# jumps up through it from below and lands on it from above. Pressing
# Down + Jump while standing on it drops through instead of jumping —
# the player owns that input check (player.gd, Stage 1 drop-through
# hook) and calls drop_through() here; this node only disables its
# shape until the player is fully below it, then re-enables it.
#
# The drop is safe by construction: the shape stays disabled until the
# player's feet are 64px below the platform top (the whole 48px-tall
# player is past the 16px platform), so re-enabling can never catch
# the player inside the shape. Reset-compatible: reset_to_initial()
# re-enables the shape, so a respawn never leaves a platform disabled.

@export var platform_width: float = 220.0
@export var platform_thickness: float = 16.0
@export var platform_color: Color = Color(0.3, 0.32, 0.4, 1)

var _shape: CollisionShape2D = null
var _detector: Area2D = null
var _dropping: bool = false

func _ready() -> void:
	add_to_group("drop_through_platform")
	add_to_group("resettable")
	# Collision: one-way rectangle, so the player can jump up through
	# it and stand on it, but never bonks their head on it from below.
	var rect := RectangleShape2D.new()
	rect.size = Vector2(platform_width, platform_thickness)
	_shape = CollisionShape2D.new()
	_shape.name = "PlatformShape"
	_shape.shape = rect
	_shape.one_way_collision = true
	add_child(_shape)
	# Visual: a plain stone slab the same size as the collision.
	var visual := ColorRect.new()
	visual.name = "Visual"
	visual.color = platform_color
	visual.position = Vector2(-platform_width * 0.5, -platform_thickness * 0.5)
	visual.size = Vector2(platform_width, platform_thickness)
	add_child(visual)
	# Detector: a thin Area2D just above the platform. is_player_on_top()
	# reads it, so the player-side drop check only fires when the player
	# is actually standing on THIS platform.
	_detector = Area2D.new()
	_detector.name = "TopDetector"
	_detector.collision_layer = 0
	_detector.collision_mask = 1
	_detector.monitoring = true
	var det_shape := CollisionShape2D.new()
	var det_rect := RectangleShape2D.new()
	det_rect.size = Vector2(platform_width, 24.0)
	det_shape.shape = det_rect
	det_shape.position = Vector2(0, -20.0)
	_detector.add_child(det_shape)
	add_child(_detector)

func is_player_on_top() -> bool:
	if _detector == null:
		return false
	for body in _detector.get_overlapping_bodies():
		if body.is_in_group("player"):
			return true
	return false

func drop_through() -> void:
	if _dropping:
		return
	_dropping = true
	_shape.set_deferred("disabled", true)

func _physics_process(_delta: float) -> void:
	if not _dropping:
		return
	var player: Node2D = get_tree().get_first_node_in_group("player")
	if player == null or player.global_position.y > global_position.y + 64.0:
		_shape.set_deferred("disabled", false)
		_dropping = false

func reset_to_initial() -> void:
	_dropping = false
	if _shape != null:
		_shape.disabled = false
