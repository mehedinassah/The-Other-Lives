extends CharacterBody2D
class_name Gatekeeper

# Step 12 - The Gatekeeper, final boss of Chapter 1.
#
# A tall armoured figure (64x96) guarding the Gate. He reuses the
# swordsman's state-machine structure (IDLE / DETECT / APPROACH /
# OBSERVE / PREPARE / ATTACK / RECOVER / STAGGER / STUNNED / DEFEATED,
# plus KNEEL for phase changes and LEAP for the slam) but has his own
# attack table and phase logic. He is dormant until the arena
# activates him (activate()), and the arena resets him (reset_fight())
# when the player dies and respawns at Checkpoint 3.
#
# HP 24. Phases by HP: 1 = 24-15, 2 = 14-8, 3 = 7-0.
#   Phase 1: Triple Slash + Leaping Slam.
#   Phase 2: + Sweeping Beam, + Summon (two duelists once at HP 12).
#   Phase 3: all attacks, telegraphs ~30% shorter, Leaping Slam spawns
#     a travelling floor shockwave on landing.
#
# Difficulty target (user decision): tough but fair - clear telegraphs,
# generous punish windows. Parrying any slash of the Triple Slash
# stuns him for 2s (longer than a normal enemy): stun() enforces a
# 2.0s minimum, so the player's 1.5s parry stun becomes a 2s opening.
# While STUNNED he takes double damage, like the swordsman.
# Phase changes kneel him for 1.5s (invulnerable) while the arena
# darkens and shows a line of text.
#
# All damage he deals goes through the player's take_damage, so dodge
# i-frames, block and parry all apply. He never subtracts HP directly.

const ARENA_LEFT: float = 45440.0
const ARENA_RIGHT: float = 51080.0
const FLOOR_Y: float = 130.0

@export var max_health: int = 24
@export var walk_speed: float = 90.0
@export var sword_range: float = 110.0

# kind, telegraph, damage, reach, area_y, recovery
# Triple Slash fires three slashes 0.27s apart inside its ATTACK time.
const ATTACKS: Array = [
	{"name": "triple_slash", "telegraph": 0.5, "damage": 1, "reach": 48.0, "area_y": -48.0, "recovery": 0.5},
	{"name": "leap_slam", "telegraph": 0.8, "damage": 2, "reach": 0.0, "area_y": 0.0, "recovery": 1.0},
	{"name": "beam", "telegraph": 0.7, "damage": 1, "reach": 0.0, "area_y": 0.0, "recovery": 0.7},
	{"name": "summon", "telegraph": 1.0, "damage": 0, "reach": 0.0, "area_y": 0.0, "recovery": 0.8},
]
const ATTACK_TRIPLE: int = 0
const ATTACK_LEAP: int = 1
const ATTACK_BEAM: int = 2
const ATTACK_SUMMON: int = 3

const BEAM_SCENE: PackedScene = preload("res://scenes/enemies/beam.tscn")
const SHOCKWAVE_SCENE: PackedScene = preload("res://scenes/enemies/shockwave.tscn")
const DUELIST_SCENE: PackedScene = preload("res://scenes/enemies/duelist.tscn")

const IDLE_TEX: Texture2D = preload("res://assets/sprites/gatekeeper_idle.png")
const WALK_A_TEX: Texture2D = preload("res://assets/sprites/gatekeeper_walk_a.png")
const WALK_B_TEX: Texture2D = preload("res://assets/sprites/gatekeeper_walk_b.png")
const WINDUP_TEX: Texture2D = preload("res://assets/sprites/gatekeeper_windup.png")
const STRIKE_TEX: Texture2D = preload("res://assets/sprites/gatekeeper_strike.png")
const HURT_TEX: Texture2D = preload("res://assets/sprites/gatekeeper_hurt.png")
const KNEEL_TEX: Texture2D = preload("res://assets/sprites/gatekeeper_kneel.png")
const SUMMON_TEX: Texture2D = preload("res://assets/sprites/gatekeeper_summon.png")
const BEAM_TEX: Texture2D = preload("res://assets/sprites/gatekeeper_beam.png")
const CROUCH_TEX: Texture2D = preload("res://assets/sprites/gatekeeper_crouch.png")

enum State { IDLE, DETECT, APPROACH, OBSERVE, PREPARE, ATTACK, RECOVER, STAGGER, STUNNED, DEFEATED, KNEEL, LEAP }

