extends CharacterBody2D
class_name Archer

# Chapter 1 - Hooded Archer (ranged enemy, distinct from the swordsman).
# Stationed on a ledge: it does not patrol the floor and never fights
# in melee. Behaviour:
#   IDLE    - bow down, waiting. Notices the player in range + line of
#             sight and starts to aim.
#   AIM     - 0.5s telegraph: bow drawn (aim pose, gold glow) and a faint
#             aiming line to the player. Cancelled if the player leaves
#             range, breaks line of sight, or climbs onto the ledge.
#   RECOVER - brief pause after loosing an arrow, then aims again.
#   RETREAT - the player climbed onto its ledge: back away along the
#             ledge (clamped to ledge_left / ledge_right), never melee.
#   STAGGER - hit reaction. STUNNED - parried (player parry stuns it).
#   DEFEATED - dead; respawns at its post after respawn_time.
#
# The arrow is a Projectile with gravity (an arc, not a straight bolt):
# fired with a ballistic initial velocity so it lands on the player.
# HP 2: two sword hits, or one heavy hit.
#
# Sprite is the archer placeholder (assets/make_archer_sprites.py).
# Proper hand-drawn archer art can replace it later with the same
# filenames.

@export var max_health: int = 2
@export var respawn_time: float = 2.0
@export var detect_range: float = 400.0
@export var aim_time: float = 0.5
@export var fire_cooldown: float = 1.2
@export var retreat_speed: float = 100.0
@export var retreat_range: float = 220.0
# Halved from 520 (2026-12-09, Publishable Feel): at 520 px/s the
# arrow outran the player (run 190) and the flight time at combat
# range was too short to dodge after the shot left the bow, so the
# arrow felt locked on. Arash's bolt is untouched - its 520 px/s
# lives in transformation.gd, not here.
@export var arrow_speed: float = 260.0
@export var arrow_gravity: float = 500.0
@export var arrow_range: float = 700.0
# Ledge the archer retreats along. 0 / 0 means "derive from the spawn
# position +-110" - set these explicitly in a level when the ledge
# is wider or narrower than that.
@export var ledge_left: float = 0.0
@export var ledge_right: float = 0.0

enum State { IDLE, AIM, RECOVER, RETREAT, STAGGER, STUNNED, DEFEATED }

const ARROW_SCENE: PackedScene = preload("res://scenes/combat/arrow.tscn")
const IDLE_TEX: Texture2D = preload("res://assets/sprites/enemies/archer.png")
const AIM_TEX: Texture2D = preload("res://assets/sprites/enemies/archer_aim.png")
const HURT_TEX: Texture2D = preload("res://assets/sprites/enemies/archer_hurt.png")
const DEAD_TEX: Texture2D = preload("res://assets/sprites/enemies/archer_dead.png")

var health: int = 2
var state: int = State.IDLE
var _state_timer: float = 0.0
var _respawn_timer: float = 0.0
var _spawn_position: Vector2 = Vector2.ZERO
var _flash_timer: float = 0.0
var _player: Node2D = null
var _dodge_passable: bool = false
var _corpse_settled: bool = false
var _floor_body: Node2D = null
# Dashed aim line: pre-created Line2D dash segments, laid along the
# bow -> player direction while aiming ("- - - -"). The old solid
# AimLine node is kept in the scene but never shown.
const DASH_COUNT: int = 14
const DASH_LEN: float = 12.0
const DASH_GAP: float = 10.0
const DASH_COLOR: Color = Color(1, 0.9, 0.5, 0.35)
var _aim_dashes: Node2D = null
var _dash_lines: Array[Line2D] = []

@onready var visual: Sprite2D = $Visual
@onready var hp_label: Label = $HpLabel
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var aim_line: Line2D = $AimLine

# Stage 5 helpers: sparks / hit-stop / sound / camera shake.
func _fx() -> Node:
	return get_tree().get_first_node_in_group("impact_fx")

func _sfx() -> Node:
	return get_tree().get_first_node_in_group("sfx")

func _camera_shake(strength: float, duration: float) -> void:
	var camera: Node = get_tree().get_first_node_in_group("camera")
	if camera != null and camera.has_method("shake"):
		camera.shake(strength, duration)

func stun(duration: float) -> void:
	# Called by a successful player parry. Interrupts the aim and
	# leaves the archer vulnerable.
	if state == State.DEFEATED:
		return
	visual.modulate = Color(1, 1, 0.6, 1)
	_set_state(State.STUNNED, duration)

func set_dodge_passable(passable: bool) -> void:
	_dodge_passable = passable
	_update_collision()

