extends Node2D
class_name Shockwave
## Two ground waves rushing left and right. The player must jump over them:
## only a GROUNDED player can be hit. Also reused as a visual-only ring
## (damage_enabled = false, player = null) for the boss roar.

signal hit_player(player)

var origin_x := 0.0
var ground_y := 0.0
var player: Node2D
var speed := 650.0
var start_dist := 80.0
var max_dist := 520.0
var band := 18.0
var damage_enabled := true

var _dist := 0.0
var _hit := false


func _ready() -> void:
	add_to_group("boss_hazard")
	z_index = 4
	_dist = start_dist
	global_position = Vector2(origin_x, ground_y)


func _physics_process(delta: float) -> void:
	# Stay anchored at the origin even if origin_x/ground_y were set late.
	global_position = Vector2(origin_x, ground_y)
	_dist += speed * delta
	if damage_enabled and not _hit and player != null and is_instance_valid(player):
		var grounded := (player as CharacterBody2D).is_on_floor() if player is CharacterBody2D else true
		for s in [-1, 1]:
			if grounded and absf(player.global_position.x - (origin_x + s * _dist)) < band:
				_hit = true
				hit_player.emit(player)
				break
	if _dist > max_dist:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var a := clampf(1.0 - _dist / max_dist, 0.0, 1.0)
	for s in [-1, 1]:
		for k in 4:
			var x: float = s * (_dist - k * 16.0)
			var h := (34.0 - k * 7.0) * a + 6.0
			draw_colored_polygon(PackedVector2Array([Vector2(x - 10, 0), Vector2(x, -h), Vector2(x + 10, 0)]),
				Color(0.9, 0.65, 1.0, a * (1.0 - k * 0.2)))
