extends CharacterBody2D
class_name Lashwraith

# Lashwraith - long-reach whip enemy (Phase 3, Publishable Feel).
# A tall, thin figure in dark violet with a crimson-trimmed wide-brim
# hat, dragging a braided whip. It fights at a distance the swordsman
# cannot: its lash reaches 170px, so the player must close in, jump
# over it, or parry it - standing still and trading blows does not work.
#
# Behaviour (same state vocabulary as Enemy):
#   IDLE    - slow patrol between patrol_left/right.
#   DETECT  - 0.3s notice, then assess.
#   APPROACH- walk to lash range (170px), stop, do not run into the player.
#   OBSERVE - hesitate and assess. THIS is where it punishes stillness:
#             if the player has not moved for 0.6s while in lash range,
#             the next windup is fast (0.35s instead of 0.65s) - the
#             lash comes before a standing player can react to it.
#   PREPARE - windup: whip raised overhead, crimson glow. 0.65s normally,
#             0.35s against a standing-still player.
#   ATTACK  - the lash: a 170px arc in front, damage 1. A blocked lash
#             leaves it STUNNED afterwards (parryable, like the
#             swordsman's overhead).
#   RECOVER - 1.0s after the lash.
#   STAGGER - hit reaction. STUNNED - parried (double damage).
#   DEFEATED- dead; stays dead until the player respawns (reset_to_spawn).
#
# HP 4. The lash never reaches a jumping player (same 80px + grounded
# gate as the swordsman), so jumping over the whip is a real counter.

@export var max_health: int = 4
@export var respawn_time: float = 2.0
@export var patrol_speed: float = 40.0
@export var chase_speed: float = 100.0
@export var detect_range: float = 300.0
@export var lash_range: float = 170.0
@export var patrol_left: float = 650.0
@export var patrol_right: float = 1150.0
@export var windup_time: float = 0.65
@export var fast_windup_time: float = 0.35
@export var still_time_needed: float = 0.6
@export var strike_time: float = 0.2
@export var recovery_time: float = 1.0

enum State { IDLE, DETECT, APPROACH, OBSERVE, PREPARE, ATTACK, RECOVER, STAGGER, STUNNED, DEFEATED }

const IDLE_TEX: Texture2D = preload("res://assets/sprites/enemies/lashwraith.png")
const WALK_A_TEX: Texture2D = preload("res://assets/sprites/enemies/lashwraith_walk_a.png")
const WALK_B_TEX: Texture2D = preload("res://assets/sprites/enemies/lashwraith_walk_b.png")
const WINDUP_TEX: Texture2D = preload("res://assets/sprites/enemies/lashwraith_windup.png")
const STRIKE_TEX: Texture2D = preload("res://assets/sprites/enemies/lashwraith_strike.png")
const HURT_TEX: Texture2D = preload("res://assets/sprites/enemies/lashwraith_hurt.png")
const DEAD_TEX: Texture2D = preload("res://assets/sprites/enemies/lashwraith_dead.png")

