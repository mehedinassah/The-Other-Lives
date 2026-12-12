extends CharacterBody2D
class_name Enemy

# Stage 2 (Master Prompt) - Basic Swordsman combat AI.
# State machine: IDLE, DETECT, APPROACH, OBSERVE, PREPARE, ATTACK,
# RECOVER, GUARD, RETREAT, STAGGER, STUNNED, DEFEATED.
# He stops at sword range, hesitates, picks an attack, and recovers -
# he does not run straight into the player or swing non-stop.
#
# Three attacks (config below, easy to tune):
#   0 SLASH    - quick horizontal, damage 1, range 90,  recovery 0.7
#   1 OVERHEAD - slow, telegraphed, damage 2, range 100, recovery 1.2
#                If you block it, he is STUNNED for 1.2s afterwards.
#   2 THRUST   - lunge forward, damage 1, range 130, recovery 0.9
#                Jump over it or dodge through it.
#
# Sprite is the swordsman placeholder (assets/make_swordsman_sprites.py).
# Proper hand-drawn swordsman art can replace it later.

@export var max_health: int = 4
@export var respawn_time: float = 2.0
@export var patrol_speed: float = 45.0
@export var chase_speed: float = 110.0
@export var detect_range: float = 300.0
@export var sword_range: float = 60.0
@export var patrol_left: float = 650.0
@export var patrol_right: float = 1150.0

# Variant tuning (Stage: swordsman variants). Defaults reproduce the basic
# swordsman exactly; a variant instance only changes these exports.
#   guard_chance - DORMANT since the 2026-12-08 gameplay fix: it used
#     to be "how often he guards instead of attacking when the player
#     is swinging", but that made the enemy crouch into GUARD whenever
#     the protagonist swung. The guard trigger was removed; the export
#     is kept so the variant .tscn files still load, and so the guard
#     mechanic can be re-wired by a design decision later.
#   thrust_chance - how often he thrusts instead of approaching when the
#     player is just out of sword range but within 140px (base 0.5).
#   attack_*_weight - in-range attack mix. Base: slash 0.65 / overhead
#     0.35 / thrust 0.0 (he never thrusts in range).
#   windup_multiplier - scales every attack windup (base 1.0).
#   overhead_windup_multiplier - extra scale on the overhead windup only
#     (base 1.0; the Shieldbearer telegraphs his overhead longer).
@export var guard_chance: float = 0.5
@export var thrust_chance: float = 0.5
@export var attack_slash_weight: float = 0.65
@export var attack_overhead_weight: float = 0.35
@export var attack_thrust_weight: float = 0.0
@export var windup_multiplier: float = 1.0
@export var overhead_windup_multiplier: float = 1.0
# Base tint of the sprite; white = the plain swordsman. Variants tint
# their sprite so the player can tell them apart at a glance. The state
# machine resets modulate to this tint (never to plain white).
@export var visual_tint: Color = Color(1, 1, 1, 1)
# Which 7-frame sprite set this enemy draws from ("swordsman",
# "shieldbearer", "duelist" or "shambler"). The variant .tscn files set
# this; the default is the plain swordsman. Unknown values fall back
# to swordsman.
@export var sprite_prefix: String = "swordsman"

enum State { IDLE, DETECT, APPROACH, OBSERVE, PREPARE, ATTACK, RECOVER, GUARD, RETREAT, STAGGER, STUNNED, DEFEATED }
enum AttackKind { SLASH, OVERHEAD, THRUST }

# name, windup, strike, damage, range, recovery, lunge_speed, reach, area_y
# area_y -44 is head height: crouching ducks under it. Overhead is -24:
# it comes down low, so crouching does NOT evade it - block or dodge instead.
const ATTACKS: Array = [
	{"name": "slash", "windup": 0.4, "strike": 0.15, "damage": 1, "range": 90.0, "recovery": 0.7, "lunge": 0.0, "reach": 36.0, "area_y": -44.0},
	{"name": "overhead", "windup": 0.7, "strike": 0.2, "damage": 2, "range": 100.0, "recovery": 1.2, "lunge": 0.0, "reach": 36.0, "area_y": -24.0},
	{"name": "thrust", "windup": 0.45, "strike": 0.18, "damage": 1, "range": 130.0, "recovery": 0.9, "lunge": 220.0, "reach": 42.0, "area_y": -44.0},
]