func _update_collision() -> void:
	# NOTE: DEFEATED does NOT disable collision here. A dead archer
	# must keep colliding while it falls, or it falls through the
	# floor forever (the DEFEATED branch disables collision once it
	# has landed, like the flyer). Respawn re-enables via this call.
	collision_shape.set_deferred("disabled", _dodge_passable)

func _ready() -> void:
	health = max_health
	_spawn_position = global_position
	if ledge_left == 0.0 and ledge_right == 0.0:
		ledge_left = _spawn_position.x - 110.0
		ledge_right = _spawn_position.x + 110.0
	_build_aim_dashes()
	_set_state(State.IDLE, 0.0)
	_update_hp_label()

func _build_aim_dashes() -> void:
	_aim_dashes = Node2D.new()
	_aim_dashes.name = "AimDashes"
	add_child(_aim_dashes)
	for i in DASH_COUNT:
		var dash := Line2D.new()
		dash.width = 1.5
		dash.default_color = DASH_COLOR
		dash.points = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])
		dash.visible = false
		_aim_dashes.add_child(dash)
		_dash_lines.append(dash)
	# The old solid line is retired: the dashes replace it.
	aim_line.visible = false

func _set_state(new_state: int, duration: float) -> void:
	state = new_state
	_state_timer = duration
	# Only visible while aiming; the solid AimLine stays hidden.
	aim_line.visible = false
	if _aim_dashes != null:
		_aim_dashes.visible = new_state == State.AIM
	if new_state != State.AIM and _flash_timer <= 0.0:
		visual.modulate = Color(1, 1, 1, 1)

func _physics_process(delta: float) -> void:
	if global_position.y > 900.0 and state != State.DEFEATED:
		_respawn()
		return
	if _dodge_passable:
		# The player's dash disables this enemy's shape so Arash
		# can pass through — but a disabled shape also removes
		# the floor under it. Hold vertical motion while passable,
		# or gravity would sink the enemy through the floor for
		# the length of the dash. Gravity is guarded below, and
		# the corpse-settle check is skipped while passable.
		velocity.y = 0.0
	if state == State.DEFEATED:
		# Stay dead until the player respawns at a checkpoint.
		if _corpse_settled:
			return
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		if _dodge_passable:
			velocity.y = 0.0
		elif not is_on_floor():
			velocity.y += get_gravity().y * delta
		elif absf(velocity.x) < 5.0:
			# Settled on the floor: stop blocking the player and stop
			# simulating. Disabling the shape makes is_on_floor() go
			# false, so without this flag gravity would pull the
			# corpse through the floor.
			velocity = Vector2.ZERO
			collision_shape.set_deferred("disabled", true)
			_corpse_settled = true
			return
		else:
			velocity.y = 0.0
		move_and_slide()
		return
	if not is_on_floor() and not _dodge_passable:
		velocity.y += get_gravity().y * delta
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0 and state != State.AIM:
			visual.modulate = Color(1, 1, 1, 1)
	if _state_timer > 0.0:
		_state_timer -= delta

	if _player == null:
		_player = get_tree().get_first_node_in_group("player")
		if _player == null:
			_player = get_parent().get_node_or_null("Player")
		if _player != null:
			# The player body shares the terrain's collision layer, so
			# without this exception move_and_slide() treats the player
			# as a wall: dropping onto an enemy squeezes it into the
			# floor. The player never collides with enemies (its mask
			# excludes their layer), so this collision is one-way noise.
			add_collision_exception_with(_player as CollisionObject2D)

	var distance: float = 9999.0
	var to_player: float = 0.0
	var vertical: float = 9999.0
	if _player != null:
		to_player = _player.global_position.x - global_position.x
		distance = absf(to_player)
		vertical = absf(_player.global_position.y - global_position.y)

	match state:
		State.IDLE:
			velocity.x = 0.0
			if _player_on_ledge_close(distance, vertical):
				_set_state(State.RETREAT, 0.0)
			elif _player_in_range(distance, vertical) and _has_line_of_sight():
				_set_state(State.AIM, aim_time)
		State.AIM:
			# Telegraph: face the player, bow glowing, aiming line out.
			velocity.x = 0.0
			if _player != null:
				visual.scale.x = 1.0 if to_player > 0.0 else -1.0
				_update_aim_line()
			visual.modulate = Color(1, 0.85, 0.4, 1)
			if _player_on_ledge_close(distance, vertical):
				_set_state(State.RETREAT, 0.0)
			elif not _player_in_range(distance, vertical) or not _has_line_of_sight():
				# Player dodged away or broke line of sight: lower the bow.
				_set_state(State.IDLE, 0.0)
			elif _state_timer <= 0.0:
				_fire()
		State.RECOVER:
			velocity.x = 0.0
			if _player_on_ledge_close(distance, vertical):
				_set_state(State.RETREAT, 0.0)
			elif _state_timer <= 0.0:
				_set_state(State.IDLE, 0.0)
		State.RETREAT:
			# Back away from the player along the ledge. Never melee.
			if not _player_on_ledge_close(distance, vertical):
				velocity.x = 0.0
				_set_state(State.IDLE, 0.0)
			elif _player != null:
				var direction: float = -1.0 if to_player > 0.0 else 1.0
				velocity.x = direction * retreat_speed
				visual.scale.x = -direction
		State.STAGGER:
			velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
			if _state_timer <= 0.0:
				_set_state(State.IDLE, 0.0)
		State.STUNNED:
			velocity.x = 0.0
			visual.modulate = Color(1, 1, 0.6, 1)
			if _state_timer <= 0.0:
				visual.modulate = Color(1, 1, 1, 1)
				_set_state(State.IDLE, 0.0)

	_update_animation()
	# Soft separation: if the player drops onto (or walks into) this
	# enemy, step aside instead of sharing the same spot. Direction
	# is away from the player's centre; stunned enemies stay put
	# until they recover.
	if _player != null and state != State.DEFEATED and state != State.STUNNED:
		var sep_dx: float = global_position.x - _player.global_position.x
		var sep_dy: float = global_position.y - _player.global_position.y
		if absf(sep_dx) < 36.0 and absf(sep_dy) < 52.0:
			var sep_dir: float = signf(sep_dx)
			if sep_dir == 0.0:
				sep_dir = 1.0 if visual.scale.x >= 0.0 else -1.0
			velocity.x = sep_dir * 180.0
	move_and_slide()
	# Stay on the ledge: knockback and retreat can never push the
	# archer off its post (it has nowhere to go on the floor).
	global_position.x = clampf(global_position.x, ledge_left, ledge_right)
	_update_floor_body()

