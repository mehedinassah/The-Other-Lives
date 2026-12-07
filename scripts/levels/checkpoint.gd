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

@onready var visual: Sprite2D = $Visual
@onready var label: Label = $Label

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_portal = Sprite2D.new()
	_portal.texture = _make_portal_texture()
	_portal.position = Vector2(0, -24)
	_portal.modulate = Color(0.72, 0.78, 1.0, 0.12)
	_portal.z_index = -1
	add_child(_portal)

func _process(delta: float) -> void:
	if _portal == null:
		return
	if _activated:
		# Gentle breathing pulse once the portal is awake.
		_pulse_time += delta
		var a: float = 0.55 + sin(_pulse_time * 1.6) * 0.15
		_portal.modulate = Color(0.72, 0.78, 1.0, a)

func _on_body_entered(body: Node2D) -> void:
	if _activated:
		return
	if not body.is_in_group("player"):
		return
	_activated = true
	if body.has_method("set_spawn_position"):
		body.set_spawn_position(global_position + Vector2(0, 40))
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
	# A tall, narrow, soft vertical glow (pale blue-violet), generated in
	# code so the checkpoint never depends on a texture file.
	var w: int = 24
	var h: int = 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var dx: float = absf(float(x) - float(w) * 0.5) / (float(w) * 0.5)
			var dy: float = absf(float(y) - float(h) * 0.5) / (float(h) * 0.5)
			var d: float = sqrt(dx * dx * 1.6 + dy * dy * 0.6)
			var a: float = clampf(1.0 - d, 0.0, 1.0)
			a = a * a
			img.set_pixel(x, y, Color(0.72, 0.78, 1.0, a * 0.85))
	return ImageTexture.create_from_image(img)
