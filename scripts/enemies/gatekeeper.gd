extends CharacterBody2D
class_name Gatekeeper

# Step 12 - The Gatekeeper, final boss of Chapter 1.
#
# A bulky horned drake (96x128), not a human: dark scales with gold
# belly plates, folded wings, a long tail, glowing red-violet eyes. He
# reuses the swordsman's state-machine structure (IDLE / DETECT /
# APPROACH / OBSERVE / PREPARE / ATTACK / RECOVER / STAGGER / STUNNED /
# DEFEATED, plus KNEEL for phase changes) but has his own attack table
# and phase logic. He is dormant until the arena activates him
# (activate()), and the arena resets him (reset_fight()) when the
# player dies and respawns at Checkpoint 3.
#
# HP 24. Phases by HP: 1 = 24-15, 2 = 14-8, 3 = 7-0.
#   Phase 1: Triple Slash + Tail Swipe + Eye Lasers.
#   Phase 2: + Fire Breath, + Summon (two duelists once at HP 12).
#   Phase 3: all attacks, telegraphs ~30% shorter.
#
# He GROWS with every phase: visual scale 1.0x -> 1.15x -> 1.3x
# (visual only - the collision shape never changes, so the fight
# stays fair). Every phase change also shakes the screen hard
# (_camera_shake(16, 0.6)) and roars (sfx play_roar).
#
# Difficulty target (user decision): tough but fair - clear telegraphs,
# generous punish windows. Parrying any slash of the Triple Slash
# stuns him for 2s (longer than a normal enemy): stun() enforces a
# 2.0s minimum, so the player's 1.5s parry stun becomes a 2s opening.
# While STUNNED he takes double damage, like the swordsman.
# Phase changes kneel him for 1.5s (invulnerable) while the arena
# darkens and shows a line of text.
#
# Attacks (all damage goes through the player's take_damage, so dodge
# i-frames, block and parry all apply):
#   Triple Slash: three slashes 0.27s apart, dmg 1 each, parryable.
#   Eye Lasers: 0.6s telegraph (eyes blaze red/violet), then 3
#     projectiles from eye height at -84 / -64 / -44, dmg 1 each.
#     The lowest grazes a standing player's head; crouch or jump
#     clears all three. (projectile.gd only flies horizontally, so
#     the "fan" is a vertical spread, not angled shots.)
#   Fire Breath: 0.7s telegraph (mouth glows orange), then 5 fire
#     projectiles in a vertical cone (-78..-6), speed 400, dmg 1.
#     The top flames pass over a standing player; jump over the cone
#     (top flame -78 is below the player's ~94px jump apex) or dodge
#     through it.
#   Tail Swipe: 0.9s telegraph (pale green flash, tail raised), then
#     one wide sweep, dmg 1, strong knockback. Hits 20..140px in
#     front and -68..-28 high: dodge away or jump over it.
#
# On death he dissolves and a treasure chest spawns on the arena
# floor near him (loaded at runtime with a ResourceLoader.exists
# guard, so a missing chest scene never breaks the fight).

const ARENA_LEFT: float = 45440.0
const ARENA_RIGHT: float = 51080.0
const FLOOR_Y: float = 130.0

@export var max_health: int = 24
@export var walk_speed: float = 90.0
@export var sword_range: float = 110.0

# kind, telegraph, damage, reach, area_y, recovery
# Triple Slash fires three slashes 0.27s apart inside its ATTACK time.
# Tail Swipe's reach is the centre of a wide (120px) sweep area.
const ATTACKS: Array = [
	{"name": "triple_slash", "telegraph": 0.5, "damage": 1, "reach": 48.0, "area_y": -48.0, "recovery": 0.5},
	{"name": "eye_lasers", "telegraph": 0.6, "damage": 1, "reach": 0.0, "area_y": 0.0, "recovery": 0.7},
	{"name": "fire_breath", "telegraph": 0.7, "damage": 1, "reach": 0.0, "area_y": 0.0, "recovery": 0.8},
	{"name": "tail_swipe", "telegraph": 0.9, "damage": 1, "reach": 80.0, "area_y": -48.0, "recovery": 0.7},
	{"name": "summon", "telegraph": 1.0, "damage": 0, "reach": 0.0, "area_y": 0.0, "recovery": 0.8},
]
const ATTACK_TRIPLE: int = 0
const ATTACK_LASERS: int = 1
const ATTACK_FIRE: int = 2
const ATTACK_TAIL: int = 3
const ATTACK_SUMMON: int = 4