# Base swordsman set. Vars (not consts) so _ready() can swap in a
# variant set selected by sprite_prefix.
var IDLE_TEX: Texture2D = preload("res://assets/sprites/swordsman.png")
var WALK_A_TEX: Texture2D = preload("res://assets/sprites/swordsman_walk_a.png")
var WALK_B_TEX: Texture2D = preload("res://assets/sprites/swordsman_walk_b.png")
var WINDUP_TEX: Texture2D = preload("res://assets/sprites/swordsman_windup.png")
var STRIKE_TEX: Texture2D = preload("res://assets/sprites/swordsman_strike.png")
var HURT_TEX: Texture2D = preload("res://assets/sprites/swordsman_hurt.png")
var DEAD_TEX: Texture2D = preload("res://assets/sprites/swordsman_dead.png")
# Variant sets: Shieldbearer (tower shield, greathelm) and Duelist
# (rapier, crimson cloak). Same 7 poses, same sizes as the swordsman.
const SHIELD_IDLE_TEX: Texture2D = preload("res://assets/sprites/shieldbearer.png")
const SHIELD_WALK_A_TEX: Texture2D = preload("res://assets/sprites/shieldbearer_walk_a.png")
const SHIELD_WALK_B_TEX: Texture2D = preload("res://assets/sprites/shieldbearer_walk_b.png")
const SHIELD_WINDUP_TEX: Texture2D = preload("res://assets/sprites/shieldbearer_windup.png")
const SHIELD_STRIKE_TEX: Texture2D = preload("res://assets/sprites/shieldbearer_strike.png")
const SHIELD_HURT_TEX: Texture2D = preload("res://assets/sprites/shieldbearer_hurt.png")
const SHIELD_DEAD_TEX: Texture2D = preload("res://assets/sprites/shieldbearer_dead.png")
const DUEL_IDLE_TEX: Texture2D = preload("res://assets/sprites/duelist.png")
const DUEL_WALK_A_TEX: Texture2D = preload("res://assets/sprites/duelist_walk_a.png")
const DUEL_WALK_B_TEX: Texture2D = preload("res://assets/sprites/duelist_walk_b.png")
const DUEL_WINDUP_TEX: Texture2D = preload("res://assets/sprites/duelist_windup.png")
const DUEL_STRIKE_TEX: Texture2D = preload("res://assets/sprites/duelist_strike.png")
const DUEL_HURT_TEX: Texture2D = preload("res://assets/sprites/duelist_hurt.png")
const DUEL_DEAD_TEX: Texture2D = preload("res://assets/sprites/duelist_dead.png")
const SHAM_IDLE_TEX: Texture2D = preload("res://assets/sprites/enemies/shambler.png")
const SHAM_WALK_A_TEX: Texture2D = preload("res://assets/sprites/enemies/shambler_walk_a.png")
const SHAM_WALK_B_TEX: Texture2D = preload("res://assets/sprites/enemies/shambler_walk_b.png")
const SHAM_WINDUP_TEX: Texture2D = preload("res://assets/sprites/enemies/shambler_windup.png")
const SHAM_STRIKE_TEX: Texture2D = preload("res://assets/sprites/enemies/shambler_strike.png")
const SHAM_HURT_TEX: Texture2D = preload("res://assets/sprites/enemies/shambler_hurt.png")
const SHAM_DEAD_TEX: Texture2D = preload("res://assets/sprites/enemies/shambler_dead.png")

var health: int = 3
var state: int = State.IDLE
var _state_timer: float = 0.0
var _attack_kind: int = AttackKind.SLASH
var _attack_data: Dictionary = ATTACKS[0]
var _stun_after_strike: bool = false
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

@onready var visual: Sprite2D = $Visual
@onready var hp_label: Label = $HpLabel
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var attack_area: Area2D = $AttackArea
@onready var attack_visual: Sprite2D = $AttackArea/AttackVisual

func is_striking() -> bool:
	return attack_area.monitoring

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
	# Called by a successful player parry. Interrupts the attack
	# and leaves the swordsman vulnerable.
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
	# NOTE: DEFEATED does NOT disable collision here. A dead enemy
	# must keep colliding while it falls, or it falls through the
	# floor forever (the DEFEATED branch disables collision once it
	# has landed, like the flyer). Respawn re-enables via this call.
	collision_shape.set_deferred("disabled", _dodge_passable)

