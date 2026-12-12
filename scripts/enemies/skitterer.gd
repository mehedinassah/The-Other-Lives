extends CharacterBody2D
class_name Skitterer

# Skitterling - small, fast skittering creature (Phase 3, Publishable
# Feel). A low, wide amber beetle, ~20px tall, built for tight
# corridors. It is the fastest ordinary enemy and the frailest (HP 2),
# and it never fights fair: it darts in bursts, bites, and darts away.
#
# Behaviour (same state vocabulary as Enemy):
#   IDLE    - erratic skitter: picks a random direction every 0.3-0.8s,
#             150 px/s, with random little hops. It never walks in a
#             straight line for long - that is the read.
#   DETECT  - 0.25s notice, then assess.
#   APPROACH- burst-darts: 0.35s dart toward the player at 280 px/s,
#             then a 0.3s pause, then another dart. Random hops mid-dart.
#   OBSERVE - brief 0.2s pause in bite range.
#   PREPARE - 0.25s rear-up telegraph (mandibles open).
#   ATTACK  - lunge-bite: 0.18s lunge at 320 px/s, bite area active,
#             damage 1, range 40.
#   RETREAT - dart AWAY from the player for 0.5s at 240 px/s, then
#             re-approach. The loop is dart in -> bite -> dart out.
#   STAGGER - hit reaction. STUNNED - parried (double damage).
#   DEFEATED- dead; stays dead until the player respawns (reset_to_spawn).
#
# HP 2. One sword hit staggers it; a heavy hit kills it outright.
# Its bite only reaches a grounded player on the same level (same
# 60px + grounded gate as the other melee types), so jumping over it
# as it lunges is a real counter.

@export var max_health: int = 2
@export var respawn_time: float = 2.0
@export var patrol_speed: float = 150.0
@export var dart_speed: float = 280.0
@export var dart_time: float = 0.35
@export var dart_pause: float = 0.3
@export var lunge_speed: float = 320.0
@export var retreat_speed: float = 240.0
@export var retreat_time: float = 0.5
@export var detect_range: float = 280.0
@export var bite_range: float = 45.0
@export var patrol_left: float = 650.0
@export var patrol_right: float = 1150.0

enum State { IDLE, DETECT, APPROACH, OBSERVE, PREPARE, ATTACK, RETREAT, STAGGER, STUNNED, DEFEATED }

const IDLE_TEX: Texture2D = preload("res://assets/sprites/enemies/skitterer.png")
const WALK_A_TEX: Texture2D = preload("res://assets/sprites/enemies/skitterer_walk_a.png")
const WALK_B_TEX: Texture2D = preload("res://assets/sprites/enemies/skitterer_walk_b.png")
const WINDUP_TEX: Texture2D = preload("res://assets/sprites/enemies/skitterer_windup.png")
const STRIKE_TEX: Texture2D = preload("res://assets/sprites/enemies/skitterer_strike.png")
const HURT_TEX: Texture2D = preload("res://assets/sprites/enemies/skitterer_hurt.png")
const DEAD_TEX: Texture2D = preload("res://assets/sprites/enemies/skitterer_dead.png")

var health: int = 2
var state: int = State.IDLE
var _state_timer: float = 0.0
var _respawn_timer: float = 0.0
var _spawn_position: Vector2 = Vector2.ZERO
var _flash_timer: float = 0.0
var _hit_bodies: Array = []
var _player: Node2D = null
var _dodge_passable: bool = false
var _corpse_settled: bool = false
var _skitter_direction: float = -1.0
var _skitter_timer: float = 0.0
var _dart_phase: bool = false
var _anim_timer: float = 0.0
var _walk_frame: bool = false

@onready var visual: Sprite2D = $Visual
@onready var hp_label: Label = $HpLabel
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var attack_area: Area2D = $AttackArea
@onready var attack_visual: Sprite2D = $AttackArea/AttackVisual

func is_striking() -> bool:
	return attack_area.monitoring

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
	attack_area.monitoring = false
	attack_visual.visible = false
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
	attack_area.monitoring = false
	attack_visual.visible = false
	attack_area.body_entered.connect(_on_attack_body_entered)
	_skitter_timer = randf_range(0.3, 0.8)
	_set_state(State.IDLE, 0.0)
	_update_hp_label()

