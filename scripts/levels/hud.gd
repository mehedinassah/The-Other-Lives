extends CanvasLayer
class_name LevelHUD

# Phase 3 - HUD following the reference art: portrait + HP bar top-left,
# "THE GATE" top-right. Reads the player each frame; no player changes
# needed. The in-world HP/Vessel labels above the player stay as well.

@onready var hp_bar: ColorRect = $HPBar
@onready var hp_label: Label = $HPLabel

var _max_width: float = 140.0

func _ready() -> void:
	_max_width = hp_bar.size.x

func _process(_delta: float) -> void:
	var player: Node2D = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	# Guard against a player whose script failed to load (e.g. a texture
	# preload broke on a stale import cache): get() returns null, and
	# assigning null to a typed int spams an error every frame.
	var health = player.get("health")
	var max_health = player.get("max_health")
	if health == null or max_health == null:
		return
	if max_health <= 0:
		return
	var ratio: float = clampf(float(health) / float(max_health), 0.0, 1.0)
	hp_bar.size.x = _max_width * ratio
	hp_label.text = "HP: %d" % health