func _player_in_range(distance: float, vertical: float) -> bool:
	return _player != null and distance < detect_range and vertical < 300.0

func _player_on_ledge_close(distance: float, vertical: float) -> bool:
	# Same height as the archer and near: the player climbed up here.
	return _player != null and vertical < 48.0 and distance < retreat_range

func _has_line_of_sight() -> bool:
	# Ray from the bow to the player's chest. The ledge the archer
	# stands on is excluded (the ray to a player below would always
	# cross it); anything else in the way blocks the shot, and the
	# player themself counts as a clear line.
	if _player == null:
		return false
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	if space == null:
		return true
	var from: Vector2 = global_position + Vector2(0, -24)
	var to: Vector2 = _player.global_position + Vector2(0, -24)
	var exclude: Array[RID] = [get_rid()]
	if _floor_body != null:
		exclude.append(_floor_body.get_rid())
	var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(from, to, 1, exclude)
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty():
		return true
	return hit.get("collider") == _player

func _update_floor_body() -> void:
	_floor_body = null
	for i in get_slide_collision_count():
		var collision: KinematicCollision2D = get_slide_collision(i)
		if collision.get_normal().y < -0.5:
			_floor_body = collision.get_collider()

func _update_aim_line() -> void:
	# Dashed line from the bow to the player's chest (local space):
	# dash segments of DASH_LEN separated by DASH_GAP, laid along
	# the bow -> player direction. Segments past the player are hidden.
	if _aim_dashes == null or _player == null:
		return
	var bow: Vector2 = Vector2(16.0 * visual.scale.x, -24.0)
	var target: Vector2 = to_local(_player.global_position + Vector2(0, -24))
	var to_target: Vector2 = target - bow
	var total_len: float = to_target.length()
	if total_len <= 0.01:
		for dash in _dash_lines:
			dash.visible = false
		return
	var direction: Vector2 = to_target / total_len
	var step: float = DASH_LEN + DASH_GAP
	for i in DASH_COUNT:
		var dash: Line2D = _dash_lines[i]
		var start_dist: float = float(i) * step
		if start_dist >= total_len:
			dash.visible = false
			continue
		var end_dist: float = minf(start_dist + DASH_LEN, total_len)
		dash.points = PackedVector2Array([
			bow + direction * start_dist,
			bow + direction * end_dist,
		])
		dash.visible = true