func _ready() -> void:
	health = max_health
	# Variant sprite set (Shieldbearer / Duelist) selected by the .tscn
	# that instanced this enemy. Runs before the first animation update,
	# so no frame ever shows the wrong set.
	if sprite_prefix == "shieldbearer":
		IDLE_TEX = SHIELD_IDLE_TEX
		WALK_A_TEX = SHIELD_WALK_A_TEX
		WALK_B_TEX = SHIELD_WALK_B_TEX
		WINDUP_TEX = SHIELD_WINDUP_TEX
		STRIKE_TEX = SHIELD_STRIKE_TEX
		HURT_TEX = SHIELD_HURT_TEX
		DEAD_TEX = SHIELD_DEAD_TEX
	elif sprite_prefix == "duelist":
		IDLE_TEX = DUEL_IDLE_TEX
		WALK_A_TEX = DUEL_WALK_A_TEX
		WALK_B_TEX = DUEL_WALK_B_TEX
		WINDUP_TEX = DUEL_WINDUP_TEX
		STRIKE_TEX = DUEL_STRIKE_TEX
		HURT_TEX = DUEL_HURT_TEX
		DEAD_TEX = DUEL_DEAD_TEX
	elif sprite_prefix == "shambler":
		IDLE_TEX = SHAM_IDLE_TEX
		WALK_A_TEX = SHAM_WALK_A_TEX
		WALK_B_TEX = SHAM_WALK_B_TEX
		WINDUP_TEX = SHAM_WINDUP_TEX
		STRIKE_TEX = SHAM_STRIKE_TEX
		HURT_TEX = SHAM_HURT_TEX
		DEAD_TEX = SHAM_DEAD_TEX
	_spawn_position = global_position
	visual.modulate = visual_tint
	attack_area.monitoring = false
	attack_visual.visible = false
	attack_area.body_entered.connect(_on_attack_body_entered)
	_set_state(State.IDLE, 0.0)
	_update_hp_label()

func _set_state(new_state: int, duration: float) -> void:
	state = new_state
	_state_timer = duration
	# Leaving an attack cleans up the hitbox.
	if new_state != State.ATTACK and new_state != State.PREPARE:
		attack_area.monitoring = false
		attack_visual.visible = false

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
		# Stay dead until the player respawns at a checkpoint: the
		# corpse falls and settles, but never comes back on a timer.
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
		if _flash_timer <= 0.0 and state != State.PREPARE:
			visual.modulate = visual_tint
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
			# Patrol slowly. Notice the player and stop to look.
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
			# Brief notice: stop, face the player, then assess.
			velocity.x = 0.0
			if _player != null:
				visual.scale.x = 1.0 if to_player > 0.0 else -1.0
			if _state_timer <= 0.0:
				_set_state(State.OBSERVE, 0.4)
		State.APPROACH:
			# Move to sword range, then stop - do not run into the player.
			if distance <= sword_range or vertical > 120.0:
				velocity.x = 0.0
				_set_state(State.OBSERVE, 0.35)
			else:
				var direction: float = 1.0 if to_player > 0.0 else -1.0
				velocity.x = direction * chase_speed
				visual.scale.x = direction
		State.OBSERVE:
			# Hesitate and assess. This is the rhythm of the fight.
			velocity.x = 0.0
			if _player != null:
				visual.scale.x = 1.0 if to_player > 0.0 else -1.0
			if _state_timer <= 0.0:
				_decide_next(distance, vertical)
		State.PREPARE:
			# Wind-up: readable telegraph, face the player, stand still.
			# Colour tells you which attack is coming: yellow = slash,
			# orange = overhead, blue = thrust.
			velocity.x = 0.0
			if _player != null:
				visual.scale.x = 1.0 if to_player > 0.0 else -1.0
			if _attack_kind == AttackKind.OVERHEAD:
				visual.modulate = Color(1, 0.5, 0.2, 1)
			elif _attack_kind == AttackKind.THRUST:
				visual.modulate = Color(0.6, 0.8, 1, 1)
			else:
				visual.modulate = Color(1, 0.9, 0.3, 1)
			if _state_timer <= 0.0:
				_start_strike()
		State.ATTACK:
			# Strike is active. A thrust lunges forward.
			if _attack_data["lunge"] > 0.0 and _player != null:
				var direction: float = 1.0 if to_player > 0.0 else -1.0
				velocity.x = direction * float(_attack_data["lunge"])
			else:
				velocity.x = 0.0
			if _state_timer <= 0.0:
				_end_strike()
		State.RECOVER:
			velocity.x = 0.0
			if _state_timer <= 0.0:
				_set_state(State.OBSERVE, 0.3)
		State.GUARD:
			# Sword up, blocking. Player hits during guard do no damage.
			velocity.x = 0.0
			visual.modulate = Color(0.6, 0.8, 1, 1)
			if _state_timer <= 0.0:
				visual.modulate = visual_tint
				_set_state(State.OBSERVE, 0.35)
		State.RETREAT:
			# Create distance when under pressure.
			if _player != null:
				var direction: float = -1.0 if to_player > 0.0 else 1.0
				velocity.x = direction * 110.0
				visual.scale.x = -direction
			if _state_timer <= 0.0:
				_set_state(State.OBSERVE, 0.4)
		State.STAGGER:
			velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
			if _state_timer <= 0.0:
				if health <= 1:
					_set_state(State.RETREAT, 0.6)
				else:
					_set_state(State.OBSERVE, 0.25)
		State.STUNNED:
			# Vulnerable after a blocked overhead. Takes double damage.
			velocity.x = 0.0
			visual.modulate = Color(1, 1, 0.6, 1)
			if _state_timer <= 0.0:
				visual.modulate = visual_tint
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
	# The swordsman's sword only reaches a player standing on the
	# same level. A jumping / falling player is out of reach even
	# when the vertical gap is briefly small — a jump passes through
	# the 80px window on the way up and again on the way down, so a
	# pure vertical gate still lets the enemy wind up at an airborne
	# player. Used by _decide_next so it never winds up at one.
	if _player == null:
		return false
	if _player.has_method("is_on_floor"):
		return _player.is_on_floor()
	return true

