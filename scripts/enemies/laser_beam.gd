extends Node2D
class_name LaserBeam
## Telegraph (thin blinking line that tracks the player), then fire (bright beam, optional sweep).
## Uses a RayCast2D against world + player. In this project BOTH the world and the
## player are layer 1, so collision_mask = 1 sees both — crouching / jumping really
## dodges the beam via real collision, not a scripted check.

signal hit_player(player)

var follow: Node2D                 # eye marker (beam origin)
var player: Node2D
var collision_mask := 1           # world (1) | player (1) — both are layer 1 here
var max_length := 2600.0

var _aim_a: Callable
var _aim_b: Callable
var _tele := 0.7
var _fire := 0.5
var _t := 0.0
var _mode := 1                     # 1 = telegraph, 2 = fire
var _hit := false
var _angle := 0.0
var _aim_start_angle := 0.0
var _aim_end_angle := 0.0
var _ray := RayCast2D.new()
var _glow := Line2D.new()
var _core := Line2D.new()


func setup(aim_a: Callable, aim_b: Callable, tele: float, fire: float) -> void:
	_aim_a = aim_a
	_aim_b = aim_b
	_tele = tele
	_fire = fire


func _ready() -> void:
	top_level = true
	z_index = 50
	add_to_group("boss_hazard")
	_ray.collision_mask = collision_mask
	_ray.collide_with_areas = false
	_ray.collide_with_bodies = true
	_ray.target_position = Vector2(max_length, 0)
	add_child(_ray)
	for l in [_glow, _core]:
		l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		l.begin_cap_mode = Line2D.LINE_CAP_NONE
		add_child(l)
	_glow.default_color = Color(1.0, 0.1, 0.25, 0.4)
	_core.default_color = Color(1.0, 0.95, 0.95, 1.0)
	if _aim_a.is_valid():
		_angle = _aim_a.call()


func _physics_process(delta: float) -> void:
	_t += delta
	if follow == null or not is_instance_valid(follow):
		queue_free()
		return
	global_position = follow.global_position
	if _mode == 1:
		if _t < _tele * 0.6:                      # keep tracking, then lock
			if _aim_a.is_valid():
				_angle = _aim_a.call()
		var blink := 0.5 + 0.5 * sin(_t * 40.0)
		_glow.width = 0.0
		_core.width = 1.0 + blink
		_core.default_color = Color(1.0, 0.2, 0.25, 0.4 + 0.6 * blink)
		if _t >= _tele:
			_mode = 2
			_t = 0.0
			_aim_start_angle = _angle
			_aim_end_angle = _aim_b.call() if _aim_b.is_valid() else _angle
	else:
		var k := clampf(_t / _fire, 0.0, 1.0)
		if _aim_start_angle != _aim_end_angle:
			_angle = lerp_angle(_aim_start_angle, _aim_end_angle, k)
		var pulse := 1.0 + 0.2 * sin(_t * 60.0)
		_glow.width = 14.0 * pulse
		_core.width = 5.0 * pulse
		_core.default_color = Color(1.0, 0.95, 0.95, 1.0)
		if _ray.is_colliding() and not _hit:
			var c := _ray.get_collider()
			if c and c.is_in_group("player"):
				_hit = true
				hit_player.emit(c)
		if _t >= _fire:
			queue_free()
			return
	rotation = _angle
	_ray.force_raycast_update()
	var end := Vector2(max_length, 0)
	if _ray.is_colliding():
		end = to_local(_ray.get_collision_point()).round()
	_glow.points = PackedVector2Array([Vector2.ZERO, end])
	_core.points = PackedVector2Array([Vector2.ZERO, end])