var health: int = 24
var phase: int = 1
var state: int = State.IDLE
var is_defeated: bool = false
# Test-visible: slashes fired in the current Triple Slash, and the
# most recent beam/shockwave node (null once it frees itself).
var attack_sub: int = 0
var last_wave: Node2D = null
var summon_count: int = 0

var _active: bool = false
var _state_timer: float = 0.0
var _attack_kind: int = ATTACK_TRIPLE
var _attack_data: Dictionary = ATTACKS[0]
var _attack_elapsed: float = 0.0
var _slash_timer: float = 0.0
var _attack_fired: bool = false
var _leap_target: float = 49000.0
var _summoned: bool = false
var _summon_pending: bool = false
var _summoned_duelists: Array = []
var _spawn_position: Vector2 = Vector2.ZERO
var _flash_timer: float = 0.0
var _hit_bodies: Array = []
var _player: Node2D = null
var _dodge_passable: bool = false
var _anim_timer: float = 0.0
var _walk_frame: bool = false
var _dissolve_timer: float = 0.0
var _dissolve_burst: float = 0.0

@onready var visual: Sprite2D = $Visual
@onready var hp_label: Label = $HpLabel
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var attack_area: Area2D = $AttackArea
@onready var attack_visual: Sprite2D = $AttackArea/AttackVisual
@onready var landing_marker: Sprite2D = $LandingMarker
@onready var dropped_sword: Sprite2D = $DroppedSword

func is_striking() -> bool:
	return attack_area.monitoring

func _fx() -> Node:
	return get_tree().get_first_node_in_group("impact_fx")

func _sfx() -> Node:
	return get_tree().get_first_node_in_group("sfx")

func _arena() -> Node:
	return get_tree().get_first_node_in_group("boss_arena")

func _camera_shake(strength: float, duration: float) -> void:
	var camera: Node = get_tree().get_first_node_in_group("camera")
	if camera != null and camera.has_method("shake"):
		camera.shake(strength, duration)

func stun(duration: float) -> void:
	# Called by a successful player parry. A parry on the Gatekeeper
	# stuns him for 2s (the player's parry passes 1.5s; the boss
	# minimum upgrades it) - the main damage opening of the fight.
	if state == State.DEFEATED or state == State.KNEEL:
		return
	attack_area.set_deferred("monitoring", false)
	attack_visual.visible = false
	landing_marker.visible = false
	visual.modulate = Color(1, 1, 0.6, 1)
	_set_state(State.STUNNED, maxf(duration, 2.0))

func set_dodge_passable(passable: bool) -> void:
	_dodge_passable = passable
	_update_collision()

func _update_collision() -> void:
	collision_shape.set_deferred("disabled", state == State.DEFEATED or _dodge_passable)

func activate() -> void:
	# The arena trigger calls this when the player crosses x 45,600.
	if _active or is_defeated:
		return
	_active = true
	_set_state(State.DETECT, 0.4)

func reset_fight() -> void:
	# The arena calls this when the player respawns at Checkpoint 3
	# after dying: the fight starts over from scratch, and any
	# summoned duelists are gone (a fresh attempt).
	health = max_health
	phase = 1
	is_defeated = false
	_active = false
	_summoned = false
	_summon_pending = false
	summon_count = 0
	attack_sub = 0
	last_wave = null
	_dissolve_timer = 0.0
	_clear_summoned()
	global_position = _spawn_position
	velocity = Vector2.ZERO
	attack_area.set_deferred("monitoring", false)
	attack_visual.visible = false
	landing_marker.visible = false
	dropped_sword.visible = false
	visual.visible = true
	visual.texture = IDLE_TEX
	visual.position = Vector2(0, -48)
	visual.modulate = Color(1, 1, 1, 1)
	_dodge_passable = false
	_set_state(State.IDLE, 0.0)
	_update_collision()
	_update_hp_label()

func _clear_summoned() -> void:
	for d in _summoned_duelists:
		if is_instance_valid(d):
			d.queue_free()
	_summoned_duelists.clear()

func _ready() -> void:
	add_to_group("enemy")
	health = max_health
	_spawn_position = global_position
	attack_area.set_deferred("monitoring", false)
	attack_visual.visible = false
	landing_marker.visible = false
	dropped_sword.visible = false
	attack_area.body_entered.connect(_on_attack_body_entered)
	_set_state(State.IDLE, 0.0)
	_update_hp_label()