var health: int = 4
var state: int = State.IDLE
var _state_timer: float = 0.0
var _respawn_timer: float = 0.0
var _spawn_position: Vector2 = Vector2.ZERO
var _flash_timer: float = 0.0
var _hit_bodies: Array = []
var _player: Node2D = null
var _dodge_passable: bool = false
var _corpse_settled: bool = false
var _patrol_direction: float = -1.0
var _anim_timer: float = 0.0
var _walk_frame: bool = false
var _stun_after_strike: bool = false
var _player_still_time: float = 0.0
var _last_player_x: float = 0.0
var _fast_lash: bool = false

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
		# Stillness tracking: the player counts as "standing still"
		# when they have not moved horizontally since last frame.
		if absf(_player.global_position.x - _last_player_x) < 0.5:
			_player_still_time += delta
		else:
			_player_still_time = 0.0
		_last_player_x = _player.global_position.x

	match state:
		State.IDLE:
			if global_position.x <= patrol_left:
				_patrol_direction = 1.0
			elif global_position.x >= patrol_right:
				_patrol_direction = -1.0
			velocity.x = _patrol_direction * patrol_speed
			visual.scale.x = _patrol_direction
			if distance < detect_range and vertical < 120.0:
				_set_state(State.DETECT, 0.3)
				velocity.x = 0.0
		State.DETECT:
			velocity.x = 0.0
			if _player != null:
				visual.scale.x = 1.0 if to_player > 0.0 else -1.0
			if _state_timer <= 0.0:
				_set_state(State.OBSERVE, 0.4)
		State.APPROACH:
			if distance <= lash_range or vertical > 120.0:
				velocity.x = 0.0
				_set_state(State.OBSERVE, 0.35)
			else:
				var direction: float = 1.0 if to_player > 0.0 else -1.0
				velocity.x = direction * chase_speed
				visual.scale.x = direction
		State.OBSERVE:
			velocity.x = 0.0
			if _player != null:
				visual.scale.x = 1.0 if to_player > 0.0 else -1.0
			if _state_timer <= 0.0:
				_decide_next(distance, vertical)
		State.PREPARE:
			velocity.x = 0.0
			if _player != null:
				visual.scale.x = 1.0 if to_player > 0.0 else -1.0
			visual.modulate = Color(1, 0.4, 0.4, 1)
			if _state_timer <= 0.0:
				_start_strike()
		State.ATTACK:
			velocity.x = 0.0
			if _state_timer <= 0.0:
				_end_strike()
		State.RECOVER:
			velocity.x = 0.0
			if _state_timer <= 0.0:
				_set_state(State.OBSERVE, 0.3)
		State.STAGGER:
			velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
			if _state_timer <= 0.0:
				if health <= 1:
					_set_state(State.APPROACH, 0.0)
				else:
					_set_state(State.OBSERVE, 0.25)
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

func _decide_next(distance: float, vertical: float) -> void:
	if _player == null:
		_set_state(State.IDLE, 0.0)
		return
	if distance > lash_range + 15.0:
		_set_state(State.APPROACH, 0.0)
		return
	# In range: only lash at a grounded player on the same level -
	# a jumping player sails over the whip (same gate as the
	# swordsman). A player who has stood still in range gets the
	# fast lash: the windup is nearly halved.
	if vertical > 80.0 or not _player_is_grounded():
		_set_state(State.APPROACH, 0.0)
		return
	_fast_lash = _player_still_time >= still_time_needed
	_set_state(State.PREPARE, fast_windup_time if _fast_lash else windup_time)

func _start_strike() -> void:
	_hit_bodies.clear()
	_stun_after_strike = false
	var direction: float = 1.0
	if _player != null:
		direction = 1.0 if _player.global_position.x > global_position.x else -1.0
	# The lash arc spans 0-170px in front of the wraith: the
	# AttackArea shape (170x20) is centred at (85, -24), so it covers
	# exactly that arc. The lash streak visual is the same size.
	attack_area.position = Vector2(85.0 * direction, -24.0)
	attack_visual.scale.x = direction
	attack_area.monitoring = true
	attack_visual.visible = true
	visual.modulate = Color(1, 0.3, 0.3, 1)
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_swing"):
		sfx.play_swing()
	_set_state(State.ATTACK, strike_time)

func _end_strike() -> void:
	attack_area.monitoring = false
	attack_visual.visible = false
	visual.modulate = Color(1, 1, 1, 1)
	if _stun_after_strike:
		_stun_after_strike = false
		_set_state(State.STUNNED, 1.2)
	else:
		_set_state(State.RECOVER, recovery_time)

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
	# A blocked lash leaves the wraith stunned afterwards - the whip
	# is parryable, like the swordsman's overhead.
	if body.get("is_blocking") == true:
		_stun_after_strike = true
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
	_patrol_direction = -1.0
	attack_area.monitoring = false
	attack_visual.visible = false
	visual.visible = true
	visual.texture = IDLE_TEX
	visual.position = Vector2(0, -24)
	visual.modulate = Color(1, 1, 1, 1)
	_dodge_passable = false
	_corpse_settled = false
	_player_still_time = 0.0
	_fast_lash = false
	_set_state(State.IDLE, 0.0)
	_update_collision()
	_update_hp_label()

func _update_animation(delta: float) -> void:
	visual.position = Vector2(0, -24)
	if state == State.DEFEATED:
		visual.texture = DEAD_TEX
		visual.position = Vector2(0, -12)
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
			_anim_timer = 0.14
			_walk_frame = not _walk_frame
			visual.texture = WALK_A_TEX if _walk_frame else WALK_B_TEX
	else:
		visual.texture = IDLE_TEX
		_anim_timer = 0.0

func _update_hp_label() -> void:
	hp_label.text = "HP: %d" % health
