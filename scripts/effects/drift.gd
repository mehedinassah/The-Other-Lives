extends Sprite2D
class_name DriftSprite

# Slow independent horizontal drift with seamless looping.
# Attach to a Sprite2D inside a ParallaxLayer. The texture must tile
# horizontally, and wrap_width must equal the layer's motion_mirroring.x
# (the texture's scaled width). Moving by exactly wrap_width is visually
# identical, so the wrap is invisible. The drift is independent of the
# camera: the layer still parallaxes, and this adds continuous motion
# on top of it, so the sky feels alive even when the player stands still.

@export var speed: float = 6.0        # px per second (positive = drift left)
@export var wrap_width: float = 864.0 # texture width * scale.x

var _base_x: float = 0.0

func _ready() -> void:
	_base_x = position.x

func _process(delta: float) -> void:
	position.x -= speed * delta
	if position.x <= _base_x - wrap_width:
		position.x += wrap_width