func _set_state(new_state: int, duration: float) -> void:
	state = new_state
	_state_timer = duration
	if new_state != State.ATTACK and new_state != State.PREPARE:
		attack_area.set_deferred("monitoring", false)
		attack_visual.visible = false
	if new_state != State.PREPARE and new_state != State.LEAP:
		landing_marker.visible = false

func _physics_process(delta: float) -> void:
	if global_position.y > 900.0:
		global_position = _spawn_position
		velocity = Vector2.ZERO
		return
	if state == State.DEFEATED:
		# Dissolve into pale blue-violet motes, then the sword is all
		# that is left on the floor.
		_dissolve_timer -= delta
		_dissolve_burst -= delta
		if _dissolve_burst <= 0.0 and _dissolve_timer > 0.0:
			_dissolve_burst = 0.15
			var fx: Node = _fx()
			if fx != null and fx.has_method("burst"):
				var at: Vector2 = global_position + Vector2(randf_range(-20, 20), randf_range(-90, -10))
				fx.burst(at, Color(0.72, 0.78, 1.0), 10, 200.0)
				fx.burst(at, Color(0.9, 0.85, 1.0), 6, 140.0)
		if _dissolve_timer <= 0.0 and visual.visible:
			visual.visible = false
			dropped_sword.visible = true
		if not is_on_floor():
			velocity.y += get_gravity().y * delta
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

	var distance: float = 9999.0
	var to_player: float = 0.0
	if _player != null:
		to_player = _player.global_position.x - global_position.x
		distance = absf(to_player)

	match state:
		State.IDLE:
			# Dormant until the arena activates him. Stand and wait.
			velocity.x = 0.0
			if _player != null and _active:
				visual.scale.x = 1.0 if to_player > 0.0 else -1.0
		State.DETECT:
			velocity.x = 0.0
			if _player != null:
				visual.scale.x = 1.0 if to_player > 0.0 else -1.0
			if _state_timer <= 0.0:
				_set_state(State.OBSERVE, 0.4)
		State.APPROACH:
			if distance <= sword_range:
				velocity.x = 0.0
				_set_state(State.OBSERVE, 0.35)
			else:
				var direction: float = 1.0 if to_player > 0.0 else -1.0
				velocity.x = direction * walk_speed
				visual.scale.x = direction
		State.OBSERVE:
			velocity.x = 0.0
			if _player != null:
				visual.scale.x = 1.0 if to_player > 0.0 else -1.0
			if _state_timer <= 0.0:
				_decide_next(distance)
		State.PREPARE:
			velocity.x = 0.0
			if _player != null:
				visual.scale.x = 1.0 if to_player > 0.0 else -1.0
			# Telegraph colour + pose per attack. White = triple slash,
			# orange crouch + floor marker = leap, blue = beam,
			# violet = summon.
			if _attack_kind == ATTACK_LEAP:
				visual.modulate = Color(1, 0.6, 0.25, 1)
				if _player != null:
					_leap_target = clampf(_player.global_position.x, ARENA_LEFT + 40.0, ARENA_RIGHT - 40.0)
				landing_marker.visible = true
				landing_marker.position = Vector2(_leap_target - global_position.x, -8)
			elif _attack_kind == ATTACK_BEAM:
				visual.modulate = Color(0.5, 0.75, 1, 1)
			elif _attack_kind == ATTACK_SUMMON:
				visual.modulate = Color(0.75, 0.6, 1, 1)
			else:
				visual.modulate = Color(1.9, 1.9, 1.9, 1)
			if _state_timer <= 0.0:
				_start_attack()
		State.ATTACK:
			_attack_elapsed += delta
			velocity.x = 0.0
			if _attack_kind == ATTACK_TRIPLE:
				# Three slashes, 0.27s apart; each active 0.15s.
				if attack_sub < 3 and _attack_elapsed >= float(attack_sub) * 0.27:
					_fire_slash()
				if _slash_timer > 0.0:
					_slash_timer -= delta
					if _slash_timer <= 0.0:
						attack_area.set_deferred("monitoring", false)
						attack_visual.visible = false
				if _attack_elapsed >= 0.69:
					_end_attack()
			elif _attack_kind == ATTACK_BEAM or _attack_kind == ATTACK_SUMMON:
				if not _attack_fired:
					_attack_fired = true
					if _attack_kind == ATTACK_BEAM:
						_fire_beam()
					else:
						_fire_summon()
				if _attack_elapsed >= 0.3:
					_end_attack()
		State.LEAP:
			# Airborne toward the marker. Land = slam. The marker is a
			# child of the boss, so re-aim it every frame or it drifts
			# with him through the air.
			landing_marker.position = Vector2(_leap_target - global_position.x, -8)
			if is_on_floor() and velocity.y >= 0.0:
				_land_slam()
		State.RECOVER:
			velocity.x = 0.0
			if _state_timer <= 0.0:
				_set_state(State.OBSERVE, 0.3)
		State.KNEEL:
			# Phase change: 1.5s, invulnerable, arena darkens + text.
			velocity.x = 0.0
			if _state_timer <= 0.0:
				visual.modulate = Color(1, 1, 1, 1)
				_set_state(State.OBSERVE, 0.4)
		State.STAGGER:
			velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
			if _state_timer <= 0.0:
				_set_state(State.OBSERVE, 0.25)
		State.STUNNED:
			velocity.x = 0.0
			visual.modulate = Color(1, 1, 0.6, 1)
			if _state_timer <= 0.0:
				visual.modulate = Color(1, 1, 1, 1)
				_set_state(State.OBSERVE, 0.4)

	_update_animation(delta)
	move_and_slide()
	# Never leave the arena (and never walk through the Gate).
	global_position.x = clampf(global_position.x, ARENA_LEFT, ARENA_RIGHT)