# Laser heights relative to the boss origin (feet): a fan from eye
# height. Fire-breath heights: a vertical cone, top flame low enough
# to jump over (player jump apex ~94px).
const LASER_HEIGHTS: Array = [-84.0, -64.0, -44.0]
const FIRE_HEIGHTS: Array = [-78.0, -60.0, -42.0, -24.0, -6.0]
const LASER_SPEED: float = 520.0
const LASER_RANGE: float = 900.0
const FIRE_SPEED: float = 400.0
const FIRE_RANGE: float = 650.0

# Visual growth per phase (visual only - collision never changes).
const GROWTH_PHASE_2: float = 1.15
const GROWTH_PHASE_3: float = 1.3
const RAGE_SHAKE_STRENGTH: float = 16.0
const RAGE_SHAKE_DURATION: float = 0.6
# Tail swipe knockback: much stronger than a normal hit (220).
const TAIL_KNOCKBACK: float = 340.0

const LASER_SCENE: PackedScene = preload("res://scenes/enemies/laser.tscn")
const FIREBALL_SCENE: PackedScene = preload("res://scenes/enemies/fireball.tscn")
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
const TAIL_TEX: Texture2D = preload("res://assets/sprites/gatekeeper_tail.png")

enum State { IDLE, DETECT, APPROACH, OBSERVE, PREPARE, ATTACK, RECOVER, STAGGER, STUNNED, DEFEATED, KNEEL }

var health: int = 24
var phase: int = 1
var state: int = State.IDLE
var is_defeated: bool = false
# Test-visible: slashes fired in the current Triple Slash, the most
# recent boss projectile, all projectiles from the last ranged attack,
# and the chest spawned on death (null if the chest scene was absent).
var attack_sub: int = 0
var last_wave: Node2D = null
var last_projectiles: Array = []
var summon_count: int = 0
var chest_spawned: bool = false
var last_chest: Node2D = null

var _active: bool = false
var _state_timer: float = 0.0
var _attack_kind: int = ATTACK_TRIPLE
var _attack_data: Dictionary = ATTACKS[0]
var _attack_elapsed: float = 0.0
var _slash_timer: float = 0.0
var _attack_fired: bool = false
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
var _growth: float = 1.0
var _tail_shape: RectangleShape2D = null
var _slash_shape: RectangleShape2D = null

@onready var visual: Sprite2D = $Visual
@onready var hp_label: Label = $HpLabel
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var attack_area: Area2D = $AttackArea
@onready var attack_shape: CollisionShape2D = $AttackArea/CollisionShape2D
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

func _apply_facing(direction: float) -> void:
	# visual.scale.x encodes facing; the magnitude is the phase growth.
	# Every facing assignment goes through here so growth survives it.
	var facing: float = 1.0 if direction >= 0.0 else -1.0
	visual.scale = Vector2(facing * _growth, _growth)

func stun(duration: float) -> void:
	# Called by a successful player parry. A parry on the Gatekeeper
	# stuns him for 2s (the player's parry passes 1.5s; the boss
	# minimum upgrades it) - the main damage opening of the fight.
	if state == State.DEFEATED or state == State.KNEEL:
		return
	attack_area.set_deferred("monitoring", false)
	attack_visual.visible = false
	landing_marker.visible = false
	_restore_attack_shape()
	visual.modulate = Color(1, 1, 0.6, 1)
	_set_state(State.STUNNED, maxf(duration, 2.0))

func set_dodge_passable(passable: bool) -> void:
	_dodge_passable = passable
	_update_collision()

func _update_collision() -> void:
	collision_shape.set_deferred("disabled", state == State.DEFEATED or _dodge_passable)

