extends Camera2D
class_name FightCamera

# Stage 5 + Phase 3 - camera: follow + shake + zoom.
# Follows the player, drifting toward the midpoint of the fight when
# an enemy is close (within 400px), so both combatants stay visible.
# level_width is set per level (1280 for the test room, 51200 for the
# Threshold). The camera clamps to the level so it never shows void.
# shake(strength, duration): heavy hits and parries shake more.
# Zoom: 1.25 makes Arash ~25% bigger on screen (32x48 sprite, so
# ~60px tall instead of ~48px) and cuts the empty sky at the top.
# Visible area at 1.25 on a 1280x720 viewport is 1024x576.
# Moon is 96px x scale 3 = 288px, so at 1.25 it reads ~360px — still
# fits on screen at its (280, -180) camera offset. Tune zoom_level
# in the editor (Inspector) without touching code; clamps below are
# computed from it, so the floor and level edges stay correct.

@export var level_width: float = 1280.0
@export var zoom_level: float = 1.25

var _shake_strength: float = 0.0
var _shake_timer: float = 0.0
var _base_position: Vector2 = Vector2(640, 360)

func _ready() -> void:
	zoom = Vector2(maxf(zoom_level, 0.5), maxf(zoom_level, 0.5))
	_base_position = position
	make_current()

func shake(strength: float, duration: float) -> void:
	_shake_strength = maxf(_shake_strength, strength)
	_shake_timer = maxf(_shake_timer, duration)

func _process(delta: float) -> void:
	var player: Node2D = get_tree().get_first_node_in_group("player")
	var enemy: Node2D = get_tree().get_first_node_in_group("enemy")
	var target: Vector2 = Vector2(640, 360)
	if player != null:
		target = player.global_position
		# If an enemy is close, frame the fight, not just the player.
		if enemy != null:
			var distance: float = absf(enemy.global_position.x - player.global_position.x)
			if distance < 400.0:
				target = (player.global_position + enemy.global_position) * 0.5
	# Clamps are computed from the zoom, not hardcoded to 640/360:
	# at zoom 1.25 the visible half-size is 512x288, so the camera
	# must stop 512px from each end and its bottom edge (y + 288)
	# must not pass the floor bottom (~720).
	var half: Vector2 = get_viewport_rect().size * 0.5 / maxf(zoom_level, 0.5)
	var min_x: float = half.x
	var max_x: float = maxf(half.x, level_width - half.x)
	target.x = clampf(target.x, min_x, max_x)
	# Vertical follow: the camera moves up with the player on the Zone C
	# climb (~600px) and the high route, clamped to the level's real
	# vertical extent so it never shows void below the floor (y~656)
	# or empty sky far above the highest landing (y~-44).
	target.y = clampf(target.y, -60.0, 720.0 - half.y)
	_base_position = _base_position.lerp(target, clampf(delta * 3.0, 0.0, 1.0))
	position = _base_position
	# Shake: random offset that decays.
	if _shake_timer > 0.0:
		_shake_timer -= delta
		var strength: float = _shake_strength * clampf(_shake_timer / 0.2, 0.0, 1.0)
		position += Vector2(randf_range(-strength, strength), randf_range(-strength, strength))
		if _shake_timer <= 0.0:
			_shake_strength = 0.0