func _fire() -> void:
	if _player == null:
		_set_state(State.IDLE, 0.0)
		return
	var start: Vector2 = global_position + Vector2(20.0 * visual.scale.x, -24.0)
	var target: Vector2 = _player.global_position + Vector2(0, -24.0)
	var dx: float = target.x - start.x
	var dy: float = target.y - start.y
	# Ballistic aim: pick the initial vertical velocity so the arc
	# lands on the player's chest. Flight time comes from the TOTAL
	# distance, not just the horizontal gap: with dx alone, a player
	# directly below collapses flight_time to ~0 and the solved
	# velocity_y explodes to thousands of px/s straight down. Level
	# shots (dy = 0) are unchanged; downward shots lob in dodgeably.
	var flight_time: float = Vector2(dx, dy).length() / arrow_speed
	if flight_time < 0.05:
		flight_time = 0.05
	var velocity_y: float = dy / flight_time - 0.5 * arrow_gravity * flight_time
	var arrow: Area2D = ARROW_SCENE.instantiate()
	get_parent().add_child(arrow)
	# The arrow leaves the bow just above the archer's own ledge and
	# its arc dips through the ledge slab on the way down to a player
	# below: let it pass through that one body so the shot can reach
	# them. Every other floor still stops the arrow. (The arrow
	# visibly clips the ledge corner for a few pixels; standing the
	# archer at the ledge edge in a level avoids even that.)
	arrow.ignore_body = _floor_body
	arrow.global_position = start
	arrow.direction = 1.0 if dx >= 0.0 else -1.0
	# Horizontal speed matched to the flight time so the arrow
	# arrives over the player as it drops to chest height. Equals
	# arrow_speed for level shots; near-vertical shots drift slowly
	# sideways instead of spearing down.
	arrow.speed = absf(dx) / flight_time
	arrow.damage = 1
	arrow.gravity_strength = arrow_gravity
	arrow.velocity_y = velocity_y
	arrow.range = arrow_range
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_bow_twang"):
		sfx.play_bow_twang()
	_set_state(State.RECOVER, fire_cooldown)

func take_damage(amount: int, from_direction: float, heavy: bool = false, launch: bool = false, reflected: bool = false) -> void:
	if state == State.DEFEATED:
		return
	# Stunned: vulnerable, double damage (same rule as the swordsman)
	# — except for a reflected arrow, which always deals a flat 1
	# (the player's chosen rule).
	if state == State.STUNNED and not reflected:
		amount *= 2
	health -= amount
	_update_hp_label()
	visual.modulate = Color(1.8, 1.8, 1.8, 1)
	_flash_timer = 0.12
	# Light hit: small recoil. Heavy hit: strong knockback, long stagger.
	# Launch (upward slash): knocked up into the air.
	velocity.x = from_direction * (320.0 if heavy else 160.0)
	if launch:
		velocity.y = -260.0
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst") and fx.has_method("hit_stop"):
		if heavy:
			fx.burst(global_position + Vector2(0, -24), Color(1, 0.85, 0.2, 1), 16, 260.0)
			fx.hit_stop(0.2)
		else:
			fx.burst(global_position + Vector2(0, -24), Color(1, 1, 1, 1), 10, 180.0)
			fx.hit_stop(0.08)
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_hit"):
		sfx.play_hit()
	_camera_shake(6.0, 0.15)
	if health <= 0:
		_die()
	else:
		# A hit interrupts the aim and staggers the archer.
		_set_state(State.STAGGER, 0.5 if heavy else 0.25)

func _die() -> void:
	_set_state(State.DEFEATED, 0.0)
	# Clear any hit flash: the DEFEATED branch returns before the
	# flash timer runs, so a leftover 1.8 modulate would stick on
	# the corpse forever (same fix as the flyer's _die).
	visual.modulate = Color(1, 1, 1, 1)
	visual.visible = true
	visual.texture = DEAD_TEX
	visual.position = Vector2(0, -12)
	_update_collision()
	hp_label.text = "Defeated!"
	_grant_kill_gold()

func _grant_kill_gold() -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if player != null and player.has_method("add_gold"):
		player.add_gold(1)
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst"):
		fx.burst(global_position + Vector2(0, -24), Color(1.0, 0.85, 0.3, 1), 10, 180.0)

func reset_to_spawn() -> void:
	# Called by the player on checkpoint respawn: a killed archer
	# comes back at its post, alive and at full health.
	_respawn()

func _respawn() -> void:
	health = max_health
	global_position = _spawn_position
	velocity = Vector2.ZERO
	_dodge_passable = false
	_corpse_settled = false
	_set_state(State.IDLE, 0.0)
	_update_collision()
	_update_hp_label()

func _update_animation() -> void:
	visual.position = Vector2(0, -24)
	if state == State.DEFEATED:
		visual.texture = DEAD_TEX
		visual.position = Vector2(0, -12)
	elif state == State.AIM:
		visual.texture = AIM_TEX
	elif _flash_timer > 0.0:
		visual.texture = HURT_TEX
	elif state == State.STAGGER or state == State.STUNNED:
		visual.texture = HURT_TEX
	else:
		visual.texture = IDLE_TEX

func _update_hp_label() -> void:
	hp_label.text = "HP: %d" % health
