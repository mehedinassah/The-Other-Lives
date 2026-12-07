extends Area2D
class_name Puddle

# The sticky patch an egg leaves behind. A dark hazard that lasts
# ~4s and damages the player on contact (dmg 1). It has its own
# per-player damage interval, so it cannot instantly kill: after
# one tick it waits damage_interval before it can hurt again.
# Damage goes through the player's own take_damage, so dodge /
# block / i-frames still apply. It fades out at the end of its life.

const PUDDLE_TEX_PATH: String = "res://assets/sprites/enemies/puddle.png"

@export var lifetime: float = 4.0
@export var damage: int = 1
@export var damage_interval: float = 1.0

var age: float = 0.0
# Violet tint, the same hue family as the egg's burst, so the puddle
# reads as "egg goo" left behind by the burst. The texture itself is
# already dark violet; the tint makes the link deliberate and keeps
# it distinct from the gold arrow and the grey/brown boulder dust.
const PUDDLE_TINT: Color = Color(0.85, 0.7, 1.0, 1)
# Grace period after spawning: the egg's burst just hit, so the fresh
# puddle waits a moment before it can hurt - the burst and the puddle
# are two separate threats, not one double hit.
var _damage_timer: float = 0.8

@onready var visual: Sprite2D = $Visual


func _ready() -> void:
	add_to_group("puddle")
	# Level reset (player respawn) frees every live leftover in this
	# group — see the central reset, which queue_frees "hazard_leftover".
	add_to_group("hazard_leftover")
	if ResourceLoader.exists(PUDDLE_TEX_PATH):
		visual.texture = load(PUDDLE_TEX_PATH)
	else:
		visual.texture = _make_fallback_texture()
	visual.modulate = PUDDLE_TINT
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _make_fallback_texture() -> Texture2D:
	var image := Image.create(48, 16, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for y in range(5, 13):
		for x in range(2, 46):
			image.set_pixel(x, y, Color(0.12, 0.09, 0.19, 1))
	return ImageTexture.create_from_image(image)


func _physics_process(delta: float) -> void:
	age += delta
	if age >= lifetime:
		queue_free()
		return
	# Fade out over the last 0.8s so the player can see it going.
	# Keep the violet tint while fading: only the alpha drops.
	if age > lifetime - 0.8:
		var remaining: float = clampf((lifetime - age) / 0.8, 0.0, 1.0)
		visual.modulate = Color(PUDDLE_TINT.r, PUDDLE_TINT.g, PUDDLE_TINT.b, remaining)
	if _damage_timer > 0.0:
		_damage_timer -= delta
		return
	for body in get_overlapping_bodies():
		if body.is_in_group("player") and body.has_method("take_damage"):
			var direction: float = 1.0 if body.global_position.x >= global_position.x else -1.0
			body.take_damage(damage, direction)
			_damage_timer = damage_interval
			break
