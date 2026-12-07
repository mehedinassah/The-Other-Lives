extends Area2D
class_name BossWave

# Step 12 - Gatekeeper's travelling hazards.
#
# One script, two scenes:
#   beam.tscn      - a horizontal blue beam at jump height (band
#                    floor-76..floor-44). A standing player is hit;
#                    a crouching player (28px tall) ducks under it
#                    and a jumping player clears it.
#   shockwave.tscn - a low floor shockwave (24px tall, floor-24..floor).
#                    Spawned by the Phase 3 Leaping Slam; jump over it.
#
# The wave travels in `direction` at `speed` for `max_distance`, then
# frees itself. Damage goes through the player's take_damage (so
# dodge i-frames, block and parry all apply) - never subtract HP
# directly. One hit per body per wave.
#
# The glow texture is generated in code from the collision shape size,
# so the wave never depends on a texture file.

@export var speed: float = 450.0
@export var damage: int = 1
@export var max_distance: float = 1400.0
@export var band_color: Color = Color(0.45, 0.7, 1.0, 1.0)

var direction: float = 1.0

var _travelled: float = 0.0
var _hit_bodies: Array = []

@onready var visual: Sprite2D = $Visual
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	add_to_group("boss_wave")
	if visual != null:
		visual.texture = _make_band_texture()
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	var step: float = speed * delta
	global_position.x += direction * step
	_travelled += step
	if _travelled >= max_distance:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if body in _hit_bodies:
		return
	if not body.has_method("take_damage"):
		return
	_hit_bodies.append(body)
	var dir: float = 1.0 if body.global_position.x > global_position.x else -1.0
	body.take_damage(damage, dir)

func _make_band_texture() -> Texture2D:
	# Bright core, soft glow edges - reads as energy, not a solid bar.
	var size: Vector2 = Vector2(64, 16)
	if collision_shape != null and collision_shape.shape is RectangleShape2D:
		size = (collision_shape.shape as RectangleShape2D).size
	var w: int = int(size.x)
	var h: int = int(size.y)
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var dy: float = absf(float(y) - float(h) * 0.5) / (float(h) * 0.5)
		for x in range(w):
			var core: float = clampf(1.0 - dy * dy * 1.6, 0.0, 1.0)
			var a: float = clampf(core * 0.9 + 0.15, 0.0, 1.0)
			var col: Color = band_color
			if dy < 0.35:
				col = Color(1.0, 1.0, 1.0, a)
			else:
				col = Color(band_color.r, band_color.g, band_color.b, a)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)
