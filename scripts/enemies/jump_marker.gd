extends Node2D
class_name JumpMarker
## Red ground circle: follows the player until lock_time, then locks and
## fills until impact. Drawn as a flattened ground ellipse.

var radius := 110.0
var duration := 1.0
var lock_time := 0.4
var player: Node2D

var _t := 0.0


func _ready() -> void:
	add_to_group("boss_hazard")
	z_index = 5


func _process(delta: float) -> void:
	_t += delta
	if _t < lock_time and player != null and is_instance_valid(player):
		global_position.x = lerpf(global_position.x, player.global_position.x, minf(1.0, delta * 10.0))
	if _t >= duration + 0.15:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var p := clampf(_t / duration, 0.0, 1.0)
	var locked := _t >= lock_time
	var blink := 0.5 + 0.5 * sin(_t * (12.0 + 24.0 * p))
	var col := Color(1.0, 0.15, 0.1, 0.55 + 0.4 * blink) if locked else Color(1.0, 0.6, 0.1, 0.7)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.3))      # flatten into a ground ellipse
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, col, 3.0)
	draw_arc(Vector2.ZERO, radius * 0.6, 0.0, TAU, 32, Color(col.r, col.g, col.b, 0.5), 2.0)
	draw_circle(Vector2.ZERO, radius * p, Color(col.r, col.g, col.b, 0.3))