func _phase_for_hp(hp: int) -> int:
	if hp >= 15:
		return 1
	if hp >= 8:
		return 2
	return 3

func _telegraph_scale() -> float:
	# Phase 3: telegraphs ~30% shorter.
	return 0.7 if phase == 3 else 1.0

func attack_weights(attack_phase: int, distance: float) -> Dictionary:
	# The attack mix for a phase, testable without randomness.
	# Phase 1: slash + leap only. Phase 2+: beam joins in.
	# Summon is not in the mix - it is queued once at HP 12.
	if distance > 220.0:
		return {"triple": 0.0, "leap": 1.0, "beam": 0.0}
	if attack_phase == 1:
		return {"triple": 0.65, "leap": 0.35, "beam": 0.0}
	return {"triple": 0.45, "leap": 0.3, "beam": 0.25}

func _decide_next(distance: float) -> void:
	if _player == null:
		_set_state(State.IDLE, 0.0)
		return
	if _summon_pending:
		_summon_pending = false
		_prepare_attack(ATTACK_SUMMON)
		return
	var weights: Dictionary = attack_weights(phase, distance)
	# Too far to leap (a leap covers ~600px at most): walk instead.
	if distance > 600.0:
		_set_state(State.APPROACH, 0.0)
		return
	if distance > sword_range + 15.0 and float(weights["leap"]) >= 1.0:
		_prepare_attack(ATTACK_LEAP)
		return
	if distance > sword_range + 15.0:
		_set_state(State.APPROACH, 0.0)
		return
	var total: float = float(weights["triple"]) + float(weights["leap"]) + float(weights["beam"])
	var roll: float = randf() * total
	if roll < float(weights["triple"]):
		_prepare_attack(ATTACK_TRIPLE)
	elif roll < float(weights["triple"]) + float(weights["leap"]):
		_prepare_attack(ATTACK_LEAP)
	else:
		_prepare_attack(ATTACK_BEAM)

func _prepare_attack(kind: int) -> void:
	_attack_kind = kind
	_attack_data = ATTACKS[kind]
	var telegraph: float = float(_attack_data["telegraph"]) * _telegraph_scale()
	_set_state(State.PREPARE, telegraph)

# Test hook: force a specific attack with its proper telegraph, whatever
# the phase or distance. The phase-gating itself is tested through
# attack_weights(), not through this hook.
func force_attack(kind: int) -> void:
	if state == State.DEFEATED or not _active:
		return
	attack_area.set_deferred("monitoring", false)
	attack_visual.visible = false
	_prepare_attack(kind)

func _start_attack() -> void:
	_hit_bodies.clear()
	attack_sub = 0
	_attack_elapsed = 0.0
	_slash_timer = 0.0
	_attack_fired = false
	visual.modulate = Color(1, 1, 1, 1)
	if _attack_kind == ATTACK_LEAP:
		# Leap to the marker: rise, then come down on it. vy -380 gives
		# ~0.78s of airtime, so vx = dx / 0.78 lands on the marker.
		# Leaps are capped at 600px (the decide step only picks a leap
		# inside that range); the clamp is a safety net.
		var dx: float = clampf(_leap_target - global_position.x, -600.0, 600.0)
		_leap_target = global_position.x + dx
		velocity = Vector2(dx / 0.78, -380.0)
		landing_marker.visible = true
		landing_marker.position = Vector2(_leap_target - global_position.x, -8)
		_set_state(State.LEAP, 0.0)
		var sfx: Node = _sfx()
		if sfx != null and sfx.has_method("play_jump"):
			sfx.play_jump()
	else:
		_set_state(State.ATTACK, 0.0)

