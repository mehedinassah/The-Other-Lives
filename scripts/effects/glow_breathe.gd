extends Sprite2D
class_name GlowBreathe

# A warm glow that breathes very slowly (a faint candlelight suggestion).
# Used where a light should feel alive without a visible flame, e.g. at
# the base of the gothic window. The alpha drifts gently on a slow sine.

@export var base_alpha: float = 0.4
@export var amp: float = 0.12
@export var speed: float = 0.5

var _phase: float = 0.0
var _t: float = 0.0

func _ready() -> void:
	_phase = randf() * TAU
	modulate = Color(1, 1, 1, base_alpha)

func _process(delta: float) -> void:
	_t += delta
	var a: float = base_alpha + sin(_t * speed + _phase) * amp
	modulate = Color(1, 1, 1, a)
