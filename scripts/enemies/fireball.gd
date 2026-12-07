extends Area2D
class_name BossFireball
## Arcing fireball with gravity. Bursts on hitting the player or the ground.
## Optionally leaves a FlamePatch where it lands (phase 2+).

signal hit_player(player)

var velocity := Vector2.ZERO
# NOTE: named fall_gravity, not gravity — Area2D already owns a native
# `gravity` property, so `var gravity` is a parse error. The guardian
# never sets this (it only sets velocity / ground_y / leave_flame /
# flame_damage), so the rename changes no caller-facing behaviour.
var fall_gravity := 380.0
var ground_y := 0.0
var leave_flame := false
var flame_damage := 1
var radius := 8.0

var _t := 0.0
var _dead := false


func _ready() -> void:
	add_to_group("boss_hazard")
	collision_layer = 0
	# The player is layer 1 in this project: set the mask here so the
	# caller never has to (the prompt's guardian.gd set a wrong mask).
	collision_mask = 1
	monitoring = true
	z_index = 30
	var cs := CollisionShape2D.new()
	var shp := CircleShape2D.new()
	shp.radius = radius
	cs.shape = shp
	add_child(cs)
	body_entered.connect(_on_body)


func _physics_process(delta: float) -> void:
	if _dead:
		return
	_t += delta
	velocity.y += fall_gravity * delta
	global_position += velocity * delta
	rotation += delta * 8.0
	queue_redraw()
	if global_position.y >= ground_y - 2.0:
		_land()
	elif _t > 5.0:
		queue_free()


func _on_body(body: Node) -> void:
	if _dead:
		return
	if body.is_in_group("player"):
		_dead = true
		hit_player.emit(body)
		_burst()
		queue_free()


func _land() -> void:
	if _dead:
		return
	_dead = true
	if leave_flame:
		var f := FlamePatch.new()
		f.damage = flame_damage
		f.target_group = "player"
		var parent := get_parent()
		if parent != null:
			# Add to the same parent (the current scene) first, then
			# position — global_position is only meaningful once in tree.
			parent.add_child(f)
			f.global_position = Vector2(global_position.x, ground_y)
	_burst()
	queue_free()


func _burst() -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 10
	p.lifetime = 0.35
	p.explosiveness = 1.0
	p.spread = 180.0
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 140.0
	p.gravity = Vector2(0, 300)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 3.5
	p.color = Color(1.0, 0.55, 0.1)
	var parent := get_parent()
	if parent != null:
		parent.add_child(p)
		p.global_position = global_position
		get_tree().create_timer(0.8).timeout.connect(p.queue_free)


func _draw() -> void:
	var r := radius * (1.0 + 0.15 * sin(_t * 30.0))
	draw_rect(Rect2(-r, -r, r * 2.0, r * 2.0), Color(1.0, 0.25, 0.05, 0.9))
	draw_rect(Rect2(-r * 0.65, -r * 0.65, r * 1.3, r * 1.3), Color(1.0, 0.6, 0.1))
	draw_rect(Rect2(-r * 0.3, -r * 0.3, r * 0.6, r * 0.6), Color(1.0, 0.95, 0.6))