func _fire_slash() -> void:
	attack_sub += 1
	# Each slash is its own strike: clear the per-strike hit list, or
	# slashes 2 and 3 can never hurt a player still standing in range
	# (re-enabling monitoring re-fires body_entered for him, but the
	# old entry in _hit_bodies would block it).
	_hit_bodies.clear()
	var direction: float = 1.0
	if _player != null:
		direction = 1.0 if _player.global_position.x > global_position.x else -1.0
	attack_area.position = Vector2(float(_attack_data["reach"]) * direction, float(_attack_data["area_y"]))
	attack_visual.scale.x = direction
	attack_area.monitoring = true
	attack_visual.visible = true
	_slash_timer = 0.15
	visual.modulate = Color(1, 0.55, 0.2, 1)
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_swing"):
		sfx.play_swing()

func _fire_beam() -> void:
	var direction: float = 1.0
	if _player != null:
		direction = 1.0 if _player.global_position.x > global_position.x else -1.0
	var beam: Area2D = BEAM_SCENE.instantiate()
	beam.global_position = global_position + Vector2(48.0 * direction, -60.0)
	beam.direction = direction
	get_parent().add_child(beam)
	last_wave = beam
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_bow_twang"):
		sfx.play_bow_twang()
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst"):
		fx.burst(global_position + Vector2(48.0 * direction, -60), Color(0.5, 0.75, 1, 1), 12, 220.0)

func _fire_summon() -> void:
	_summoned = true
	summon_count += 1
	var spots: Array = [46200.0, 50400.0]
	for spot in spots:
		var x: float = float(spot)
		if absf(x - global_position.x) < 150.0:
			x = clampf(x + 300.0 if x < global_position.x else x - 300.0, ARENA_LEFT + 100.0, ARENA_RIGHT - 100.0)
		var duelist: CharacterBody2D = DUELIST_SCENE.instantiate()
		duelist.global_position = Vector2(x, FLOOR_Y)
		get_parent().add_child(duelist)
		# Summoned duelists fight normally but do NOT respawn: a huge
		# respawn delay leaves them fallen for the rest of the fight.
		duelist.set("respawn_time", 9999.0)
		duelist.set("patrol_left", x - 300.0)
		duelist.set("patrol_right", x + 300.0)
		_summoned_duelists.append(duelist)
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_screech"):
		sfx.play_screech()
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst"):
		for spot in spots:
			fx.burst(Vector2(float(spot), FLOOR_Y - 24), Color(0.75, 0.6, 1, 1), 14, 200.0)

func _land_slam() -> void:
	landing_marker.visible = false
	visual.modulate = Color(1, 1, 1, 1)
	velocity = Vector2.ZERO
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst"):
		fx.burst(global_position + Vector2(0, -8), Color(0.8, 0.75, 0.6, 1), 18, 260.0)
		fx.burst(global_position + Vector2(0, -8), Color(1, 0.6, 0.2, 1), 10, 180.0)
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_thud"):
		sfx.play_thud()
	_camera_shake(14.0, 0.35)
	# Direct hit: the player failed to move off the marker. Damage 2.
	if _player != null and not _player.get("is_dead"):
		var dx: float = absf(_player.global_position.x - global_position.x)
		var dy: float = absf(_player.global_position.y - global_position.y)
		if dx < 90.0 and dy < 80.0:
			var dir: float = 1.0 if _player.global_position.x > global_position.x else -1.0
			_player.take_damage(2, dir)
	# Phase 3: the slam sends a shockwave along the floor toward the
	# player's side. Jump over it.
	if phase == 3:
		var wave_dir: float = 1.0
		if _player != null:
			wave_dir = 1.0 if _player.global_position.x >= global_position.x else -1.0
		var wave: Area2D = SHOCKWAVE_SCENE.instantiate()
		wave.global_position = global_position + Vector2(60.0 * wave_dir, -12.0)
		wave.direction = wave_dir
		get_parent().add_child(wave)
		last_wave = wave
	_set_state(State.RECOVER, float(_attack_data["recovery"]))