func _restore_attack_shape() -> void:
	# The tail swipe swaps in a wide sweep shape; everything else uses
	# the narrow slash shape from the scene. Deferred: this runs from
	# _die()/stun(), which can be reached from a body_entered callback
	# mid-flush, where a direct shape change errors in the physics
	# server ("Can't change this state while flushing queries").
	if _slash_shape != null and attack_shape != null:
		attack_shape.set_deferred("shape", _slash_shape)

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
	last_projectiles.clear()
	chest_spawned = false
	last_chest = null
	_growth = 1.0
	_dissolve_timer = 0.0
	_clear_summoned()
	global_position = _spawn_position
	velocity = Vector2.ZERO
	attack_area.set_deferred("monitoring", false)
	attack_visual.visible = false
	landing_marker.visible = false
	dropped_sword.visible = false
	_restore_attack_shape()
	visual.visible = true
	visual.texture = IDLE_TEX
	visual.position = Vector2(0, -64)
	_apply_facing(1.0)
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
	# Wide sweep shape for the tail swipe (120x40); the scene's narrow
	# shape stays the slash shape. Built in code so the scene file
	# needs no second shape node.
	_tail_shape = RectangleShape2D.new()
	_tail_shape.size = Vector2(120, 40)
	_slash_shape = attack_shape.shape
	attack_area.body_entered.connect(_on_attack_body_entered)
	_set_state(State.IDLE, 0.0)
	_update_hp_label()

func _set_state(new_state: int, duration: float) -> void:
	state = new_state
	_state_timer = duration
	if new_state != State.ATTACK and new_state != State.PREPARE:
		attack_area.set_deferred("monitoring", false)
		attack_visual.visible = false
	if new_state != State.PREPARE:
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
				_apply_facing(to_player)
		State.DETECT:
			velocity.x = 0.0
			if _player != null:
				_apply_facing(to_player)
			if _state_timer <= 0.0:
				_set_state(State.OBSERVE, 0.4)
		State.APPROACH:
			if distance <= sword_range:
				velocity.x = 0.0
				_set_state(State.OBSERVE, 0.35)
			else:
				var direction: float = 1.0 if to_player > 0.0 else -1.0
				velocity.x = direction * walk_speed
				_apply_facing(direction)
		State.OBSERVE:
			velocity.x = 0.0
			if _player != null:
				_apply_facing(to_player)
			if _state_timer <= 0.0:
				_decide_next(distance)
		State.PREPARE:
			velocity.x = 0.0
			if _player != null:
				_apply_facing(to_player)
			# Telegraph colour + pose per attack. White = triple slash,
			# red/violet blazing eyes = lasers, orange open mouth =
			# fire breath, pale green + tail raised = tail swipe,
			# violet = summon.
			if _attack_kind == ATTACK_LASERS:
				visual.modulate = Color(1.4, 0.4, 1.0, 1)
			elif _attack_kind == ATTACK_FIRE:
				visual.modulate = Color(1.6, 0.7, 0.25, 1)
			elif _attack_kind == ATTACK_TAIL:
				visual.modulate = Color(0.9, 1.6, 0.9, 1)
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
			elif _attack_kind == ATTACK_TAIL:
				# One wide sweep, active 0.2s.
				if not _attack_fired:
					_attack_fired = true
					_fire_tail_swipe()
				if _slash_timer > 0.0:
					_slash_timer -= delta
					if _slash_timer <= 0.0:
						attack_area.set_deferred("monitoring", false)
						attack_visual.visible = false
				if _attack_elapsed >= 0.45:
					_end_attack()
			elif _attack_kind == ATTACK_LASERS or _attack_kind == ATTACK_FIRE or _attack_kind == ATTACK_SUMMON:
				if not _attack_fired:
					_attack_fired = true
					if _attack_kind == ATTACK_LASERS:
						_fire_lasers()
					elif _attack_kind == ATTACK_FIRE:
						_fire_breath()
					else:
						_fire_summon()
				if _attack_elapsed >= 0.3:
					_end_attack()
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
	# Far away: ranged only (lasers, fire breath inside 450px).
	# Close: slash + tail + a few lasers; fire breath joins in phase 2.
	# Summon is not in the mix - it is queued once at HP 12.
	if distance > 220.0:
		if distance > 450.0:
			return {"triple": 0.0, "tail": 0.0, "lasers": 1.0, "fire": 0.0}
		return {"triple": 0.0, "tail": 0.0, "lasers": 0.6, "fire": 0.4}
	if attack_phase == 1:
		return {"triple": 0.6, "tail": 0.25, "lasers": 0.15, "fire": 0.0}
	return {"triple": 0.4, "tail": 0.25, "lasers": 0.15, "fire": 0.2}

