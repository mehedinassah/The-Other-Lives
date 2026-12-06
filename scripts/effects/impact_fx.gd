extends Node2D
class_name ImpactFX

# Stage 5 (fixed) - impact feedback: pixel sparks + hit-stop.
# Put one of these in a level, in group "impact_fx".
# Anyone can call: burst(pos, color, count, speed) and hit_stop(seconds).
#
# Sparks are plain Sprite2D pixels, moved by hand in _process.
# (CPUParticles2D was too easy to miss - tiny, short-lived, and its
# cleanup timer could fail. These are big, bright, and obvious.)
# Colors: white for a hit, gold for heavy/parry, blue for a block
# or guard clash, red for taking damage.
#
# The spark texture is generated in code, not loaded from a file:
# a missing import must never be able to break this script, because
# a broken ImpactFX used to abort the whole hit before damage.

var _spark_tex: Texture2D = null
var _hit_stop_active: bool = false
var _sparks: Array = []

func _ready() -> void:
	var image := Image.create(4, 4, false, Image.FORMAT_RGBA8)
	image.fill(Color(1, 1, 1, 1))
	_spark_tex = ImageTexture.create_from_image(image)

func burst(pos: Vector2, color: Color, count: int = 14, speed: float = 260.0) -> void:
	for i in range(count):
		var spark := Sprite2D.new()
		spark.texture = _spark_tex
		spark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spark.modulate = color
		var scale: float = randf_range(2.0, 3.5)
		spark.scale = Vector2(scale, scale)
		spark.position = pos
		add_child(spark)
		var angle: float = randf() * TAU
		var velocity: Vector2 = Vector2(cos(angle), sin(angle)) * randf_range(speed * 0.4, speed)
		_sparks.append({"node": spark, "velocity": velocity, "life": randf_range(0.3, 0.5), "max_life": 0.5})

func _process(delta: float) -> void:
	for i in range(_sparks.size() - 1, -1, -1):
		var spark: Dictionary = _sparks[i]
		var node: Sprite2D = spark["node"]
		var velocity: Vector2 = spark["velocity"]
		velocity.y += 500.0 * delta
		spark["velocity"] = velocity
		node.position += velocity * delta
		spark["life"] = float(spark["life"]) - delta
		var remaining: float = clampf(float(spark["life"]) / 0.5, 0.0, 1.0)
		var color: Color = node.modulate
		color.a = remaining
		node.modulate = color
		if float(spark["life"]) <= 0.0:
			node.queue_free()
			_sparks.remove_at(i)

func hit_stop(duration: float) -> void:
	if _hit_stop_active:
		return
	_hit_stop_active = true
	Engine.time_scale = 0.0
	# The timer ignores time_scale, so the freeze really lasts duration.
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	_hit_stop_active = false
