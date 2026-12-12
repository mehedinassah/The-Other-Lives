extends Area2D
class_name Egg

# The gloomwing's egg. Falls with its own gravity (~600 px/s^2) and
# bursts on hitting the floor (or the player): a damaging impact
# (dmg 1 in a ~60px radius, sparks + shake) that leaves a hazard
# puddle behind.
#
# It is an Area2D with its own gravity in this script - it does not
# reuse projectile.gd. Damage goes through the player's own
# take_damage, so dodge / block / i-frames still apply.

const PUDDLE_SCENE: PackedScene = preload("res://scenes/enemies/puddle.tscn")
const EGG_TEX_PATH: String = "res://assets/sprites/enemies/egg.png"

@export var fall_gravity: float = 600.0
@export var burst_radius: float = 60.0
@export var damage: int = 1

var _velocity_y: float = 0.0
var _burst: bool = false

@onready var visual: Sprite2D = $Visual


func _ready() -> void:
	add_to_group("egg")
	# Level reset (player respawn) frees every live leftover in this
	# group — see the central reset, which queue_frees "hazard_leftover".
	add_to_group("hazard_leftover")
	if ResourceLoader.exists(EGG_TEX_PATH):
		visual.texture = load(EGG_TEX_PATH)
	else:
		visual.texture = _make_fallback_texture()
	# Pale green tint: the egg sprite itself is purple-grey, and the
	# green makes it read as a distinct "egg" colour, different from
	# the gold arrow and the violet burst it leaves behind.
	visual.modulate = Color(0.6, 1.0, 0.6, 1)
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body_entered.connect(_on_body_entered)


func _make_fallback_texture() -> Texture2D:
	var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for y in range(2, 14):
		for x in range(4, 12):
			image.set_pixel(x, y, Color(0.3, 0.55, 0.3, 1))
	return ImageTexture.create_from_image(image)


func _physics_process(delta: float) -> void:
	if _burst:
		return
	_velocity_y += fall_gravity * delta
	global_position.y += _velocity_y * delta
	# Safety: never fall forever if it somehow misses the floor.
	if global_position.y > 900.0:
		_burst_at(global_position)


func _on_body_entered(body: Node2D) -> void:
	if _burst:
		return
	# Anything solid on layer 1 (floor, player) sets it off.
	_burst_at(global_position)


func _burst_at(pos: Vector2) -> void:
	_burst = true
	# Damaging impact: dmg 1 to the player within ~60px of the burst.
	var player: Node2D = get_tree().get_first_node_in_group("player")
	if player != null and player.has_method("take_damage"):
		var player_centre: Vector2 = player.global_position + Vector2(0, -24)
		if pos.distance_to(player_centre) <= burst_radius:
			var direction: float = 1.0 if player.global_position.x >= pos.x else -1.0
			# Ranged hit: parrying the burst must not stun the flyer.
			player.take_damage(damage, direction, true)
	# Sparks + shake.
	var fx: Node = get_tree().get_first_node_in_group("impact_fx")
	if fx != null and fx.has_method("burst"):
		fx.burst(pos, Color(0.7, 0.5, 1.0, 1), 14, 260.0)
		if fx.has_method("hit_stop"):
			fx.hit_stop(0.05)
	var camera: Node = get_tree().get_first_node_in_group("camera")
	if camera != null and camera.has_method("shake"):
		camera.shake(8.0, 0.25)
	var sfx: Node = get_tree().get_first_node_in_group("sfx")
	if sfx != null and sfx.has_method("play_hit"):
		sfx.play_hit()
	# Leave the hazard puddle behind on the floor. Deferred: the burst
	# runs from a body_entered signal (during the physics flush), and
	# adding an Area2D child right there errors.
	var puddle: Area2D = PUDDLE_SCENE.instantiate()
	puddle.global_position = pos + Vector2(0, 4)
	get_parent().call_deferred("add_child", puddle)
	queue_free()
