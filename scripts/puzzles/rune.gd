extends StaticBody2D
class_name Rune

# One glowing rune of the Rune Sequence puzzle (Chapter 1, Zone B).
# A rune is a StaticBody2D on collision layer 2 — exactly the layer
# the player's SwordArea watches (mask 2) — so the sword hits it the
# same way it hits an enemy: the sword's body_entered calls
# take_damage() on it. The rune has no health and takes no damage:
# a sword hit is an activation attempt, and the RunePuzzle decides
# whether it was the right rune at the right time.
#
# The rune itself never touches the puzzle's logic: it just reports
# the hit. The puzzle lights it (set_lit) or resets it.

signal hit(rune_index: int)

@export var rune_index: int = 0

# Dim (waiting) vs lit (hit correctly, in sequence) glow.
const DIM_MODULATE: Color = Color(0.42, 0.44, 0.62, 1.0)
const LIT_MODULATE: Color = Color(1.15, 1.25, 2.0, 1.0)

var is_lit: bool = false

@onready var visual: Sprite2D = $Visual

func _ready() -> void:
	if visual != null:
		visual.modulate = DIM_MODULATE

func take_damage(_amount: int, _from_direction: float, _heavy: bool = false, _launch: bool = false) -> void:
	# Called by the player's sword (SwordArea body_entered), exactly
	# like an enemy's take_damage. Signature matches the player's call
	# (amount, from_direction, heavy, launch); the extra args are
	# ignored — a rune does not care how hard it was hit.
	hit.emit(rune_index)

func set_lit(value: bool) -> void:
	is_lit = value
	if visual == null:
		return
	visual.modulate = LIT_MODULATE if value else DIM_MODULATE
	if value:
		# Small pop so a correct hit reads at a glance.
		visual.scale = Vector2(1.25, 1.25)
		var tween: Tween = create_tween()
		tween.tween_property(visual, "scale", Vector2.ONE, 0.15)
