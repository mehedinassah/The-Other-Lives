extends Area2D
class_name FlamePatch
## Ground flame patch left by a fireball (phase 2+). Ticks damage on anyone
## standing in it, then fades out and frees itself.
## Damage goes through BossDamage (the adapter to the real player), never
## straight to the player — so block / parry / dash i-frames still apply.

var damage := 1
var target_group := "player"
var lifetime := 2.2
var width := 48.0

var _t := 0.0
# First tick after one physics step, not instantly: get_overlapping_bodies()
# is empty until the area has been through a physics flush, so an
# immediate first tick would silently miss a player already standing here.
var _tick := 0.05


func _ready() -> void:
	add_to_group("boss_hazard")
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	z_index = 10
	var cs := CollisionShape2D.new()
	var shp := RectangleShape2D.new()
	shp.size = Vector2(width, 24.0)
	cs.shape = shp
	cs.position.y = -12.0
	add_child(cs)


func _physics_process(delta: float) -> void:
	_t += delta
	_tick -= delta
	if _tick <= 0.0:
		_tick = 0.5
		for b in get_overlapping_bodies():
			if b.is_in_group(target_group):
				BossDamage.hurt_player(b, damage, global_position, false)
	if _t >= lifetime:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var a := clampf(1.0 - (_t - (lifetime - 0.5)) / 0.5, 0.0, 1.0)
	for i in 6:
		var x := -width * 0.5 + i * (width / 5.0)
		var h := 10.0 + 12.0 * absf(sin(_t * 9.0 + i * 1.7))
		draw_rect(Rect2(x - 4, -h, 8, h), Color(1.0, 0.35, 0.05, 0.9 * a))
		draw_rect(Rect2(x - 2, -h * 0.6, 4, h * 0.6), Color(1.0, 0.8, 0.2, a))