func _roll_attack(weights: Dictionary) -> int:
	var total: float = float(weights["triple"]) + float(weights["tail"]) + float(weights["lasers"]) + float(weights["fire"])
	var roll: float = randf() * total
	if roll < float(weights["triple"]):
		return ATTACK_TRIPLE
	roll -= float(weights["triple"])
	if roll < float(weights["tail"]):
		return ATTACK_TAIL
	roll -= float(weights["tail"])
	if roll < float(weights["lasers"]):
		return ATTACK_LASERS
	return ATTACK_FIRE

func _decide_next(distance: float) -> void:
	if _player == null:
		_set_state(State.IDLE, 0.0)
		return
	if _summon_pending:
		_summon_pending = false
		_prepare_attack(ATTACK_SUMMON)
		return
	var weights: Dictionary = attack_weights(phase, distance)
	# Too far to walk to in one approach (a ranged attack covers it):
	# walk instead.
	if distance > 600.0:
		_set_state(State.APPROACH, 0.0)
		return
	var melee: float = float(weights["triple"]) + float(weights["tail"])
	if distance > sword_range + 15.0 and melee <= 0.0:
		# Out of melee reach and the mix is all ranged: fire away.
		_prepare_attack(_roll_attack(weights))
		return
	if distance > sword_range + 15.0:
		_set_state(State.APPROACH, 0.0)
		return
	_prepare_attack(_roll_attack(weights))

func _prepare_attack(kind: int) -> void:
	_attack_kind = kind
	_attack_data = ATTACKS[kind]
	# The tail swipe uses the wide sweep shape; every other attack uses
	# the narrow slash shape. Swapped here, at telegraph start (inside
	# _physics_process, never mid-flush), so the physics server never
	# sees a shape change during a hit callback.
	if _tail_shape != null and _slash_shape != null and attack_shape != null:
		attack_shape.shape = _tail_shape if kind == ATTACK_TAIL else _slash_shape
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
	_set_state(State.ATTACK, 0.0)

func _set_projectile_tint(proj: Area2D, color: Color) -> void:
	# projectile.gd may expose a `tint` export (set BEFORE add_child).
	# Guarded: the colours are also baked into the textures, so the
	# projectiles read correctly with or without it.
	for prop in proj.get_property_list():
		if String(prop["name"]) == "tint":
			proj.set("tint", color)
			return

func _fire_lasers() -> void:
	var direction: float = 1.0
	if _player != null:
		direction = 1.0 if _player.global_position.x > global_position.x else -1.0
	last_projectiles.clear()
	for h in LASER_HEIGHTS:
		var laser: Area2D = LASER_SCENE.instantiate()
		laser.global_position = global_position + Vector2(40.0 * direction, float(h))
		laser.direction = direction
		laser.speed = LASER_SPEED
		laser.damage = 1
		laser.range = LASER_RANGE
		_set_projectile_tint(laser, Color(1.0, 0.25, 0.6, 1.0))
		get_parent().add_child(laser)
		last_projectiles.append(laser)
		last_wave = laser
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_bow_twang"):
		sfx.play_bow_twang()
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst"):
		fx.burst(global_position + Vector2(40.0 * direction, -64), Color(1.0, 0.3, 0.6, 1), 12, 220.0)

func _fire_breath() -> void:
	var direction: float = 1.0
	if _player != null:
		direction = 1.0 if _player.global_position.x > global_position.x else -1.0
	last_projectiles.clear()
	for h in FIRE_HEIGHTS:
		var fireball: Area2D = FIREBALL_SCENE.instantiate()
		fireball.global_position = global_position + Vector2(44.0 * direction, float(h))
		fireball.direction = direction
		fireball.speed = FIRE_SPEED
		fireball.damage = 1
		fireball.range = FIRE_RANGE
		_set_projectile_tint(fireball, Color(1.0, 0.55, 0.15, 1.0))
		get_parent().add_child(fireball)
		last_projectiles.append(fireball)
		last_wave = fireball
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_swing"):
		sfx.play_swing()
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst"):
		fx.burst(global_position + Vector2(44.0 * direction, -48), Color(1.0, 0.55, 0.15, 1), 14, 220.0)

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

