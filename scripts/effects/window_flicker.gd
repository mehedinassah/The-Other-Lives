extends Node2D
class_name WindowFlicker

# Town windows that flicker occasionally, never all at once.
# Was 20-40s between flickers, so a playtest almost never saw one.
# Now 6-12s, with a longer dark hold, so the town visibly feels inhabited.
# A dark overlay (the colour of the unlit building) sits over a lit window.
# On a random timer (6-12s) one window at a time fades dark for a
# moment, then lights up again. Only one window flickers at a time, so the
# town feels inhabited without becoming a light show.

@export var window_positions: Array = [Vector2(310, 490), Vector2(862, 484)]
@export var overlay_size: Vector2 = Vector2(18, 24)
@export var dark_color: Color = Color(0.13, 0.13, 0.24)

var _overlays: Array = []
var _state: String = "idle" # idle | dimming | dark | lighting
var _timer: float = 0.0
var _wait: float = 25.0
var _active: int = -1
var _dark_hold: float = 0.0

func _ready() -> void:
	_wait = randf_range(6.0, 12.0)
	var tex := _make_dark_texture()
	for pos in window_positions:
		var s := Sprite2D.new()
		s.texture = tex
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.position = pos
		s.scale = Vector2(overlay_size.x / 6.0, overlay_size.y / 8.0)
		s.modulate = Color(dark_color, 0.0)
		add_child(s)
		_overlays.append(s)

func _make_dark_texture() -> Texture2D:
	var img := Image.create(6, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 1))
	return ImageTexture.create_from_image(img)

func _process(delta: float) -> void:
	_timer += delta
	if _state == "idle":
		if _timer >= _wait:
			_timer = 0.0
			_active = randi() % _overlays.size()
			_state = "dimming"
	elif _state == "dimming":
		var s: Sprite2D = _overlays[_active]
		var a: float = s.modulate.a + delta / 0.3
		if a >= 1.0:
			a = 1.0
			_state = "dark"
			_dark_hold = randf_range(1.0, 2.0)
			_timer = 0.0
		s.modulate = Color(dark_color, a)
	elif _state == "dark":
		if _timer >= _dark_hold:
			_timer = 0.0
			_state = "lighting"
	elif _state == "lighting":
		var s: Sprite2D = _overlays[_active]
		var a: float = s.modulate.a - delta / 0.5
		if a <= 0.0:
			a = 0.0
			_state = "idle"
			_active = -1
			_wait = randf_range(6.0, 12.0)
			_timer = 0.0
		s.modulate = Color(dark_color, a)
