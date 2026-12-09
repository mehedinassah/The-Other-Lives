extends StaticBody2D
class_name BreakableDoor

# Phase 2 (Publishable Feel, 2026-12-09) - a breakable door: a boarded-up
# doorway that blocks passage until the player smashes it. Dead Cells
# signature: slash it with the sword OR barge it with a dash.
#
# Collision layer 3 (layers 1 + 2): layer 1 so the player and enemies
# collide with it and cannot pass; layer 2 so the player's SwordArea
# (mask 2) detects it. It deliberately has NO take_damage() method, so
# archer arrows, enemy attacks and Arash's bolt can never break it by
# accident (they all gate on has_method("take_damage") and skip bodies
# without it). Only two things break it:
#   - hit_by_sword(), called from the small hook at the top of
#     player._on_sword_body_entered() (sword and spin both flow through
#     there; the SwordArea is only monitoring during active swing
#     frames, so walking up to a door never breaks it).
#   - dashing into it: _physics_process() polls the child DashArea for
#     the player while is_dashing, and requires the dash to be aimed
#     TOWARD the door (a dash away from it while overlapping does not
#     break it).
#
# Breaking throws wood debris (ImpactFX), plays the door_break sound
# (SFX), shakes the camera and hit-stops briefly. All helper calls are
# guarded with has_method / group checks, following the
# destructible_wall pattern: a failed effect must never abort the break.
#
# Reset decision: the door RESETS on respawn (group "resettable",
# reset_to_initial()). It guards optional rooms / shortcuts, not
# permanent progress - the same rule as the rune door, the portcullises
# and the destructible walls ("puzzles reset, permanent progress stays").
# The HP heart behind the Zone B doors stays granted; the doors just
# need one more swing to re-enter an already-looted room.
#
# Exports: door_height (192 = full door, 64 = low barricade under the
# CollapsedStair ceiling). The collision shape, the dash area and the
# sprite region are built from the exports in _ready(), following the
# Climbable pattern, so one scene covers both variants. The barricade
# uses the bottom 64px band of the 192px texture as its region.

@export var door_height: float = 192.0
@export var door_width: float = 64.0

const TEXTURE_HEIGHT: float = 192.0

var broken: bool = false

@onready var sprite: Sprite2D = $Visual
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var dash_area: Area2D = $DashArea
@onready var dash_shape: CollisionShape2D = $DashArea/CollisionShape2D

func _ready() -> void:
	add_to_group("resettable")
	add_to_group("breakable_door")
	# Build the shapes from the exports (Climbable pattern).
	var body_shape := RectangleShape2D.new()
	body_shape.size = Vector2(door_width, door_height)
	collision_shape.shape = body_shape
	collision_shape.position = Vector2(0, -door_height * 0.5)
	var area_shape := RectangleShape2D.new()
	area_shape.size = Vector2(door_width + 16.0, door_height + 16.0)
	dash_shape.shape = area_shape
	dash_shape.position = Vector2(0, -door_height * 0.5)
	# Sprite: full texture for a full door; the bottom band for a low
	# barricade (that band is drawn as a self-contained 2-plank
	# barricade). The sprite is centred on the door, node at floor level.
	sprite.position = Vector2(0, -door_height * 0.5)
	if door_height < TEXTURE_HEIGHT:
		sprite.region_enabled = true
		sprite.region_rect = Rect2(0, TEXTURE_HEIGHT - door_height, door_width, door_height)

func _physics_process(_delta: float) -> void:
	if broken:
		return
	if dash_area == null or not dash_area.monitoring:
		return
	for body in dash_area.get_overlapping_bodies():
		if not body.is_in_group("player"):
			continue
		if body.get("is_dashing") != true:
			continue
		# Only a dash aimed AT the door barges it: dashing away while
		# overlapping (e.g. standing against it and dashing off) does
		# not break it. _dash_direction is set at dash start and holds
		# for the whole dash; fall back to breaking if it is unreadable.
		var dash_dir = body.get("_dash_direction")
		if dash_dir != null and dash_dir != 0.0:
			var dir_to_door: float = signf(global_position.x - body.global_position.x)
			if dir_to_door != 0.0 and signf(float(dash_dir)) != dir_to_door:
				continue
		break_door()
		return

## Called by the player's sword hook (player._on_sword_body_entered).
## Any sword hit breaks the door outright - one swing, no HP.
func hit_by_sword(_amount: int, from_direction: float) -> void:
	break_door()

func break_door() -> void:
	if broken:
		return
	broken = true
	var center: Vector2 = global_position + Vector2(0, -door_height * 0.5)
	var fx: Node = get_tree().get_first_node_in_group("impact_fx")
	if fx != null:
		if fx.has_method("burst"):
			fx.burst(center, Color(0.57, 0.4, 0.2, 1), 20, 280.0)
			fx.burst(center, Color(0.4, 0.27, 0.13, 1), 12, 190.0)
			fx.burst(center, Color(0.7, 0.52, 0.29, 1), 8, 220.0)
		if fx.has_method("hit_stop"):
			fx.hit_stop(0.06)
	var sfx: Node = get_tree().get_first_node_in_group("sfx")
	if sfx != null and sfx.has_method("play_door_break"):
		sfx.play_door_break()
	var camera: Node = get_tree().get_first_node_in_group("camera")
	if camera != null and camera.has_method("shake"):
		camera.shake(6.0, 0.2)
	collision_shape.set_deferred("disabled", true)
	dash_area.set_deferred("monitoring", false)
	sprite.visible = false
	# Not freed: reset_to_initial() restores the door on respawn.

## Level-reset entry point (called when the player respawns at a
## checkpoint). A broken door comes back solid and visible.
## Idempotent: a door that was never broken is unchanged.
func reset_to_initial() -> void:
	broken = false
	if sprite != null:
		sprite.visible = true
	if collision_shape != null:
		collision_shape.set_deferred("disabled", false)
	if dash_area != null:
		dash_area.set_deferred("monitoring", true)
