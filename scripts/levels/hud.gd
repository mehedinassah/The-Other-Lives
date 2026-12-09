extends CanvasLayer
class_name LevelHUD

# Phase 3 - HUD following the reference art: portrait + HP bar top-left,
# "THE GATE" top-right. Reads the player each frame; no player changes
# needed. The in-world HP/Vessel labels above the player stay as well.

@onready var hp_bar: ColorRect = $HPBar
@onready var hp_label: Label = $HPLabel

var _max_width: float = 140.0
var _warn_label: Label = null
var _warn_bg: ColorRect = null

func _ready() -> void:
	_max_width = hp_bar.size.x
	# Import-failure warning. This HUD has no texture preloads, so it
	# always loads — even when the world is empty because the texture
	# import did not finish (the player/enemy scripts fail to parse when
	# their preloads break, so their sprites never appear). If that
	# happens, show a big clear message instead of a confusing black
	# screen. Hidden unless the player is broken.
	_warn_bg = ColorRect.new()
	_warn_bg.color = Color(0.05, 0.05, 0.08, 0.92)
	_warn_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_warn_bg.visible = false
	add_child(_warn_bg)
	_warn_label = Label.new()
	_warn_label.text = "TEXTURES NOT IMPORTED\n\nThe world is empty because the texture import did not finish.\nThe game code is new, but the pictures never loaded.\n\nClose this window, then run ONE command from the repo folder:\n\n    .\\play.ps1\n\nThat pulls, reimports, checks the texture count (271),\nand only launches the game when the import is verified.\n\n(Or by hand: delete .godot, run the --import step,\nand only launch after the .ctex count reads 271.)"
	_warn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warn_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_warn_label.add_theme_font_size_override("font_size", 22)
	_warn_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	_warn_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_warn_label.visible = false
	add_child(_warn_label)

func _show_import_warning(show: bool) -> void:
	if _warn_bg != null:
		_warn_bg.visible = show
	if _warn_label != null:
		_warn_label.visible = show

func _process(_delta: float) -> void:
	var player: Node2D = get_tree().get_first_node_in_group("player")
	if player == null:
		_show_import_warning(true)
		return
	# Guard against a player whose script failed to load (e.g. a texture
	# preload broke on a stale import cache): get() returns null, and
	# assigning null to a typed int spams an error every frame.
	var health = player.get("health")
	var max_health = player.get("max_health")
	if health == null or max_health == null:
		_show_import_warning(true)
		return
	_show_import_warning(false)
	if max_health <= 0:
		return
	var ratio: float = clampf(float(health) / float(max_health), 0.0, 1.0)
	hp_bar.size.x = _max_width * ratio
	hp_label.text = "HP: %d" % health
	# Gold counter (top-right, below "THE GATE"). GoldLabel is added to
	# the HUD in threshold.tscn by the level worker; it may not exist
	# yet, so look it up every frame and skip silently when absent.
	# Likewise the player's `gold` var comes from the gold-economy
	# worker (player.gd); get() returns null until it lands.
	var gold = player.get("gold")
	if gold == null:
		return
	var gold_label: Label = get_node_or_null("GoldLabel")
	if gold_label == null:
		return
	gold_label.text = "Gold: %d" % int(gold)
