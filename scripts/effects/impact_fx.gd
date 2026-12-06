extends Node2D
class_name ImpactFX

# Stage 5 - impact feedback: pixel sparks + hit-stop.
# Put one of these in a level, in group "impact_fx".
# Anyone can call: burst(pos, color, count, speed) and hit_stop(seconds).
# Sparks are CPUParticles2D with a 4x4 white pixel texture, tinted per
# impact type: white/yellow for a hit, gold for heavy/parry, blue for
# a block or guard clash, red for taking damage.

const SPARK_TEX: Texture2D = preload("res://assets/sprites/spark.png")

var _hit_stop_active: bool = false

func burst(pos: Vector2, color: Color, count: int = 10, speed: float = 180.0) -> void:
	var p := CPUParticles2D.new()
	p.texture = SPARK_TEX
	p.amount = count
	p.lifetime = 0.3
	p.one_shot = true
	p.explosiveness = 1.0
	p.spread = 180.0
	p.direction = Vector2(0, -1)
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, 400)
	p.damping_min = 20.0
	p.damping_max = 60.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = color
	p.position = pos
	add_child(p)
	p.emitting = true
	# Free the particles once they are done.
	var timer := get_tree().create_timer(1.0)
	timer.timeout.connect(p.queue_free)

func hit_stop(duration: float) -> void:
	if _hit_stop_active:
		return
	_hit_stop_active = true
	Engine.time_scale = 0.05
	# The timer ignores time_scale, so the freeze really lasts duration.
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
	_hit_stop_active = false
