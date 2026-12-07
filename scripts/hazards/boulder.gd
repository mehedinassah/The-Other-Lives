extends CharacterBody2D
class_name Boulder

# Boulder hazard (Chapter 1, Zone C).
#
# A large round stone rests in a cradle at the top of a slope. When
# the player crosses the trigger zone (or attacks the cradle /
# boulder with the sword), it is released and rolls down the slope,
# gaining speed. On contact while rolling it damages the player
# (dmg 1) and enemies (dmg 2 - it can crush a swordsman outright)
# through their own take_damage, so dodge / block / i-frames still
# apply. It rolls until it hits a wall or settles on flat ground,
# or falls into a pit. Once stopped it becomes a solid platform the
# player can stand on.
#
# Layers: on layers 1+2, so the player's sword (mask 2) can hit it
# and the player (mask 1) can stand on it. Mask 1, so it collides
# with the world and the player - but NOT with enemies (layer 2),
# so it rolls through a swordsman instead of being blocked by him.
# While rolling it also holds a collision exception with the player,
# so a player standing in its path takes the hit and is knocked
# aside instead of stopping the stone. The exception is removed
# when it stops, so the stopped boulder is solid.
#
# Every call into helper systems (ImpactFX, SFX, camera) is guarded
# with has_method, so a missing helper never aborts damage/physics.

enum State { REST, ROLLING, STOPPED, FALLEN }

@export var roll_direction: float = 1.0
@export var start_speed: float = 80.0
@export var max_speed: float = 520.0
@export var acceleration: float = 300.0
@export var flat_friction: float = 220.0
@export var uphill_deceleration: float = 500.0
@export var damage_player: int = 1
@export var damage_enemy: int = 2
@export var fall_y: float = 900.0
@export var trigger_offset: Vector2 = Vector2(-120, -40)
@export var trigger_size: Vector2 = Vector2(100, 140)
@export var cradle_angle_degrees: float = 0.0

const RADIUS: float = 20.0
const STOP_SPEED: float = 5.0

var state: int = State.REST
var roll_speed: float = 0.0
var is_released: bool = false
var is_stopped: bool = false

var _hit_bodies: Array = []
var _cradle_parts: Array = []
var _start_position: Vector2 = Vector2.ZERO

@onready var sprite: Sprite2D = $Visual
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var damage_area: Area2D = $DamageArea
@onready var trigger_area: Area2D = $TriggerArea
@onready var trigger_shape: CollisionShape2D = $TriggerArea/CollisionShape2D

func _ready() -> void:
	add_to_group("resettable")
	add_to_group("boulder")
	_start_position = position
	# Stay glued to the slope while rolling fast.
	floor_snap_length = 8.0
	# Fallback texture if the scene was built without one: a missing
	# import must never break the script at load.
	if sprite != null and sprite.texture == null:
		var tex: Texture2D = load("res://assets/sprites/hazards/boulder.png")
		if tex != null:
			sprite.texture = tex
	# Trigger zone placement comes from the exports, so one scene
	# fits any slope: the zone sits up-slope of the cradle, where
	# the player walks before reaching the boulder.
	if trigger_area != null:
		trigger_area.position = trigger_offset
	if trigger_shape != null and trigger_shape.shape is RectangleShape2D:
		(trigger_shape.shape as RectangleShape2D).size = trigger_size
	# Cradle wedges: tilt them to the slope so they sit flat.
	for part in get_children():
		if part is Polygon2D and part.name.begins_with("Cradle"):
			part.rotation_degrees = cradle_angle_degrees
			_cradle_parts.append(part)
	if damage_area != null:
		damage_area.body_entered.connect(_on_damage_body_entered)
		damage_area.body_exited.connect(_on_damage_body_exited)
	if trigger_area != null:
		trigger_area.body_entered.connect(_on_trigger_body_entered)

func _fx() -> Node:
	return get_tree().get_first_node_in_group("impact_fx")

func _sfx() -> Node:
	return get_tree().get_first_node_in_group("sfx")

func _camera_shake(strength: float, duration: float) -> void:
	var camera: Node = get_tree().get_first_node_in_group("camera")
	if camera != null and camera.has_method("shake"):
		camera.shake(strength, duration)

## Level-reset entry point (called when the player respawns at a
## checkpoint). Back in the cradle at its start position, trigger
## re-armed, rolling state cleared. Idempotent: a boulder that was
## never released is unchanged. Safe mid-roll and after falling into
## a pit (collision / areas / sprite are restored too).
func reset_to_initial() -> void:
	state = State.REST
	is_released = false
	is_stopped = false
	roll_speed = 0.0
	velocity = Vector2.ZERO
	_hit_bodies.clear()
	position = _start_position
	rotation = 0.0
	if sprite != null:
		sprite.visible = true
		sprite.rotation = 0.0
	if collision_shape != null:
		collision_shape.set_deferred("disabled", false)
	if damage_area != null:
		damage_area.set_deferred("monitoring", true)
	if trigger_area != null:
		trigger_area.set_deferred("monitoring", true)
	for part in _cradle_parts:
		if is_instance_valid(part):
			part.visible = true
	# Solid again: drop the rolling collision exception with the
	# player, so the cradled boulder blocks like a rock.
	for player in get_tree().get_nodes_in_group("player"):
		if player is PhysicsBody2D:
			remove_collision_exception_with(player)