func _set_state(new_state: int, duration: float) -> void:
	state = new_state
	_state_timer = duration
	if new_state != State.ATTACK and new_state != State.PREPARE:
		attack_area.monitoring = false
		attack_visual.visible = false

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
		if _flash_timer <= 0.0 and state != State.PREPARE:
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
			# Erratic skitter: random direction every 0.3-0.8s, with
			# random little hops. Turn at the patrol bounds.
			_skitter_timer -= delta
			if _skitter_timer <= 0.0:
				_skitter_timer = randf_range(0.3, 0.8)
				_skitter_direction = 1.0 if randf() < 0.5 else -1.0
				if is_on_floor() and randf() < 0.25:
					velocity.y = -180.0
			if global_position.x <= patrol_left:
				_skitter_direction = 1.0
			elif global_position.x >= patrol_right:
				_skitter_direction = -1.0
			velocity.x = _skitter_direction * patrol_speed
			visual.scale.x = _skitter_direction
			if distance < detect_range and vertical < 120.0:
				_set_state(State.DETECT, 0.25)
				velocity.x = 0.0
		State.DETECT:
			velocity.x = 0.0
			if _player != null:
				visual.scale.x = 1.0 if to_player > 0.0 else -1.0
			if _state_timer <= 0.0:
				_set_state(State.APPROACH, 0.0)
				_dart_phase = true
				_state_timer = dart_time
		State.APPROACH:
			# Burst-darts: dart toward the player, pause, dart again.
			if distance <= bite_range or vertical > 120.0:
				velocity.x = 0.0
				_set_state(State.OBSERVE, 0.2)
			elif _dart_phase:
				var direction: float = 1.0 if to_player > 0.0 else -1.0
				velocity.x = direction * dart_speed
				visual.scale.x = direction
				if is_on_floor() and randf() < 0.02:
					velocity.y = -150.0
				if _state_timer <= 0.0:
					_dart_phase = false
					_state_timer = dart_pause
			else:
				velocity.x = 0.0
				if _state_timer <= 0.0:
					_dart_phase = true
					_state_timer = dart_time
		State.OBSERVE:
			velocity.x = 0.0
			if _player != null:
				visual.scale.x = 1.0 if to_player > 0.0 else -1.0
			if _state_timer <= 0.0:
				if distance <= bite_range + 10.0 and vertical < 60.0 and _player_is_grounded():
					_set_state(State.PREPARE, 0.25)
				else:
					_set_state(State.APPROACH, 0.0)
					_dart_phase = true
					_state_timer = dart_time
		State.PREPARE:
			velocity.x = 0.0
			if _player != null:
				visual.scale.x = 1.0 if to_player > 0.0 else -1.0
			visual.modulate = Color(1, 0.7, 0.3, 1)
			if _state_timer <= 0.0:
				_start_bite()
		State.ATTACK:
			# Lunge forward; the bite area is active.
			if _player != null:
				var direction: float = 1.0 if to_player > 0.0 else -1.0
				velocity.x = direction * lunge_speed
			if _state_timer <= 0.0:
				_end_bite()
		State.RETREAT:
			# Dart away from the player, then come back in.
			if _player != null:
				var direction: float = -1.0 if to_player > 0.0 else 1.0
				velocity.x = direction * retreat_speed
				visual.scale.x = -direction
			if _state_timer <= 0.0:
				_set_state(State.APPROACH, 0.0)
				_dart_phase = true
				_state_timer = dart_time
		State.STAGGER:
			velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
			if _state_timer <= 0.0:
				_set_state(State.APPROACH, 0.0)
				_dart_phase = true
				_state_timer = dart_time
		State.STUNNED:
			velocity.x = 0.0
			visual.modulate = Color(1, 1, 0.6, 1)
			if _state_timer <= 0.0:
				visual.modulate = Color(1, 1, 1, 1)
				_set_state(State.OBSERVE, 0.4)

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

func _player_is_grounded() -> bool:
	if _player == null:
		return false
	if _player.has_method("is_on_floor"):
		return _player.is_on_floor()
	return true

