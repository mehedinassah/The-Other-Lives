extends Sprite2D
class_name BannerSway

# A hanging banner swaying slowly and naturally. The pivot is the top edge
# (set via offset in the scene), so the banner swings like it hangs from a
# rod. Two slow sines with different periods keep the motion irregular
# instead of a perfect metronome swing.

@export var sway_amp: float = 0.035 # ~2 degrees
@export var sway_speed: float = 0.4

var _phase: float = 0.0
var _t: float = 0.0

func _ready() -> void:
	_phase = randf() * TAU

func _process(delta: float) -> void:
	_t += delta
	rotation = sin(_t * sway_speed + _phase) * sway_amp \
		+ sin(_t * sway_speed * 2.3 + _phase * 2.0) * sway_amp * 0.35
