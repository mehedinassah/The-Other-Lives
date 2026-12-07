extends Area2D
class_name Checkpoint

# Phase 3 - checkpoint. When the player walks through it, their
# respawn point moves here, and the checkpoint lights up. Falling
# after this respawns here instead of at the level start.
#
# The checkpoint is a stone arch with a dormant portal. When activated,
# the portal wakes (bright blue-violet glow, particles, a chime) and the
# stone turns gold. When the player respawns here, they emerge from the
# portal (the fade-in + burst live in player.gd _respawn()).

var _activated: bool = false
var _portal: Sprite2D = null
var _pulse_time: float = 0.0
var _flare_timer: float = 0.0

@onready var visual: Sprite2D = $Visual
@onready var label: Label = $Label

func _ready() -> void:
	add_to_group("checkpoint")
	body_entered.connect(_on_body_entered)
	_portal = Sprite2D.new()
	_portal.texture = _make_portal_texture()
	# A proper doorway (64x128 world units) the player (32x48) clearly
	# fits inside, centred on the column's visible face. z_index 0 (the
	# checkpoint itself sits at z -1, so the portal draws over the column
	# but behind the player, who steps out in front of it).
	_portal.scale = Vector2(2.0, 2.0)
	_portal.position = Vector2(0, -16)
	_portal.modulate = Color(0.72, 0.78, 1.0, 0.2)
	add_child(_portal)

func _process(delta: float) -> void:
	if _portal == null:
		return
	if _flare_timer > 0.0:
		# Someone is coming through: the portal flares bright, then fades.
		_flare_timer -= delta
		var f: float = clampf(_flare_timer / 0.5, 0.0, 1.0)
		_portal.modulate = Color(1.0, 1.0, 1.0, 0.6 + f * 0.4)
		return
	if _activated:
		# Gentle breathing pulse once the portal is awake. Bright enough
		# to read as a doorway, not a faint glow.
		_pulse_time += delta
		var a: float = 0.88 + sin(_pulse_time * 1.6) * 0.08
		_portal.modulate = Color(1.0, 1.0, 1.0, a)

func flare() -> void:
	# Called when the player respawns here: the portal flares as they
	# come through it.
	_flare_timer = 0.5

func _on_body_entered(body: Node2D) -> void:
	if _activated:
		return
	if not body.is_in_group("player"):
		return
	_activated = true
	if body.has_method("set_spawn_position"):
		# Respawn INSIDE the portal (its centre), not at the column's base,
		# so the player comes out of the doorway instead of appearing
		# behind it.
		body.set_spawn_position(global_position + Vector2(0, -16))
	# Light up: gold instead of grey.
	if visual != null:
		visual.modulate = Color(1, 0.85, 0.3, 1)
	if label != null:
		label.text = "Checkpoint!"
	# Wake the portal: bright glow + a burst of energy + a chime.
	if _portal != null:
		_portal.modulate = Color(0.72, 0.78, 1.0, 0.8)
	var fx: Node = get_tree().get_first_node_in_group("impact_fx")
	if fx != null and fx.has_method("burst"):
		fx.burst(global_position + Vector2(0, -24), Color(0.72, 0.78, 1.0), 18, 220)
		fx.burst(global_position + Vector2(0, -24), Color(1.0, 0.85, 0.3), 10, 160)
	var sfx: Node = get_tree().get_first_node_in_group("sfx")
	if sfx != null and sfx.has_method("play_checkpoint"):
		sfx.play_checkpoint()

func _make_portal_texture() -> Texture2D:
	# A glowing doorway (bright blue-white core, blue-violet glow),
	# generated in code so the checkpoint never depends on a texture file.
	# 32x64, shown at 2x scale (64x128 world units) — a doorway the
	# player fits inside. The core is nearly opaque and bright, so it
	# reads as a hole of light in the column, not a faint tint.
	var w: int = 32
	var h: int = 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var dx: float = absf(float(x) - float(w) * 0.5) / (float(w) * 0.5)
			var dy: float = absf(float(y) - float(h) * 0.5) / (float(h) * 0.5)
			# Doorway shape: wide bright core, softer edges.
			var core: float = clampf(1.0 - dx * dx * 2.2, 0.0, 1.0)
			var vert: float = clampf(1.0 - dy * dy * 1.2, 0.0, 1.0)
			var a: float = clampf(core * 0.8 + vert * 0.3, 0.0, 1.0)
			# Hot core: bright near-white blue, nearly opaque.
			var col: Color = Color(0.72, 0.78, 1.0, a)
			if dx < 0.4 and dy < 0.65:
				col = Color(0.88, 0.92, 1.0, 0.95)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)