func _end_attack() -> void:
	attack_area.set_deferred("monitoring", false)
	attack_visual.visible = false
	visual.modulate = Color(1, 1, 1, 1)
	_set_state(State.RECOVER, float(_attack_data["recovery"]))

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
	body.take_damage(int(_attack_data["damage"]), direction)

func take_damage(amount: int, from_direction: float, heavy: bool = false, launch: bool = false) -> void:
	if state == State.DEFEATED or state == State.KNEEL:
		return
	# Stunned: vulnerable, double damage (the parry punish window).
	if state == State.STUNNED:
		amount *= 2
	health -= amount
	_update_hp_label()
	visual.modulate = Color(1.8, 1.8, 1.8, 1)
	_flash_timer = 0.12
	# He is heavy: small knockback, never launched.
	velocity.x = from_direction * 80.0
	if health <= 0:
		_die()
		return
	# Summon queues once, the first time HP drops to 12 or below.
	# This runs BEFORE the phase-change return below, or a hit that
	# crosses into phase 2 would never queue the summon.
	if not _summoned and not _summon_pending and health <= 12:
		_summon_pending = true
	# Phase change: kneel 1.5s, invulnerable, arena darkens + text.
	var new_phase: int = _phase_for_hp(health)
	if new_phase > phase:
		phase = new_phase
		attack_area.set_deferred("monitoring", false)
		attack_visual.visible = false
		landing_marker.visible = false
		visual.texture = KNEEL_TEX
		visual.modulate = Color(1, 1, 1, 1)
		_set_state(State.KNEEL, 1.5)
		var arena: Node = _arena()
		if arena != null and arena.has_method("notify_phase_change"):
			arena.notify_phase_change(phase)
		return
	_set_state(State.STAGGER, 0.5 if heavy else 0.25)

func _die() -> void:
	is_defeated = true
	attack_area.set_deferred("monitoring", false)
	attack_visual.visible = false
	landing_marker.visible = false
	visual.texture = KNEEL_TEX
	visual.position = Vector2(0, -48)
	visual.modulate = Color(1, 1, 1, 1)
	_dissolve_timer = 1.5
	_dissolve_burst = 0.0
	# His summoned duelists dissolve with him - the fight is over.
	_clear_summoned()
	_set_state(State.DEFEATED, 0.0)
	_update_collision()
	hp_label.text = "Defeated!"
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst"):
		fx.burst(global_position + Vector2(0, -48), Color(0.72, 0.78, 1.0), 24, 300.0)
		fx.burst(global_position + Vector2(0, -48), Color(1.0, 0.9, 0.4), 12, 200.0)
	_camera_shake(10.0, 0.4)
	var arena: Node = _arena()
	if arena != null and arena.has_method("notify_defeated"):
		arena.notify_defeated()

func _update_animation(delta: float) -> void:
	visual.position = Vector2(0, -48)
	if state == State.DEFEATED or state == State.KNEEL:
		visual.texture = KNEEL_TEX
		return
	if _flash_timer > 0.0 and state != State.PREPARE:
		visual.texture = HURT_TEX
	elif state == State.PREPARE:
		if _attack_kind == ATTACK_LEAP:
			visual.texture = CROUCH_TEX
		elif _attack_kind == ATTACK_BEAM:
			visual.texture = BEAM_TEX
		elif _attack_kind == ATTACK_SUMMON:
			visual.texture = SUMMON_TEX
		else:
			visual.texture = WINDUP_TEX
	elif state == State.ATTACK:
		if _attack_kind == ATTACK_SUMMON:
			visual.texture = SUMMON_TEX
		elif _attack_kind == ATTACK_BEAM:
			visual.texture = BEAM_TEX
		else:
			visual.texture = STRIKE_TEX
	elif state == State.LEAP:
		visual.texture = STRIKE_TEX
	elif state == State.STUNNED or state == State.STAGGER:
		visual.texture = HURT_TEX
	elif is_on_floor() and absf(velocity.x) > 10.0:
		_anim_timer -= delta
		if _anim_timer <= 0.0:
			_anim_timer = 0.2
			_walk_frame = not _walk_frame
			visual.texture = WALK_A_TEX if _walk_frame else WALK_B_TEX
	else:
		visual.texture = IDLE_TEX
		_anim_timer = 0.0

func _update_hp_label() -> void:
	hp_label.text = "HP: %d" % health
