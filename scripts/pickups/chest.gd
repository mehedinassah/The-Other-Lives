extends Area2D
class_name Chest

# Treasure chest (Chapter 1 gold economy). The boss worker spawns one
# in the arena when the Gatekeeper dies (res://scenes/pickups/chest.tscn).
#
# Walking into it opens it ONCE: +100 gold (player.add_gold, guarded —
# that method lands from the gold-economy worker; if it is not there yet
# the chest still opens, bursts and chimes, it just cannot grant), a gold
# burst, a chime, and a "100 gold!" label for ~2s. After opening it can
# never grant again (opened flag + monitoring off, deferred).
#
# Sword hits: take_damage() opens it too, for anything that calls it.
# Note the player's SwordArea only reports bodies (body_entered), and
# this chest is an Area2D, so sword swings do not reach it today —
# walking into it is the real trigger.
#
# All textures are generated in code (same pattern as the checkpoint
# portal glow), so the scene never depends on a texture import.

const GOLD_AMOUNT: int = 100

var opened: bool = false

var _label_timer: float = 0.0
var _pulse_time: float = 0.0

@onready var visual: Sprite2D = $Visual
@onready var glow: Sprite2D = $Glow
@onready var label: Label = $Label


func _ready() -> void:
	if visual != null and visual.texture == null:
		visual.texture = _make_chest_texture(false)
	if glow != null and glow.texture == null:
		glow.texture = _make_glow_texture()
	if label != null:
		label.visible = false
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _label_timer > 0.0:
		_label_timer -= delta
		if label != null:
			label.modulate.a = clampf(_label_timer / 2.0, 0.0, 1.0)
			if _label_timer <= 0.0:
				label.visible = false
	elif not opened and glow != null:
		# Gentle breathing glow so the chest reads as a pickup worth
		# walking into, not background decoration.
		_pulse_time += delta
		var a: float = 0.35 + sin(_pulse_time * 2.0) * 0.1
		glow.modulate = Color(1.0, 0.8, 0.3, a)


func take_damage(_amount: int, _from_direction: float, _heavy: bool = false, _launch: bool = false) -> void:
	# Sword-hit entry point (same signature as the enemies). Finds the
	# player from the group; the grant itself is guarded in _open().
	var player: Node = get_tree().get_first_node_in_group("player")
	_open(player)


func _on_body_entered(body: Node2D) -> void:
	if opened:
		return
	if not body.is_in_group("player"):
		return
	_open(body)


func _open(player: Node) -> void:
	if opened:
		return
	opened = true
	if player != null and player.has_method("add_gold"):
		player.add_gold(GOLD_AMOUNT)
	# Deferred: setting monitoring inside body_entered is blocked during
	# the in/out signal ("Function blocked during in/out signal").
	set_deferred("monitoring", false)
	# Read as open: bright gold interior + lid raised, glow flares.
	if visual != null:
		visual.texture = _make_chest_texture(true)
	if glow != null:
		glow.modulate = Color(1.0, 0.85, 0.35, 0.85)
	if label != null:
		label.text = "100 gold!"
		label.modulate.a = 1.0
		label.visible = true
	_label_timer = 2.0
	var sfx: Node = get_tree().get_first_node_in_group("sfx")
	if sfx != null and sfx.has_method("play_chime"):
		sfx.play_chime()
	var fx: Node = get_tree().get_first_node_in_group("impact_fx")
	if fx != null and fx.has_method("burst"):
		fx.burst(global_position + Vector2(0, -20), Color(1.0, 0.85, 0.3), 20, 260)


func _make_chest_texture(is_open: bool) -> Texture2D:
	# 48x36 pixel-art treasure chest, drawn in code. Dark brown outline,
	# mid-brown planks, gold bands + lock. Open version: the lid is raised
	# and the gap shows a bright gold interior (coins).
	var w: int = 48
	var h: int = 36
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var outline := Color(0.16, 0.09, 0.04)
	var wood_dark := Color(0.35, 0.20, 0.08)
	var wood := Color(0.50, 0.32, 0.13)
	var wood_light := Color(0.65, 0.45, 0.20)
	var gold := Color(1.0, 0.80, 0.25)
	var gold_dark := Color(0.72, 0.52, 0.12)
	var coins := Color(1.0, 0.90, 0.40)

	# Body: y 14..33, x 4..43.
	_fill_rect(img, 4, 14, 40, 20, wood)
	_fill_rect(img, 4, 14, 40, 2, wood_light)
	# Plank seams.
	for sx in [14, 24, 34]:
		_fill_rect(img, sx, 16, 1, 17, wood_dark)
	# Gold bands on the body.
	_fill_rect(img, 8, 14, 2, 20, gold)
	_fill_rect(img, 38, 14, 2, 20, gold)
	_fill_rect(img, 4, 32, 40, 2, gold_dark)
	# Base / feet.
	_fill_rect(img, 4, 34, 40, 2, wood_dark)
	_fill_rect(img, 6, 34, 4, 2, outline)
	_fill_rect(img, 38, 34, 4, 2, outline)

	if is_open:
		# Lid raised: y 0..8, with a bright gold interior in the gap.
		_fill_rect(img, 4, 0, 40, 9, wood)
		_fill_rect(img, 4, 0, 40, 2, wood_light)
		_fill_rect(img, 8, 0, 2, 9, gold)
		_fill_rect(img, 38, 0, 2, 9, gold)
		_fill_rect(img, 4, 8, 40, 1, gold_dark)
		_fill_rect(img, 6, 9, 36, 5, coins)
		_fill_rect(img, 10, 9, 6, 3, gold)
		_fill_rect(img, 24, 10, 8, 3, gold)
		_fill_rect(img, 34, 9, 5, 3, gold)
	else:
		# Lid closed: y 2..13, arched top, gold band at its base.
		_fill_rect(img, 8, 2, 32, 3, wood)
		_fill_rect(img, 5, 5, 38, 4, wood)
		_fill_rect(img, 4, 9, 40, 5, wood)
		_fill_rect(img, 8, 2, 32, 1, wood_light)
		_fill_rect(img, 5, 5, 38, 1, wood_light)
		_fill_rect(img, 8, 2, 2, 12, gold)
		_fill_rect(img, 38, 2, 2, 12, gold)
		_fill_rect(img, 4, 12, 40, 2, gold)
		# Lock on the lid/body join.
		_fill_rect(img, 22, 11, 4, 8, gold)
		_fill_rect(img, 23, 12, 2, 3, gold_dark)
		_fill_rect(img, 23, 15, 2, 3, gold_dark)

	# 1px dark outline around the silhouette.
	var top: int = 0 if is_open else 2
	for x in range(4, 44):
		img.set_pixel(x, top, outline)
		img.set_pixel(x, 35, outline)
	for y in range(top, 36):
		img.set_pixel(4, y, outline)
		img.set_pixel(43, y, outline)
	return ImageTexture.create_from_image(img)


func _make_glow_texture() -> Texture2D:
	# Soft radial gold glow, 64x64, shown behind the chest.
	var w: int = 64
	var h: int = 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var dx: float = (float(x) - float(w) * 0.5) / (float(w) * 0.5)
			var dy: float = (float(y) - float(h) * 0.5) / (float(h) * 0.5)
			var d: float = sqrt(dx * dx + dy * dy)
			var a: float = clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 0.8, 0.3, a * a * 0.8))
	return ImageTexture.create_from_image(img)


func _fill_rect(img: Image, x: int, y: int, rw: int, rh: int, col: Color) -> void:
	for yy in range(y, y + rh):
		for xx in range(x, x + rw):
			img.set_pixel(xx, yy, col)