func _start_bite() -> void:
	_hit_bodies.clear()
	var direction: float = 1.0
	if _player != null:
		direction = 1.0 if _player.global_position.x > global_position.x else -1.0
	attack_area.position = Vector2(20.0 * direction, -10.0)
	attack_visual.scale.x = direction
	attack_area.monitoring = true
	attack_visual.visible = true
	visual.modulate = Color(1, 0.5, 0.2, 1)
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_swing"):
		sfx.play_swing()
	_set_state(State.ATTACK, 0.18)

func _end_bite() -> void:
	attack_area.monitoring = false
	attack_visual.visible = false
	visual.modulate = Color(1, 1, 1, 1)
	_set_state(State.RETREAT, retreat_time)

func _on_attack_body_entered(body: Node2D) -> void:
	if body in _hit_bodies:
		return
	if not body.has_method("take_damage"):
		return
	_hit_bodies.append(body)
	var direction: float = 1.0 if body.global_position.x > global_position.x else -1.0
	var fx: Node = _fx()
	var sfx: Node = _sfx()
	if body.get("is_blocking") == true:
		if fx != null and fx.has_method("burst") and fx.has_method("hit_stop"):
			fx.burst(body.global_position + Vector2(0, -24), Color(0.5, 0.8, 1, 1), 8, 150.0)
			fx.hit_stop(0.05)
		if sfx != null and sfx.has_method("play_block"):
			sfx.play_block()
	else:
		if fx != null and fx.has_method("burst") and fx.has_method("hit_stop"):
			fx.burst(body.global_position + Vector2(0, -24), Color(1, 0.3, 0.3, 1), 10, 180.0)
			fx.hit_stop(0.08)
		if sfx != null and sfx.has_method("play_hit"):
			sfx.play_hit()
		_camera_shake(6.0, 0.2)
	body.take_damage(1, direction)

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
			fx.burst(global_position + Vector2(0, -10), Color(1, 0.85, 0.2, 1), 16, 260.0)
			fx.hit_stop(0.2)
		else:
			fx.burst(global_position + Vector2(0, -10), Color(1, 1, 1, 1), 10, 180.0)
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
	visual.position = Vector2(0, -5)
	_update_collision()
	hp_label.text = "Defeated!"
	_grant_kill_gold()

func _grant_kill_gold() -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if player != null and player.has_method("add_gold"):
		player.add_gold(1)
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst"):
		fx.burst(global_position + Vector2(0, -10), Color(1.0, 0.85, 0.3, 1), 10, 180.0)

func reset_to_spawn() -> void:
	_respawn()

func _respawn() -> void:
	health = max_health
	global_position = _spawn_position
	velocity = Vector2.ZERO
	_skitter_direction = -1.0
	_skitter_timer = randf_range(0.3, 0.8)
	attack_area.monitoring = false
	attack_visual.visible = false
	visual.visible = true
	visual.texture = IDLE_TEX
	visual.position = Vector2(0, -10)
	visual.modulate = Color(1, 1, 1, 1)
	_dodge_passable = false
	_corpse_settled = false
	_set_state(State.IDLE, 0.0)
	_update_collision()
	_update_hp_label()

func _update_animation(delta: float) -> void:
	visual.position = Vector2(0, -10)
	if state == State.DEFEATED:
		visual.texture = DEAD_TEX
		visual.position = Vector2(0, -5)
		return
	if _flash_timer > 0.0 and state != State.PREPARE:
		visual.texture = HURT_TEX
	elif state == State.PREPARE:
		visual.texture = WINDUP_TEX
	elif state == State.ATTACK:
		visual.texture = STRIKE_TEX
	elif state == State.STUNNED:
		visual.texture = HURT_TEX
	elif is_on_floor() and absf(velocity.x) > 10.0:
		_anim_timer -= delta
		if _anim_timer <= 0.0:
			_anim_timer = 0.08
			_walk_frame = not _walk_frame
			visual.texture = WALK_A_TEX if _walk_frame else WALK_B_TEX
	else:
		visual.texture = IDLE_TEX
		_anim_timer = 0.0

func _update_hp_label() -> void:
	hp_label.text = "HP: %d" % health
