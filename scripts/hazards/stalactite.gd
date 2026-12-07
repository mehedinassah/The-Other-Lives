extends Node2D
class_name Stalactite

# Falling debris (Chapter 1, small hazard).
#
# A cracked stalactite hangs above a doorway / passage. When the
# player walks under it, it cracks (click + a dust puff + a visible
# shake), then falls after crack_delay (0.5s). If it hits the player
# it deals damage 1 (through the player's own take_damage, so dodge /
# block / i-frames still apply). It does NOT respawn on its own:
# reset() puts it back on the ceiling, ready to fall again - the
# level calls reset() when the player respawns at a checkpoint.
#
# The trigger zone is the whole drop column below the stalactite, so
# the player is warned as soon as they walk under it, not only when
# they are exactly beneath the tip. All helper calls are guarded.

@export var crack_delay: float = 0.5
@export var damage: int = 1
@export var gravity: float = 980.0
@export var floor_y: float = 656.0

var state: String = "idle"
var cracked: bool = false
var fall_count: int = 0

var _timer: float = 0.0
var _fall_speed: float = 0.0
var _hit_done: bool = false
var _land_offset: float = 108.0

@onready var trigger_area: Area2D = $TriggerArea
@onready var falling: Node2D = $Falling
@onready var visual: Sprite2D = $Falling/Visual
@onready var hit_area: Area2D = $Falling/HitArea

func _ready() -> void:
	add_to_group("resettable")
	# Fallback texture if the scene was built without one.
	if visual != null and visual.texture == null:
		var tex: Texture2D = load("res://assets/sprites/hazards/stalactite.png")
		if tex != null:
			visual.texture = tex
	# Distance from the hang point to the floor: the sprite is 48px
	# tall, so the tip reaches the floor after this drop.
	_land_offset = floor_y - (global_position.y + 48.0)
	if hit_area != null:
		hit_area.monitoring = false
		hit_area.body_entered.connect(_on_hit_body_entered)
	if trigger_area != null:
		trigger_area.body_entered.connect(_on_trigger_body_entered)

func _fx() -> Node:
	return get_tree().get_first_node_in_group("impact_fx")

func _sfx() -> Node:
	return get_tree().get_first_node_in_group("sfx")

func _on_trigger_body_entered(body: Node2D) -> void:
	if state != "idle":
		return
	if not body.is_in_group("player"):
		return
	_start_cracking()

func _start_cracking() -> void:
	state = "cracking"
	cracked = true
	_timer = crack_delay
	# Warning: a crack sound + a dust puff at the ceiling.
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_crack"):
		sfx.play_crack()
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst"):
		fx.burst(global_position + Vector2(0, 24), Color(0.6, 0.58, 0.55, 1), 10, 120.0)

func _on_hit_body_entered(body: Node2D) -> void:
	if state != "falling":
		return
	if _hit_done:
		return
	if not body.is_in_group("player"):
		return
	if not body.has_method("take_damage"):
		return
	_hit_done = true
	var from_direction: float = 1.0
	if body.global_position.x < global_position.x:
		from_direction = -1.0
	body.take_damage(damage, from_direction)

func _physics_process(delta: float) -> void:
	match state:
		"cracking":
			# The stalactite shakes on the ceiling while it cracks.
			if visual != null:
				visual.position.x = randf_range(-1.5, 1.5)
			_timer -= delta
			if _timer <= 0.0:
				_start_falling()
		"falling":
			_fall_speed += gravity * delta
			falling.position.y += _fall_speed * delta
			if falling.position.y >= _land_offset:
				falling.position.y = _land_offset
				_land()

func _start_falling() -> void:
	state = "falling"
	fall_count += 1
	_fall_speed = 0.0
	if visual != null:
		visual.position.x = 0.0
	if hit_area != null:
		hit_area.monitoring = true

func _land() -> void:
	state = "landed"
	if hit_area != null:
		hit_area.monitoring = false
	# Thud: dust burst + sound + a small shake.
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst"):
		fx.burst(global_position + Vector2(0, _land_offset + 24), Color(0.6, 0.58, 0.55, 1), 16, 200.0)
	var camera: Node = get_tree().get_first_node_in_group("camera")
	if camera != null and camera.has_method("shake"):
		camera.shake(6.0, 0.2)
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_thud"):
		sfx.play_thud()

## Level-reset entry point (called when the player respawns at a
## checkpoint). Same as reset(); kept under this name so the central
## reset can find every hazard by one method name.
func reset_to_initial() -> void:
	reset()


func reset() -> void:
	# Back on the ceiling, ready to fall again. Called when the player
	# respawns at a checkpoint. If the player is already standing under
	# it, it cracks at once - they are under a cracked stalactite.
	state = "idle"
	cracked = false
	_hit_done = false
	_fall_speed = 0.0
	_timer = 0.0
	if falling != null:
		falling.position = Vector2.ZERO
	if visual != null:
		visual.position = Vector2(0, 24)
	if hit_area != null:
		hit_area.monitoring = false
	if trigger_area != null:
		for body in trigger_area.get_overlapping_bodies():
			if body.is_in_group("player"):
				_start_cracking()
				break