func _fire_tail_swipe() -> void:
	# One wide sweep: the tail covers 20..140px in front of the boss
	# (the 120px sweep shape centred on the table reach of 80, swapped
	# in by _prepare_attack) and -68..-28 high, so a jumping player
	# clears it. No sword visual: the tail-sweep pose is the tell.
	_hit_bodies.clear()
	var direction: float = 1.0
	if _player != null:
		direction = 1.0 if _player.global_position.x > global_position.x else -1.0
	attack_area.position = Vector2(float(_attack_data["reach"]) * direction, float(_attack_data["area_y"]))
	attack_area.monitoring = true
	attack_visual.visible = false
	_slash_timer = 0.2
	visual.modulate = Color(0.9, 1.6, 0.9, 1)
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_swing"):
		sfx.play_swing()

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

func _end_attack() -> void:
	attack_area.set_deferred("monitoring", false)
	attack_visual.visible = false
	_restore_attack_shape()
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
	# Tail swipe: a much stronger shove than a normal hit.
	if _attack_kind == ATTACK_TAIL:
		var cb: CharacterBody2D = body as CharacterBody2D
		if cb != null:
			cb.velocity.x = direction * TAIL_KNOCKBACK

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
	# The beast GROWS (visual only), the screen shakes hard, and he
	# roars - every phase change must be impossible to miss.
	var new_phase: int = _phase_for_hp(health)
	if new_phase > phase:
		phase = new_phase
		_growth = GROWTH_PHASE_2 if new_phase == 2 else GROWTH_PHASE_3
		_apply_facing(1.0 if visual.scale.x >= 0.0 else -1.0)
		attack_area.set_deferred("monitoring", false)
		attack_visual.visible = false
		landing_marker.visible = false
		_restore_attack_shape()
		visual.texture = KNEEL_TEX
		visual.modulate = Color(2.2, 2.2, 2.2, 1)
		_flash_timer = 0.5
		_camera_shake(RAGE_SHAKE_STRENGTH, RAGE_SHAKE_DURATION)
		var sfx: Node = _sfx()
		if sfx != null and sfx.has_method("play_roar"):
			sfx.play_roar()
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
	_restore_attack_shape()
	visual.texture = KNEEL_TEX
	visual.position = Vector2(0, -64)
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
	# Treasure chest on the arena floor near the boss. Loaded at
	# runtime with an exists() guard: the chest scene is built by
	# another worker in parallel, and a preload would break this
	# script if the file was not there yet.
	var chest_path: String = "res://scenes/pickups/chest.tscn"
	if ResourceLoader.exists(chest_path):
		var chest_scene: PackedScene = load(chest_path)
		var chest: Node2D = chest_scene.instantiate()
		chest.global_position = Vector2(clampf(global_position.x + 70.0, ARENA_LEFT + 100.0, ARENA_RIGHT - 100.0), FLOOR_Y)
		# Deferred: _die() runs from take_damage(), which the player's
		# sword calls from a body_entered callback mid-flush, and
		# adding an Area2D (with its shape) to the tree mid-flush
		# errors in the physics server. The flags are set now so the
		# chest is visible to the fight state immediately; the node
		# itself joins the tree at idle time, before the next frame.
		chest_spawned = true
		last_chest = chest
		get_parent().call_deferred("add_child", chest)
	else:
		push_warning("Gatekeeper: chest.tscn not present yet, skipping chest spawn")
	var arena: Node = _arena()
	if arena != null and arena.has_method("notify_defeated"):
		arena.notify_defeated()

func _update_animation(delta: float) -> void:
	visual.position = Vector2(0, -64)
	if state == State.DEFEATED or state == State.KNEEL:
		visual.texture = KNEEL_TEX
		return
	if _flash_timer > 0.0 and state != State.PREPARE:
		visual.texture = HURT_TEX
	elif state == State.PREPARE:
		if _attack_kind == ATTACK_TAIL:
			visual.texture = CROUCH_TEX
		elif _attack_kind == ATTACK_LASERS:
			visual.texture = BEAM_TEX
		elif _attack_kind == ATTACK_FIRE:
			visual.texture = WINDUP_TEX
		elif _attack_kind == ATTACK_SUMMON:
			visual.texture = SUMMON_TEX
		else:
			visual.texture = WINDUP_TEX
	elif state == State.ATTACK:
		if _attack_kind == ATTACK_SUMMON:
			visual.texture = SUMMON_TEX
		elif _attack_kind == ATTACK_LASERS:
			visual.texture = BEAM_TEX
		elif _attack_kind == ATTACK_FIRE:
			visual.texture = WINDUP_TEX
		elif _attack_kind == ATTACK_TAIL:
			visual.texture = TAIL_TEX
		else:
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
