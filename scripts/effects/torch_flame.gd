extends Node2D
class_name TorchFlame

# Irregular frame-based pixel flame + warm glow.
# The flame cycles through 6 hand-drawn pixel frames (leaning left/right,
# taller/shorter) at irregular intervals, so it flickers like a real flame
# instead of scaling up and down smoothly. The warm glow breathes with the
# flame (taller frame = brighter glow), gently lighting the nearby stone.
# The flame's base sits at this node's origin; the glow is centred just
# above the base. If a flame texture fails to load, a code-generated flame
# is used instead, so a missing file can never kill the scene.

@export var flame_scale: float = 2.2
@export var glow_scale: float = 3.0
@export var glow_base_alpha: float = 0.95

const FRAME_PATHS := [
	"res://assets/environments/threshold/effects/flame_1.png",
	"res://assets/environments/threshold/effects/flame_2.png",
	"res://assets/environments/threshold/effects/flame_3.png",
	"res://assets/environments/threshold/effects/flame_4.png",
	"res://assets/environments/threshold/effects/flame_5.png",
	"res://assets/environments/threshold/effects/flame_6.png",
]
const FRAME_BRIGHT := [1.0, 0.85, 1.05, 0.75, 0.9, 0.95]
const GLOW_PATH := "res://assets/environments/threshold/effects/glow_warm.png"

var _frames: Array = []
var _flame: Sprite2D
var _glow: Sprite2D
var _timer: float = 0.0
var _next_in: float = 0.12
var _idx: int = 0

func _ready() -> void:
	_glow = Sprite2D.new()
	_glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var glow_tex: Texture2D = load(GLOW_PATH)
	if glow_tex != null:
		_glow.texture = glow_tex
	_glow.scale = Vector2(glow_scale, glow_scale)
	_glow.position = Vector2(0, -8)
	_glow.modulate = Color(1, 1, 1, glow_base_alpha)
	_glow.z_index = -1
	add_child(_glow)
	_flame = Sprite2D.new()
	_flame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_flame.scale = Vector2(flame_scale, flame_scale)
	# Flame texture is 22px tall; centre it so its base sits at the origin.
	_flame.position = Vector2(0, -11.0 * flame_scale)
	for p in FRAME_PATHS:
		var t: Texture2D = load(p)
		if t != null:
			_frames.append(t)
	if _frames.is_empty():
		_frames.append(_make_fallback_flame())
	_flame.texture = _frames[0]
	add_child(_flame)
	_next_in = randf_range(0.08, 0.18)

func _make_fallback_flame() -> Texture2D:
	var img := Image.create(14, 22, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(10, 22):
		for x in range(3, 11):
			img.set_pixel(x, y, Color(1, 0.6, 0.15, 1))
	for y in range(15, 22):
		for x in range(5, 9):
			img.set_pixel(x, y, Color(1, 0.85, 0.3, 1))
	return ImageTexture.create_from_image(img)

func _process(delta: float) -> void:
	_timer += delta
	if _timer >= _next_in:
		_timer = 0.0
		_next_in = randf_range(0.08, 0.18)
		_idx = randi() % _frames.size()
		_flame.texture = _frames[_idx]
		var bright: float = FRAME_BRIGHT[_idx % FRAME_BRIGHT.size()]
		_glow.modulate = Color(1, 1, 1, glow_base_alpha * bright * randf_range(0.92, 1.0))
