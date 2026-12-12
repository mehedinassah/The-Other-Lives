extends CharacterBody2D
class_name Hexer

# Hexer - ranged caster (Phase 3, Publishable Feel).
# A hooded figure in magenta-violet with a tall pointed hat, holding a
# staff topped with a glowing hex orb. It does not come to the player:
# it stands its ground and throws slow hex orbs from a distance, so the
# player has to close in - unlike the archer, whose arrows are fast and
# ballistic, the hex orb is slow (220 px/s), straight, and heavily
# telegraphed, so it is dodged by moving, not by outrunning it.
#
# Behaviour (same state vocabulary as the Archer):
#   IDLE    - slow shuffle along its ledge (25 px/s), waiting.
#   CAST    - 0.8s telegraph: staff raised, orb charging big overhead,
#             magenta glow. Cancelled if the player leaves range or
#             breaks line of sight.
#   RECOVER - 1.2s pause after loosing an orb, then casts again.
#   RETREAT - the player closed in (within 90px, same height): shuffle
#             away along the ledge (clamped to ledge_left/right),
#             never melee.
#   STAGGER - hit reaction. STUNNED - parried (double damage).
#   DEFEATED- dead; stays dead until the player respawns (reset_to_spawn).
#
# The orb is fired at the player's position AT CAST TIME: a fixed
# straight trajectory, no homing - moving away after the cast makes it
# miss (same rule as the archer's arrow fix, 2026-12-09).
#
# HP 3. The cast brings the orb low enough to punish only by closing
# in; the hexer itself never leaves its ledge.

@export var max_health: int = 3
@export var respawn_time: float = 2.0
@export var detect_range: float = 340.0
@export var cast_time: float = 0.8
@export var fire_cooldown: float = 1.2
@export var shuffle_speed: float = 25.0
@export var retreat_speed: float = 60.0
@export var retreat_range: float = 90.0
@export var orb_speed: float = 220.0
@export var orb_gravity: float = 150.0
@export var orb_range: float = 600.0
# Ledge the hexer shuffles/retreats along. 0 / 0 means "derive from
# the spawn position +-110" - set these explicitly in a level when the
# ledge is wider or narrower than that.
@export var ledge_left: float = 0.0
@export var ledge_right: float = 0.0

enum State { IDLE, CAST, RECOVER, RETREAT, STAGGER, STUNNED, DEFEATED }

const HEX_ORB_SCENE: PackedScene = preload("res://scenes/enemies/hex_orb.tscn")
const IDLE_TEX: Texture2D = preload("res://assets/sprites/enemies/hexer.png")
const WALK_A_TEX: Texture2D = preload("res://assets/sprites/enemies/hexer_walk_a.png")
const WALK_B_TEX: Texture2D = preload("res://assets/sprites/enemies/hexer_walk_b.png")
const WINDUP_TEX: Texture2D = preload("res://assets/sprites/enemies/hexer_windup.png")
const STRIKE_TEX: Texture2D = preload("res://assets/sprites/enemies/hexer_strike.png")
const HURT_TEX: Texture2D = preload("res://assets/sprites/enemies/hexer_hurt.png")
const DEAD_TEX: Texture2D = preload("res://assets/sprites/enemies/hexer_dead.png")

var health: int = 3
var state: int = State.IDLE
var _state_timer: float = 0.0
var _respawn_timer: float = 0.0
var _spawn_position: Vector2 = Vector2.ZERO
var _flash_timer: float = 0.0
var _player: Node2D = null
var _dodge_passable: bool = false
var _corpse_settled: bool = false
var _floor_body: Node2D = null
var _shuffle_direction: float = 1.0
var _anim_timer: float = 0.0
var _walk_frame: bool = false

@onready var visual: Sprite2D = $Visual
@onready var hp_label: Label = $HpLabel
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _fx() -> Node:
	return get_tree().get_first_node_in_group("impact_fx")

func _sfx() -> Node:
	return get_tree().get_first_node_in_group("sfx")

func _camera_shake(strength: float, duration: float) -> void:
	var camera: Node = get_tree().get_first_node_in_group("camera")
	if camera != null and camera.has_method("shake"):
		camera.shake(strength, duration)

func stun(duration: float) -> void:
	# Called by a successful player parry.
	if state == State.DEFEATED:
		return
	visual.modulate = Color(1, 1, 0.6, 1)
	_set_state(State.STUNNED, duration)

func set_dodge_passable(passable: bool) -> void:
	_dodge_passable = passable
	_update_collision()

func _update_collision() -> void:
	collision_shape.set_deferred("disabled", _dodge_passable)

func _ready() -> void:
	add_to_group("enemy")
	health = max_health
	_spawn_position = global_position
	if ledge_left == 0.0 and ledge_right == 0.0:
		ledge_left = _spawn_position.x - 110.0
		ledge_right = _spawn_position.x + 110.0
	_set_state(State.IDLE, 0.0)
	_update_hp_label()

func _set_state(new_state: int, duration: float) -> void:
	state = new_state
	_state_timer = duration
	if new_state != State.CAST and _flash_timer <= 0.0:
		visual.modulate = Color(1, 1, 1, 1)

