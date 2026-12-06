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
	var health: int = player.get("health")
	var max_health: int = player.get("max_health")
	if max_health <= 0:
		return
	var ratio: float = clampf(float(health) / float(max_health), 0.0, 1.0)
	hp_bar.size.x = _max_width * ratio
	hp_label.text = "HP: %d" % health