func release() -> void:
	# The stone leaves the cradle. One-way until the player respawns:
	# reset_to_initial() puts it back in the cradle.
	if state != State.REST:
		return
	state = State.ROLLING
	is_released = true
	roll_speed = start_speed
	for part in _cradle_parts:
		if is_instance_valid(part):
			part.visible = false
	# While rolling, the player cannot physically block the stone:
	# they take the hit and are knocked aside instead.
	for player in get_tree().get_nodes_in_group("player"):
		if player is PhysicsBody2D:
			add_collision_exception_with(player)
	# Dust kicked up as it breaks free of the cradle.
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst"):
		fx.burst(global_position + Vector2(0, RADIUS), Color(0.6, 0.58, 0.55, 1), 10, 140.0)

func take_damage(amount: int, from_direction: float, heavy: bool = false, launch: bool = false) -> void:
	# Same signature the player's sword calls on enemies, so a sword
	# hit on the cradle / boulder releases it. A rolling or stopped
	# boulder is just a rock: further hits do nothing.
	if state == State.REST:
		release()

func _physics_process(delta: float) -> void:
	match state:
		State.REST:
			# Held in the cradle: no gravity once settled, no drift.
			# If it was placed a hair above the slope, let gravity
			# settle it onto the surface first.
			if is_on_floor():
				velocity = Vector2.ZERO
			else:
				velocity.y += get_gravity().y * delta
			move_and_slide()
		State.ROLLING:
			if not is_on_floor():
				velocity.y += get_gravity().y * delta
			else:
				# Downhill: gain speed. Flat: friction slows it.
				# Uphill: it bleeds speed fast.
				# The floor normal tilts TOWARD downhill: on a slope
				# descending to the right, normal.x is positive.
				var normal_x: float = get_floor_normal().x
				if normal_x * roll_direction > 0.05:
					roll_speed = minf(max_speed, roll_speed + acceleration * delta)
				elif normal_x * roll_direction < -0.05:
					roll_speed = move_toward(roll_speed, 0.0, uphill_deceleration * delta)
				else:
					roll_speed = move_toward(roll_speed, 0.0, flat_friction * delta)
				if roll_speed <= STOP_SPEED:
					_stop(false)
					return
			velocity.x = roll_direction * roll_speed
			# Spin the sprite so the roll reads: one full turn per
			# circumference travelled.
			if sprite != null:
				sprite.rotation += roll_direction * roll_speed * delta / RADIUS
			move_and_slide()
			if is_on_wall():
				_stop(true)
				return
			if global_position.y > fall_y:
				_fall()
		State.STOPPED:
			# A solid platform now: the player can stand on it.
			velocity = Vector2.ZERO
			move_and_slide()
		State.FALLEN:
			pass

func _stop(hit_wall: bool) -> void:
	if state != State.ROLLING:
		return
	state = State.STOPPED
	is_stopped = true
	roll_speed = 0.0
	velocity = Vector2.ZERO
	# Solid again: the player can stand on the stopped boulder.
	for player in get_tree().get_nodes_in_group("player"):
		if player is PhysicsBody2D:
			remove_collision_exception_with(player)
	# Dust where it came to rest.
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst"):
		fx.burst(global_position + Vector2(0, RADIUS), Color(0.6, 0.58, 0.55, 1), 14, 180.0)
	if hit_wall:
		# A proper thud: sparks of dust, a heavy boom, shake.
		if fx != null and fx.has_method("hit_stop"):
			fx.hit_stop(0.08)
		_camera_shake(10.0, 0.3)
		var sfx: Node = _sfx()
		if sfx != null and sfx.has_method("play_heavy"):
			sfx.play_heavy()

func _fall() -> void:
	# Rolled into a pit: it drops out of play and is gone.
	if state == State.FALLEN:
		return
	state = State.FALLEN
	velocity = Vector2.ZERO
	collision_shape.set_deferred("disabled", true)
	if damage_area != null:
		damage_area.set_deferred("monitoring", false)
	if trigger_area != null:
		trigger_area.set_deferred("monitoring", false)
	if sprite != null:
		sprite.visible = false

func _on_trigger_body_entered(body: Node2D) -> void:
	if state != State.REST:
		return
	if body.is_in_group("player"):
		release()

func _on_damage_body_entered(body: Node2D) -> void:
	if state != State.ROLLING:
		return
	if body in _hit_bodies:
		return
	if not body.has_method("take_damage"):
		return
	# Only the player and enemies take damage: the floor is on
	# layer 1 too, so the group check keeps static bodies out.
	var is_player: bool = body.is_in_group("player")
	var is_enemy: bool = body.is_in_group("enemy")
	if not is_player and not is_enemy:
		return
	_hit_bodies.append(body)
	var direction: float = 1.0 if body.global_position.x >= global_position.x else -1.0
	# Damage through the target's own take_damage, so the player's
	# dodge / block / parry / i-frames still apply.
	if is_enemy:
		body.take_damage(damage_enemy, direction, true, false)
	else:
		body.take_damage(damage_player, direction)
	# Dust + a thud where it connects.
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst"):
		fx.burst(body.global_position + Vector2(0, -24), Color(0.65, 0.62, 0.58, 1), 10, 180.0)
	if is_enemy:
		var sfx: Node = _sfx()
		if sfx != null and sfx.has_method("play_heavy"):
			sfx.play_heavy()

func _on_damage_body_exited(body: Node2D) -> void:
	_hit_bodies.erase(body)
