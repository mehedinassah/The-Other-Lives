extends Line2D
class_name SecondaryMotion
## Verlet cloth strand (cape / sash / cords). Gives the "superman cape" sway.
##
## Attach to a Line2D with top_level = true. The strand is pinned at an
## anchor Marker2D (a child of the player); the rest of the points are
## simulated with verlet integration + distance constraints, so the cloth
## lags behind the body, streams out when running/dashing, and whips when
## the player calls impulse().
##
## Cleaned up from the prompt's reference:
## - anchor/body are resolved with get_node_or_null and guarded everywhere
##   (a missing anchor no longer crashes _ready or _physics_process).
## - edge_line: an optional wider Line2D drawn behind this one (the orange
##   edge on the navy cape). It is fed the same points each frame.
## - Positions are snapped to whole pixels for the pixel-art look.
## - No dependency on the player's script internals beyond the public
##   `facing` and `velocity` vars (read via get()).

@export var anchor_path: NodePath = NodePath("")
@export var segments := 8
@export var segment_length := 3.0
@export var gravity := Vector2(0, 220)
@export var damping := 0.92
@export var wind_strength := 55.0
@export var wind_speed := 1.8
@export var follow_velocity := 0.9
@export var pixel_snap := true

var edge_line: Line2D = null
var anchor: Node2D = null
var body: CharacterBody2D = null
var pos: PackedVector2Array = []
var prev: PackedVector2Array = []
var t := 0.0

func _ready() -> void:
	top_level = true
	global_position = Vector2.ZERO
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if anchor_path != NodePath(""):
		anchor = get_node_or_null(anchor_path)
	if anchor != null:
		body = anchor.get_parent() as CharacterBody2D
		var start := anchor.global_position
		for i in segments:
			pos.append(start + Vector2(0, i * segment_length))
			prev.append(pos[i])
	# Taper toward the tip (wide at shoulder, narrow at the end).
	width_curve = Curve.new()
	width_curve.add_point(Vector2(0.0, 1.0))
	width_curve.add_point(Vector2(1.0, 0.25))
	width = 6.0
	joint_mode = Line2D.LINE_JOINT_ROUND

func _physics_process(delta: float) -> void:
	if anchor == null or pos.is_empty():
		return
	t += delta
	pos[0] = anchor.global_position
	prev[0] = pos[0]
	var vel := Vector2.ZERO
	var facing := 1.0
	if body != null:
		vel = body.velocity
		var f = body.get("facing")
		if f != null and float(f) < 0.0:
			facing = -1.0

	for i in range(1, segments):
		var p := pos[i]
		var v := (p - prev[i]) * damping
		prev[i] = p
		# Wind sways behind the character, travelling down the strand.
		var phase := t * wind_speed + float(i) * 0.6
		var wind := Vector2(-facing * (0.5 + 0.5 * sin(phase)) * wind_strength, sin(phase * 0.7) * wind_strength * 0.25)
		# Cloth lags opposite to the body's velocity (streams out when running/dashing).
		var drag := -vel * follow_velocity * (float(i) / segments) * 0.35
		pos[i] = p + v + (gravity + wind + drag) * delta * delta * 60.0

	# Distance constraints (iterate for stiffness).
	for _iter in 4:
		for i in range(1, segments):
			var d := pos[i] - pos[i - 1]
			var dist := d.length()
			if dist == 0.0:
				continue
			pos[i] = pos[i - 1] + d / dist * segment_length

	var pts := PackedVector2Array()
	for p in pos:
		pts.append(p.round() if pixel_snap else p)
	points = pts
	if edge_line != null:
		edge_line.points = pts

## Call from the player on spin / dash / big attacks to make the cloth whip.
func impulse(force: Vector2) -> void:
	for i in range(1, segments):
		prev[i] -= force * (float(i) / segments)

## Re-pin the strand to the anchor (e.g. after a respawn teleport).
func reset_to_anchor() -> void:
	if anchor == null:
		return
	var start := anchor.global_position
	for i in segments:
		pos[i] = start + Vector2(0, i * segment_length)
		prev[i] = pos[i]
