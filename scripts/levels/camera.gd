extends Camera2D
class_name FightCamera

# Stage 5 + Phase 3 - camera: follow + shake.
# Follows the player, drifting toward the midpoint of the fight when
# an enemy is close (within 400px), so both combatants stay visible.
# level_width is set per level (1280 for the test room, 51200 for the
# Threshold). The camera clamps to the level so it never shows void.
# shake(strength, duration): heavy hits and parries shake more.
#
# Character size (Issue 6, 2026-12-08): the hero was 32x48 at 1x on a
# 1280x720 viewport (48px = 1/15 of the screen height) and read too
# small next to the Dead Cells reference. The fix is CAMERA ZOOM, not
# scaling the characters: scaling the bodies 1.5x would change the
# physics for every character and enemy (jump budget, gap and doorway
# clearance, the 108px platforms, the 180px final leap). base_zoom 1.5
# makes the hero ~72px on screen (~1/10 of the height) while every
# speed, jump height, collision shape and level gap stays exactly as
# designed — hero, enemies and Arash all read bigger together, because
# the whole world is zoomed, not just the sprites. All clamps below
# are computed from the CURRENT zoom, so they stay correct when the
# boss fight zooms out (see below).
#
# Boss zoom is base-relative (fixed 2026-12-08 in gate_hound.gd):
# phase zoom 1.5 / 1.35 / 1.2, restore to base_zoom (1.5), so the
# size increase holds through the fight and after it.

@export var level_width: float = 1280.0
@export var base_zoom: float = 1.5

# ISSUE 1 (2026-12-08): boss-fight framing offset (world px, 0 outside the
# fight). The Gate Hound sets this per phase (gate_hound.gd
# PHASE_CAM_Y_OFFSET) so the camera centres above the arena floor and the
# enlarged head stays below the boss health bar and inside the viewport.
# It is added to the follow target BEFORE the level clamp, so it can never
# push the camera out of the level — a jumping player only moves the
# camera up, never the boss off the bottom of the screen.
var boss_frame_y_offset: float = 0.0

var _shake_strength: float = 0.0
var _shake_timer: float = 0.0
var _base_position: Vector2 = Vector2(640, 360)
# Grounded follow (2026-12-12): the camera's vertical target is the
# height of the floor the player stands on, not the player's live Y,
# so jumps and double jumps no longer bob the whole view (and the
# parallax backdrop with it). Updated only while grounded or
# climbing; the fall/rise catch in _process still follows long
# drops and launches so the player never leaves the frame.
var _grounded_y: float = 632.0

func _ready() -> void:
	_base_position = position
	zoom = Vector2(base_zoom, base_zoom)
	make_current()

func shake(strength: float, duration: float) -> void:
	_shake_strength = maxf(_shake_strength, strength)
	_shake_timer = maxf(_shake_timer, duration)

func _process(delta: float) -> void:
	var player: Node2D = get_tree().get_first_node_in_group("player")
	var enemy: Node2D = get_tree().get_first_node_in_group("enemy")
	var target: Vector2 = Vector2(640, 360)
	if player != null:
		target.x = player.global_position.x
		# If an enemy is close, frame the fight, not just the player.
		# Horizontal only: letting the midpoint drive Y too made the
		# view bob whenever either combatant jumped.
		if enemy != null:
			var distance: float = absf(enemy.global_position.x - player.global_position.x)
			if distance < 400.0:
				target.x = (player.global_position.x + enemy.global_position.x) * 0.5
		# Vertical target = grounded height (see _grounded_y above).
		var body: CharacterBody2D = player as CharacterBody2D
		if body != null and (body.is_on_floor() or body.get("is_climbing") == true):
			_grounded_y = lerpf(_grounded_y, player.global_position.y, clampf(delta * 5.0, 0.0, 1.0))
		target.y = _grounded_y
		# Fall/rise catch: a long drop or launch still pulls the
		# camera along once the player is 320px from the grounded
		# line, so they never fall out of frame. A double jump
		# (~188px) stays well inside the band and never moves it.
		if player.global_position.y > target.y + 320.0:
			target.y = player.global_position.y - 320.0
		elif player.global_position.y < target.y - 320.0:
			target.y = player.global_position.y + 320.0
	# Clamp to the level, in CURRENT-zoom view units: half the viewport
	# is 640/zoom wide and 360/zoom tall, so the clamp edges move with
	# the zoom. At zoom 1.0 these reduce to the original 640 / -60..360.
	var half_w: float = 640.0 / zoom.x
	var half_h: float = 360.0 / zoom.y
	var min_x: float = half_w
	var max_x: float = maxf(half_w, level_width - half_w)
	target.x = clampf(target.x, min_x, max_x)
	# Vertical follow: the camera moves up with the player on the Zone C
	# climb (~600px) and the high route. The original clamp (-60..360
	# at zoom 1.0) shows view edges at -420 (top) and 720 (bottom);
	# preserve those edges at any zoom so the camera still follows the
	# climb and frames the floor instead of showing void below it.
	target.y = clampf(target.y + boss_frame_y_offset, -420.0 + half_h, 720.0 - half_h)
	_base_position = _base_position.lerp(target, clampf(delta * 3.0, 0.0, 1.0))
	position = _base_position
	# Shake: random offset that decays.
	if _shake_timer > 0.0:
		_shake_timer -= delta
		var strength: float = _shake_strength * clampf(_shake_timer / 0.2, 0.0, 1.0)
		position += Vector2(randf_range(-strength, strength), randf_range(-strength, strength))
		if _shake_timer <= 0.0:
			_shake_strength = 0.0