func _decide_next(distance: float, vertical: float) -> void:
	if _player == null:
		_set_state(State.IDLE, 0.0)
		return
	# NOTE (gameplay fix 2026-12-08): enemy decisions must never be
	# driven by the protagonist's actions. The guard branch that used
	# to sit here read _player.is_attacking() and dropped the enemy
	# into GUARD (windup texture = the "crouch") whenever the player
	# swung — even a whiffed swing at empty air — so every player
	# action made nearby enemies crouch. It is removed: GUARD is no
	# longer entered from a decision. The GUARD state, the take_damage
	# block branch and guard_chance are kept, so the mechanic can be
	# re-wired by a design decision later.
	# Low health: sometimes retreat instead of pressing the attack.
	if health <= 1 and randf() < 0.5:
		_set_state(State.RETREAT, 0.6)
		return
	# Too far: close the distance. Far enough for a thrust: use it.
	# (A thrust also needs a grounded player: it lunges along the
	# floor at head height and cannot connect with a jumping one.)
	if distance > sword_range + 15.0:
		if distance < 140.0 and vertical < 80.0 and _player_is_grounded() and randf() < thrust_chance:
			_prepare_attack(AttackKind.THRUST)
		else:
			_set_state(State.APPROACH, 0.0)
		return
	# In range: pick an attack from the variant's weights — but only
	# if the player is grounded and on the same level. A jumping /
	# double-jumping player is 90-190px above the enemy's sword, out
	# of melee reach: winding up at thin air is what made the enemy
	# "crouch" every time the protagonist jumped. Wait / re-approach
	# instead (the same 80px gate the thrust branch already uses,
	# plus the grounded check — a jump passes through the 80px
	# window on the way up and down).
	if vertical > 80.0 or not _player_is_grounded():
		_set_state(State.APPROACH, 0.0)
		return
	_prepare_attack(_pick_in_range_attack())

func _pick_in_range_attack() -> int:
	var total: float = attack_slash_weight + attack_overhead_weight + attack_thrust_weight
	if total <= 0.0:
		return AttackKind.SLASH
	var roll: float = randf() * total
	if roll < attack_slash_weight:
		return AttackKind.SLASH
	if roll < attack_slash_weight + attack_overhead_weight:
		return AttackKind.OVERHEAD
	return AttackKind.THRUST

