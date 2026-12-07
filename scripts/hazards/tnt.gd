extends StaticBody2D
class_name TNTBarrel

# TNT barrel hazard (Chapter 1, sword-only).
#
# Hit it with the sword and the fuse lights: 1 second of red/white
# flashing so the player can retreat, then it explodes.
# Explosion: damage 2 in a ~120px radius to the player and to enemies
# (via their own take_damage, so dodge / block / i-frames still apply),
# breaks cracked walls in range, and throws sparks + camera shake +
# a heavy boom. The barrel is consumed by its own blast and can never
# be re-triggered until the player respawns at a checkpoint, when
# reset_to_initial() brings it back un-lit.
#
# The barrel sits on collision layer 2 (like an enemy), so the
# player's sword Area2D (mask 2) detects it through take_damage -
# exactly the same path as hitting an enemy. It does NOT block the
# player (mask 0, no layer 1), so it never becomes a physics obstacle.

@export var fuse_time: float = 1.0
@export var blast_radius: float = 120.0
@export var wall_break_radius: float = 160.0
@export var damage: int = 2

var is_lit: bool = false
var exploded: bool = false
var flash_count: int = 0

var _fuse_timer: float = 0.0
var _flash_timer: float = 0.0
var _flash_on: bool = false

@onready var sprite: Sprite2D = $Visual
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	add_to_group("resettable")
	# Fallback texture if the scene was built without one: a missing
	# import must never break the script at load.
	if sprite.texture == null:
		var tex: Texture2D = load("res://assets/sprites/hazards/tnt_barrel.png")
		if tex != null:
			sprite.texture = tex


## Level-reset entry point (called when the player respawns at a
## checkpoint). A lit or exploded barrel comes back un-lit, visible
## and solid, ready to be hit again. Idempotent: a barrel that was
## never touched is unchanged.
func reset_to_initial() -> void:
	is_lit = false
	exploded = false
	flash_count = 0
	_fuse_timer = 0.0
	_flash_timer = 0.0
	_flash_on = false
	if sprite != null:
		sprite.modulate = Color(1, 1, 1, 1)
		sprite.visible = true
	if collision_shape != null:
		collision_shape.set_deferred("disabled", false)

func _fx() -> Node:
	return get_tree().get_first_node_in_group("impact_fx")

func _sfx() -> Node:
	return get_tree().get_first_node_in_group("sfx")

func take_damage(amount: int, from_direction: float, heavy: bool = false, launch: bool = false) -> void:
	# Same signature the player's sword calls on enemies. A sword hit
	# lights the fuse; once lit (or exploded) further hits do nothing.
	if is_lit or exploded:
		return
	is_lit = true
	_fuse_timer = fuse_time
	_flash_timer = 0.0
	_flash_on = false
	# Small spark burst at the fuse tip when it lights.
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst"):
		fx.burst(global_position + Vector2(0, -46), Color(1, 0.8, 0.2, 1), 8, 120.0)

func _physics_process(delta: float) -> void:
	if not is_lit or exploded:
		return
	_fuse_timer -= delta
	_flash_timer -= delta
	if _flash_timer <= 0.0:
		_flash_timer = 0.07
		_flash_on = not _flash_on
		flash_count += 1
		sprite.modulate = Color(1, 0.25, 0.25, 1) if _flash_on else Color(1, 1, 1, 1)
	if _fuse_timer <= 0.0:
		_explode()

func _explode() -> void:
	if exploded:
		return
	exploded = true
	is_lit = false
	var center: Vector2 = global_position + Vector2(0, -24)
	# FX first: sparks, hit-stop, shake, boom - every call guarded,
	# so a missing helper never aborts the damage below.
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst"):
		fx.burst(center, Color(1, 0.6, 0.15, 1), 28, 420.0)
		fx.burst(center, Color(1, 0.9, 0.3, 1), 16, 300.0)
		fx.burst(center, Color(0.9, 0.9, 0.9, 1), 10, 200.0)
	if fx != null and fx.has_method("hit_stop"):
		fx.hit_stop(0.12)
	var camera: Node = get_tree().get_first_node_in_group("camera")
	if camera != null and camera.has_method("shake"):
		camera.shake(18.0, 0.5)
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_explosion"):
		sfx.play_explosion()
	# Damage enemies in the blast. Heavy flag gives the big knockback.
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy == null or not is_instance_valid(enemy):
			continue
		if not enemy.has_method("take_damage"):
			continue
		if enemy.global_position.distance_to(center) <= blast_radius:
			var direction: float = 1.0 if enemy.global_position.x >= global_position.x else -1.0
			enemy.take_damage(damage, direction, true, false)
	# Damage the player in the blast. take_damage handles the player's
	# own dodge / block / parry / i-frames, so this never bypasses them.
	for player in get_tree().get_nodes_in_group("player"):
		if player == null or not is_instance_valid(player):
			continue
		if not player.has_method("take_damage"):
			continue
		if player.global_position.distance_to(center) <= blast_radius:
			var direction: float = 1.0 if player.global_position.x >= global_position.x else -1.0
			player.take_damage(damage, direction)
	# Break cracked walls in range.
	for wall in get_tree().get_nodes_in_group("destructible_wall"):
		if wall != null and is_instance_valid(wall) and wall.has_method("on_explosion"):
			wall.on_explosion(center, wall_break_radius)
	# The barrel is consumed by its own blast: hidden and non-solid.
	# It is NOT freed, so reset_to_initial() can bring it back when
	# the player respawns at a checkpoint.
	collision_shape.set_deferred("disabled", true)
	sprite.visible = false
