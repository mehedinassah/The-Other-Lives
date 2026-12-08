extends Area2D
class_name Chest

# Treasure chest (Chapter 1 gold economy). The boss worker spawns one
# in the arena when the Gate Hound dies (res://scenes/pickups/chest.tscn).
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
# Art: real pixel-art sprites (Batch 2 visual pass),
# assets/sprites/pickups/chest.png (closed) and chest_open.png (open),
# both 48x36. The glow behind the chest is still generated in code
# (same pattern as the checkpoint portal glow).

const GOLD_AMOUNT: int = 100

const CHEST_CLOSED: Texture2D = preload("res://assets/sprites/pickups/chest.png")
const CHEST_OPEN: Texture2D = preload("res://assets/sprites/pickups/chest_open.png")

var opened: bool = false

var _label_timer: float = 0.0
var _pulse_time: float = 0.0

@onready var visual: Sprite2D = $Visual
@onready var glow: Sprite2D = $Glow
@onready var label: Label = $Label


func _ready() -> void:
	if visual != null and visual.texture == null:
		visual.texture = CHEST_CLOSED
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
	# Read as open: swap to the open sprite (raised lid, gold coins
	# showing), glow flares.
	if visual != null:
		visual.texture = CHEST_OPEN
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