func _physics_process(delta: float) -> void:
	if global_position.y > 900.0 and state != State.DEFEATED:
		_respawn()
		return
	if state == State.DEFEATED:
		if _corpse_settled:
			return
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		if not is_on_floor():
			velocity.y += get_gravity().y * delta
		elif absf(velocity.x) < 5.0:
			velocity = Vector2.ZERO
			collision_shape.set_deferred("disabled", true)
			_corpse_settled = true
			return
		else:
			velocity.y = 0.0
		move_and_slide()
		return
	if not is_on_floor():
		velocity.y += get_gravity().y * delta
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0 and state != State.CAST:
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
			# Slow shuffle along the ledge.
			if global_position.x <= ledge_left:
				_shuffle_direction = 1.0
			elif global_position.x >= ledge_right:
				_shuffle_direction = -1.0
			velocity.x = _shuffle_direction * shuffle_speed
			visual.scale.x = _shuffle_direction
			if _player_on_ledge_close(distance, vertical):
				_set_state(State.RETREAT, 0.0)
			elif _player_in_range(distance, vertical) and _has_line_of_sight():
				_set_state(State.CAST, cast_time)
		State.CAST:
			# Telegraph: staff raised, orb charging, magenta glow.
			velocity.x = 0.0
			if _player != null:
				visual.scale.x = 1.0 if to_player > 0.0 else -1.0
			visual.modulate = Color(1.4, 0.8, 1.8, 1)
			if _player_on_ledge_close(distance, vertical):
				_set_state(State.RETREAT, 0.0)
			elif not _player_in_range(distance, vertical) or not _has_line_of_sight():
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
			# Shuffle away from the player along the ledge. Never melee.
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

	_update_animation(delta)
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
	# hexer off its post (it has nowhere to go on the floor).
	global_position.x = clampf(global_position.x, ledge_left, ledge_right)
	_update_floor_body()

func _player_in_range(distance: float, vertical: float) -> bool:
	return _player != null and distance < detect_range and vertical < 260.0

func _player_on_ledge_close(distance: float, vertical: float) -> bool:
	# Same height as the hexer and near: the player closed in.
	return _player != null and vertical < 48.0 and distance < retreat_range

func _has_line_of_sight() -> bool:
	# Ray from the staff tip to the player's chest. The ledge the
	# hexer stands on is excluded (the ray to a player below would
	# always cross it); anything else in the way blocks the cast.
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

func _fire() -> void:
	if _player == null:
		_set_state(State.IDLE, 0.0)
		return
	# Fixed trajectory at cast time: the orb flies at the player's
	# position NOW, with no homing - moving away after the cast
	# makes it miss.
	var start: Vector2 = global_position + Vector2(20.0 * visual.scale.x, -32.0)
	var target: Vector2 = _player.global_position + Vector2(0, -24.0)
	var to_target: Vector2 = target - start
	var distance: float = to_target.length()
	if distance < 1.0:
		_set_state(State.RECOVER, fire_cooldown)
		return
	var direction: Vector2 = to_target / distance
	var orb: Area2D = HEX_ORB_SCENE.instantiate()
	get_parent().add_child(orb)
	orb.global_position = start
	orb.velocity = direction * orb_speed
	orb.damage = 1
	orb.gravity_strength = orb_gravity
	orb.range = orb_range
	orb.ignore_body = _floor_body
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_bow_twang"):
		sfx.play_bow_twang()
	_set_state(State.RECOVER, fire_cooldown)

func take_damage(amount: int, from_direction: float, heavy: bool = false, launch: bool = false) -> void:
	if state == State.DEFEATED:
		return
	if state == State.STUNNED:
		amount *= 2
	health -= amount
	_update_hp_label()
	visual.modulate = Color(1.8, 1.8, 1.8, 1)
	_flash_timer = 0.12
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
		_set_state(State.STAGGER, 0.5 if heavy else 0.25)

func _die() -> void:
	_set_state(State.DEFEATED, 0.0)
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

func _update_animation(delta: float) -> void:
	visual.position = Vector2(0, -24)
	if state == State.DEFEATED:
		visual.texture = DEAD_TEX
		visual.position = Vector2(0, -12)
	elif state == State.CAST:
		visual.texture = WINDUP_TEX
	elif state == State.RECOVER:
		visual.texture = STRIKE_TEX
	elif _flash_timer > 0.0:
		visual.texture = HURT_TEX
	elif state == State.STAGGER or state == State.STUNNED:
		visual.texture = HURT_TEX
	elif is_on_floor() and absf(velocity.x) > 10.0:
		_anim_timer -= delta
		if _anim_timer <= 0.0:
			_anim_timer = 0.14
			_walk_frame = not _walk_frame
			visual.texture = WALK_A_TEX if _walk_frame else WALK_B_TEX
	else:
		visual.texture = IDLE_TEX
		_anim_timer = 0.0

func _update_hp_label() -> void:
	hp_label.text = "HP: %d" % health