func _prepare_attack(kind: int) -> void:
	_attack_kind = kind
	_attack_data = ATTACKS[kind]
	_stun_after_strike = false
	var windup: float = float(_attack_data["windup"]) * windup_multiplier
	if kind == AttackKind.OVERHEAD:
		windup *= overhead_windup_multiplier
	_set_state(State.PREPARE, windup)

func _start_strike() -> void:
	_hit_bodies.clear()
	var direction: float = 1.0
	if _player != null:
		direction = 1.0 if _player.global_position.x > global_position.x else -1.0
	attack_area.position = Vector2(float(_attack_data["reach"]) * direction, float(_attack_data["area_y"]))
	attack_visual.scale.x = direction
	attack_area.monitoring = true
	attack_visual.visible = true
	visual.modulate = Color(1, 0.55, 0.2, 1)
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_swing"):
		sfx.play_swing()
	_set_state(State.ATTACK, float(_attack_data["strike"]))

func _end_strike() -> void:
	attack_area.monitoring = false
	attack_visual.visible = false
	visual.modulate = visual_tint
	if _stun_after_strike:
		_stun_after_strike = false
		_set_state(State.STUNNED, 1.2)
	else:
		_set_state(State.RECOVER, float(_attack_data["recovery"]))

func _on_attack_body_entered(body: Node2D) -> void:
	if body in _hit_bodies:
		return
	if not body.has_method("take_damage"):
		return
	_hit_bodies.append(body)
	var direction: float = 1.0 if body.global_position.x > global_position.x else -1.0
	# Stage 5: sparks and sound at the hit point.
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
		if sfx != null:
			if _attack_kind == AttackKind.OVERHEAD and sfx.has_method("play_heavy"):
				sfx.play_heavy()
			elif sfx.has_method("play_hit"):
				sfx.play_hit()
		_camera_shake(6.0, 0.2)
	# If the player blocked an overhead, the swordsman is stunned after.
	if body.get("is_blocking") == true:
		if _attack_kind == AttackKind.OVERHEAD:
			_stun_after_strike = true
	body.take_damage(int(_attack_data["damage"]), direction)

func take_damage(amount: int, from_direction: float, heavy: bool = false, launch: bool = false, reflected: bool = false) -> void:
	if state == State.DEFEATED:
		return
	# Guarding blocks the player's sword completely.
	if state == State.GUARD:
		visual.modulate = Color(1.8, 1.8, 1.8, 1)
		_flash_timer = 0.12
		velocity.x = from_direction * 60.0
		var fx: Node = _fx()
		if fx != null and fx.has_method("burst") and fx.has_method("hit_stop"):
			fx.burst(global_position + Vector2(0, -24), Color(0.5, 0.8, 1, 1), 8, 150.0)
		var sfx: Node = _sfx()
		if sfx != null and sfx.has_method("play_block"):
			sfx.play_block()
		return
	# Stunned: vulnerable, double damage — except for a reflected
	# arrow, which always deals a flat 1 (the player's chosen rule).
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
	if health <= 0:
		_die()
	else:
		# A hit interrupts whatever he was doing and staggers him.
		_set_state(State.STAGGER, 0.5 if heavy else 0.25)

func _die() -> void:
	_set_state(State.DEFEATED, 0.0)
	# Clear any hit flash: the DEFEATED branch returns before the
	# flash timer runs, so a leftover 1.8 modulate would stick on
	# the corpse forever (same fix as the flyer's _die). Reset to
	# visual_tint, not white, so Shieldbearer/Duelist corpses keep
	# their identity tint (plain swordsman tint is white).
	visual.modulate = visual_tint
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
	# Called by the player on checkpoint respawn: a killed enemy
	# comes back at its post, alive and at full health.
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
	visual.modulate = visual_tint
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
		return
	if _flash_timer > 0.0 and state != State.PREPARE:
		visual.texture = HURT_TEX
	elif state == State.PREPARE:
		visual.texture = WINDUP_TEX
	elif state == State.ATTACK:
		visual.texture = STRIKE_TEX
	elif state == State.GUARD:
		visual.texture = WINDUP_TEX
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
