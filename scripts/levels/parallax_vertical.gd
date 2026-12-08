extends ParallaxBackground

# Issue 2 fix (2026-12-08): keep the distant background ABOVE the road.
#
# The bug: every parallax layer had motion_scale.y = 0, so the whole
# backdrop was glued to the screen. On the low floor (Zone A/B) that
# reads fine — the town rooftops sit just above the road. But on any
# elevated path (high route, Zone C climb, boss arena) the road sits
# high on the screen (floor line ~y 360) while the town, mountains
# and fog stay glued to the lower half of the screen, so the road
# reads as floating in mid-air above a distant town.
#
# Why not motion_scale.y (the obvious knob)? Measured in-game:
# a positive motion_scale.y moves a layer DOWN on screen as the
# camera rises (shift = m * (240 - cam_y) screen px), i.e. exactly
# the wrong direction — it sinks the town further below the road.
# A negative scale would need |m| ~ 2.7 to lift the town to the
# climb-top road, and that same value would throw the town off the
# top of the screen on the low floor. No single scale works, because
# the floor's screen position is NOT a function of the camera alone:
# while the player climbs the Zone C stairs the camera is clamped
# at y 480 and does not move at all, yet the floor rises 624 -> 360
# on screen. Any camera-driven offset is blind to that climb.
#
# So the offset is driven by the player's GROUNDED height instead:
# the Y of the floor the player is standing on, which is exactly
# what the floor's screen position depends on. The landscape layers
# (mountains / mist / town / far buildings / fog) are shifted with
# motion_offset.y so that the town's bottom edge — the horizon the
# road sits against — lands on the floor line at every height.
# The floor line is computed from the LIVE camera each frame:
#   floor_screen_y = (ground_y - cam_y) * zoom + half_viewport_h
# which is exactly where the floor under the player is drawn, so the
# town stays glued to the road through stair climbs, jumps, camera
# lag and boss-fight framing (all of which move the floor on screen).
# The shift is smoothed (5/s) so stair climbs glide instead of
# stepping, and it only updates while the player is on the floor,
# so the ground height itself never jumps with the player — only
# the camera's (smooth, shared) motion moves the backdrop.
# The sky never shifts (it must keep covering the whole screen, or
# void shows below the road) and the clouds never shift (they are
# high sky, always above the road).

# Layers whose content is the distant landscape: their bottom edge
# is the horizon the road sits against. All shift by the same amount
# so the composed skyline keeps its relative layout.
const LANDSCAPE_LAYERS: Array[String] = [
	"MountainsLayer",
	"MistLayer",
	"TownLayer",
	"FarBuildingsLayer",
	"FogLayer",
]

# Screen Y of the town's bottom edge with zero offset (node y 507 +
# half the 297px drawn height). The shift puts this edge on the
# floor line, so the road is always grounded against the town.
const REFERENCE_BOTTOM: float = 655.0
# Fallbacks when no camera is found (camera.gd: lower y clamp 480,
# base_zoom 1.5). Normally the live camera is read each frame.
const CAMERA_LOW_CLAMP_Y: float = 480.0
const ZOOM: float = 1.5
# Floor line on screen never rises above the viewport middle: the
# town must not climb past the road when the camera lags high.
const FLOOR_SCREEN_MIN: float = 360.0
# How fast the background follows a change of ground height.
const FOLLOW_RATE: float = 5.0

var _ground_y: float = 656.0
var _player: CharacterBody2D = null
var _cam: Camera2D = null
var _layers: Array[ParallaxLayer] = []

func _process(delta: float) -> void:
	if _layers.is_empty():
		for layer_name in LANDSCAPE_LAYERS:
			var layer: ParallaxLayer = get_node_or_null(layer_name) as ParallaxLayer
			if layer != null:
				_layers.append(layer)
		if _layers.is_empty():
			return
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	if _cam == null or not is_instance_valid(_cam):
		_cam = get_tree().get_first_node_in_group("camera") as Camera2D
	# Only the floor the player stands on moves the background.
	# While airborne (jumps, falls) the last ground height holds,
	# so the ground height itself never jumps with the player.
	if _player != null and _player.is_on_floor():
		_ground_y = lerpf(_ground_y, _player.global_position.y, clampf(delta * FOLLOW_RATE, 0.0, 1.0))
	# Where the floor under the player is drawn this frame, from the
	# live camera: this is what the town's bottom edge must sit on.
	# Falls back to the settled low-floor values if no camera exists.
	var cam_y: float = CAMERA_LOW_CLAMP_Y
	var zoom: float = ZOOM
	if _cam != null:
		cam_y = _cam.position.y
		zoom = _cam.zoom.y
	var view_h: float = get_viewport().get_visible_rect().size.y
	var floor_screen_y: float = clampf((_ground_y - cam_y) * zoom + view_h * 0.5, FLOOR_SCREEN_MIN, view_h)
	var shift: float = floor_screen_y - REFERENCE_BOTTOM
	for layer in _layers:
		layer.motion_offset.y = shift
