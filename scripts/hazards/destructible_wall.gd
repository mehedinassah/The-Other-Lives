extends StaticBody2D
class_name DestructibleWall

# Cracked stone wall. A real, solid obstacle until an explosion breaks
# it: collision layer 1, so the player (mask 1) cannot pass through.
# TNT calls on_explosion(pos, radius); destroy() breaks it outright.
# Breaking throws a debris burst, disables the collision and hides the
# sprite - the passage is open until reset_to_initial() restores the
# wall when the player respawns at a checkpoint. The node is never
# freed, so the reset can always bring it back.

var broken: bool = false

@onready var sprite: Sprite2D = $Visual
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	add_to_group("resettable")
	# Fallback texture if the scene was built without one: a missing
	# import must never break the script at load.
	if sprite.texture == null:
		var tex: Texture2D = load("res://assets/sprites/hazards/cracked_wall.png")
		if tex != null:
			sprite.texture = tex


## Level-reset entry point (called when the player respawns at a
## checkpoint). A broken wall comes back solid and visible.
## Idempotent: a wall that was never broken is unchanged.
func reset_to_initial() -> void:
	broken = false
	if sprite != null:
		sprite.visible = true
	if collision_shape != null:
		collision_shape.set_deferred("disabled", false)

func on_explosion(explosion_pos: Vector2, radius: float) -> void:
	if broken:
		return
	if global_position.distance_to(explosion_pos) <= radius:
		destroy()

func destroy() -> void:
	if broken:
		return
	broken = true
	var center: Vector2 = global_position + Vector2(0, -32)
	var fx: Node = get_tree().get_first_node_in_group("impact_fx")
	if fx != null and fx.has_method("burst"):
		fx.burst(center, Color(0.55, 0.55, 0.62, 1), 20, 260.0)
		fx.burst(center, Color(0.35, 0.33, 0.4, 1), 12, 180.0)
	var sfx: Node = get_tree().get_first_node_in_group("sfx")
	if sfx != null and sfx.has_method("play_heavy"):
		sfx.play_heavy()
	collision_shape.set_deferred("disabled", true)
	sprite.visible = false
	# Not freed: reset_to_initial() restores the wall when the player
	# respawns at a checkpoint.
