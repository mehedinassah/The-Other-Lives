extends CharacterBody2D
class_name GateHound

## THE GATE HOUND — Chapter 1 boss. A massive three-headed Cerberus:
## one quadruped body with three colour-coded heads on long separate
## necks (central Devourer, crimson Howler, violet Hunter). Three rage
## phases (HP 66% / 33%), parryable bite/claw/tail, cinematic intro/death.
##
## Step 5 (this file): the three phases. The HP-floor/clamp/transition
## mechanism is unchanged; only the BEHAVIOUR per phase changes:
## phase-scaled telegraphs (telegraph_for: 0.45s in Phase I, never
## below ~0.30s in Phase III), Phase II+ attack combinations
## (_maybe_combo: claw/bite -> howl, Phase III also -> tail), and the
## phase-transition roar scales with the phase (intro 6.0, Phase II
## 13.0, Phase III 16.0 shake). The Guardian-style multi-hit
## escalation (2-swipe claw / 2-strike tail) is deliberately NOT
## added — see _maybe_combo. Armour cracks are part of the Body
## sprite; the per-phase "cracks brighten" step-up is the rage tint
## + embers/mane intensity (gate_hound_visuals.set_rage_value).
## The look lives in gate_hound_visuals.gd — this file only ever says
## WHICH head to pose and WHEN. See gate-hound-redesign-plan.md §7
## step 4 and gate-hound-design-v2.md.
##
## NOTES — prompt fixes carried over from guardian.gd (verified
## 2026-12-07, do not "fix back"):
##  * Player max HP is 5 (not 3), player damage is 1 / heavy 2.
##    max_health 67 => ~1-1.5 min at ~1 landed hit/s (see _DPS note).
##  * take_damage() takes FOUR args: the player's sword calls
##    body.take_damage(dmg, facing, heavy, launch). A 3-param version
##    would crash on the 4th argument.
##  * Collision layers: player AND world are layer 1 (bit value 1);
##    enemy is layer 2. So player_mask = 1, world_mask = 1. Gate
##    Hound: layer 2, mask 1.
##  * Group "boss" ONLY (never "enemy": the level reset iterates
##    group "enemy" calling reset_to_spawn(), which this boss lacks).
##    The sword hits it via has_method("take_damage"), not via group.
##  * The gate_hound art faces RIGHT, so art_faces_left = false.
##  * ART SCALE: the part sprites are drawn ~2x game size. The base
##    Visual scale is 0.46 (Phase 1 total height ~230px); the phase
##    multipliers 1.0x/1.35x/1.75x apply on top of it.
##  * TAIL: the tail is part of the Body sprite (static). The tail
##    attack keeps the Guardian's timing/damage, but the hitbox rides
##    on a TailTip node that tweens from its rest position at the
##    spike tip to a slam position in front of the boss. There is no
##    tail chain any more (see _attack_tail).
##  * Camera shake goes through camera.gd's shake() (group "camera"),
##    never by tweening camera.offset (that fights camera.gd).
##    Phase zoom tweens camera.zoom relative to the camera's base_zoom
##    (1.5: phases 1.5 / 1.35 / 1.2) and is restored to base_zoom on
##    death / reset_fight().
##  * The prompt's _die() never spawned the chest and never called
##    arena.notify_defeated(). Both are here, chest with the old
##    boss's ResourceLoader.exists() guard + deferred add_child
##    (take_damage runs from the sword's body_entered callback,
##    mid-physics-flush, so adding a node directly would error).

signal health_changed(current: int, maximum: int)
signal phase_changed(new_phase: int)  # 1..3
signal defeated(gold_reward: int)

enum State { DORMANT, INTRO, IDLE, CHASE, ATTACK, TRANSITION, STAGGER, DEAD }

# ---------- Exports ----------
@export var max_health := 67  # was 200; user fix 2026-12-08: 1/3 HP (200/3 ~= 66.67)
@export var gold_reward := 100
@export var damage_scale := 1.0  # global multiplier for all boss damage
@export var art_faces_left := false  # gate_hound art faces RIGHT
@export var arena_left := 45440.0
@export var arena_right := 51080.0
@export var auto_start := false
@export var base_shape_size := Vector2(200, 110)  # torso, world px at Phase 1
@export var gravity := 1800.0
@export var player_mask := 1  # player is collision layer 1 (bit value 1)
@export var world_mask := 1  # world is collision layer 1 (bit value 1)
@export var health_bar_scene: PackedScene
@export var claw_range := 120.0
@export var tail_range := 120.0
@export var claw_raise_deg := -70.0  # arm rotation when winding up
@export var claw_swipe_deg := 45.0  # arm rotation at end of swipe

# ---------- Balance (damage values fixed by the designer) ----------
# User fix 2026-12-08: every boss attack deals exactly 1 damage per hit.
const BITE_DAMAGE := 1
const CLAW_DAMAGE := 1
const HOWL_DAMAGE := 1
const TAIL_DAMAGE := 1
const SLAM_DAMAGE := 1
const SLAM_WAVE_DAMAGE := 1

# _DPS note (max_health = 67, retuned 2026-12-08 from 200): the player
# lands ~0.7-1.2 hits/s in a real fight (boss moves, attacks, player
# dodges), avg ~1.15 dmg per landed hit (mostly 1, occasional heavy 2;
# parry staggers give 1.5x windows). 67 / (1.0 * 1.15) ~= 58s;
# 67 / (0.7 * 1.15) ~= 83s. Minus ~5s of invulnerable transitions
# => ~1-1.5 minutes, ~1/3 of the old 200-HP fight. Retune via
# the max_health export; the fight-duration test measures it.

const PHASE_SIZE = [1.0, 1.35, 1.75]
# ISSUE 1 (2026-12-08): per-phase camera framing offsets (world px, added
# to the camera's follow target Y while the fight runs; see camera.gd
# boss_frame_y_offset — the level clamp still applies, so a jumping player
# can only push the camera UP, never the boss off the bottom). The phase
# zooms (1.5/1.35/1.2) alone cannot fit the head: the central head's top
# sits at ~-300 world px in Phase 3 while the camera sits at the player's
# floor y=130, so at zoom 1.2 it rendered at ~-156 screen px (measured
# baseline, head cut off above the viewport and behind the health bar).
# These offsets frame the boss instead: the camera centres 84/145/230px
# above the floor, putting the worst head top (full-size roar) at ~120
# screen px — below the health bar's frame bottom (86) with ~34px to
# spare, and inside the viewport in every phase, roars included. Set at
# fight start / phase change (BEFORE the roar, so the camera is already
# travelling when the head rises), cleared on death / reset.
const PHASE_CAM_Y_OFFSET = [-84.0, -147.0, -230.0]
const PHASE_SPEED = [60.0, 85.0, 110.0]
const PHASE_PAUSE = [1.5, 1.1, 0.7]
const PHASE_RAGE = [0.0, 0.55, 1.0]
const PHASE_FLOORS = [0.66, 0.33, 0.0]  # HP ratio floors for the next phase
const SLAM_RADIUS := 110.0
const CROUCH_T := 0.45
const AIR_T := 0.55
const SLAM_ARC := 170.0
const STAGGER_TIME := 1.4
const STAGGER_DAMAGE_MULT := 1.5

# Hazard scripts (loaded dynamically; see NOTES).
const DARK_WAVE_PATH := "res://scripts/enemies/dark_wave.gd"
const JUMP_MARKER_PATH := "res://scripts/enemies/jump_marker.gd"
const SHOCKWAVE_PATH := "res://scripts/enemies/shockwave.gd"

# The part sprites are drawn ~2x game size; the base Visual scale
# shrinks them to game size (Phase 1 total height ~230px). The phase
# multipliers apply on top of this base scale.
const BASE_VISUAL_SCALE := 0.46
# TailTip positions (Visual-local): rest is the iron spike tip on the
# Body sprite; slam is in front of the boss at player torso height.
const TAIL_TIP_REST := Vector2(160, -70)
const TAIL_TIP_SLAM := Vector2(250, -60)

# ---------- Nodes ----------
@onready var visual: Node2D = $Visual
@onready var visuals: GateHoundVisuals = $GateHoundVisuals
@onready var body_col: CollisionShape2D = $CollisionShape2D
@onready var hurt_col: CollisionShape2D = $Visual/Hurtbox/CollisionShape2D
@onready var mouth_marker: Marker2D = $Visual/LeftHead/MouthMarker
@onready var claw_arm: Node2D = $Visual/ClawArm
@onready var claw_hitbox: Area2D = $Visual/ClawArm/ClawHitbox
@onready var tail_tip: Node2D = $Visual/TailTip
@onready var embers: CPUParticles2D = $Visual/Embers
@onready var mane: CPUParticles2D = $Visual/Mane
@onready var shadow: Sprite2D = $Shadow

# ---------- State ----------
var state: State = State.DORMANT
var phase_idx := 0
var health := 0
var size_mult := 1.0
var rage := 0.0
var facing := -1  # direction toward the player: -1 left, 1 right
var invulnerable := true
var player: Node2D
var last_attack := ""
var ai_enabled := true  # test hook: park the AI loop between attacks
var attacks_run := {}  # test-visible: count per attack name
var combos_run := 0  # test-visible: Phase II+ combo follow-ups chained onto a pick
var last_combo := ""  # test-visible: follow-up attack of the last combo ("" if none)
var last_roar_shake := 0.0  # test-visible: shake strength of the last roar
var chest_spawned := false  # test-visible (gatekeeper parity)
var last_chest: Node2D = null  # test-visible
var debug_tail_tip := Vector2.ZERO  # test-visible: tail hitbox pos
var _interrupt := false
var _stagger := false
var _phase_pending := false
var _airborne := false
var _squash := Vector2.ONE
var _t := 0.0
var _step_t := 0.0
var _eye_energy := 0.3
var _tail_hitbox: Area2D
var _bar: Node
var _fight_token := 0  # bumped by reset_fight; stale AI loops exit
var _last_good_pos := Vector2.ZERO  # last finite position; NaN recovery target
var _forced_attack := ""  # test/debug hook: run this attack next
var _spawn_position := Vector2.ZERO
var _dot_tex: Texture2D

func _ready() -> void:
	health = max_health
	add_to_group("boss")
	_spawn_position = global_position
	_last_good_pos = global_position
	player = get_tree().get_first_node_in_group("player")
	if player != null:
		# See enemy.gd: never let move_and_slide() treat the player
		# body as a wall and squeeze the boss into the floor.
		add_collision_exception_with(player as CollisionObject2D)
	body_col.shape = body_col.shape.duplicate()
	hurt_col.shape = hurt_col.shape.duplicate()
	_make_dot_textures()
	_tail_hitbox = tail_tip.get_node("TailHitbox")
	_tail_hitbox.monitoring = false
	claw_hitbox.monitoring = false
	_apply_size(1.0)
	_set_rage(0.0)
	if auto_start:
		start_fight()

# ======================= Runtime-generated textures =======================
# Only the dot (particles / bursts) and the soft shadow ellipse are
# generated in code. The body and heads are real sprites (see the
# .tscn); there is no procedural body/claw/tail art any more.
func _make_dot_textures() -> void:
	_dot_tex = _radial_tex(16, 16, Color(1, 1, 1, 1), Color(1, 1, 1, 0))
	# Shadow: soft dark ellipse on the ground.
	shadow.texture = _radial_tex(96, 24, Color(0, 0, 0, 0.55), Color(0, 0, 0, 0))
	# Particles need a texture or they draw nothing.
	embers.texture = _dot_tex
	mane.texture = _dot_tex

func _radial_tex(w: int, h: int, center_col: Color, edge_col: Color) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var dx := (float(x) + 0.5) / float(w) * 2.0 - 1.0
			var dy := (float(y) + 0.5) / float(h) * 2.0 - 1.0
			var d := clampf(1.0 - sqrt(dx * dx + dy * dy), 0.0, 1.0)
			var col := center_col.lerp(edge_col, 1.0 - d)
			col.a *= d
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

# ======================= Per-frame =======================
func _process(delta: float) -> void:
	_t += delta
	# Visual scale + flip + squash. Art faces right: facing 1 keeps
	# the sprite as drawn, facing -1 mirrors it. The base visual
	# scale (0.46) shrinks the ~2x art to game size; the phase
	# multipliers apply on top of it.
	var sx := (facing if not art_faces_left else -facing) * BASE_VISUAL_SCALE * size_mult * _squash.x
	visual.scale = Vector2(sx, BASE_VISUAL_SCALE * size_mult * _squash.y)
	# Idle animation (head sway, breathing bob) lives in the visuals
	# script; it only poses heads, never decides anything.
	if state != State.DEAD:
		var pp := player.global_position if player != null else Vector2.INF
		visuals.update_idle(delta, phase_idx, pp, facing, _eye_energy)
	# The shadow is a child of the root (not Visual): scale it by hand
	# so it spans the body (~200px long at Phase 1).
	shadow.scale = Vector2(2.2 * size_mult, size_mult)
	if _tail_hitbox != null:
		debug_tail_tip = _tail_hitbox.global_position

func _physics_process(delta: float) -> void:
	if not _pos_is_sane(global_position) or not velocity.is_finite():
		# Safety net (see the recovery after move_and_slide below):
		# never freeze on a poisoned transform; restore the last
		# known-good position and drop to the floor. This runs before
		# the _airborne early-return, so recovery works even if the
		# corruption lands mid-leap; the leap arc itself never leaves
		# the sane bounds, so there are no false positives.
		push_warning("GateHound: position out of bounds (%s); recovering to last good position %s." % [str(global_position), str(_last_good_pos)])
		global_position = _last_good_pos
		velocity = Vector2.ZERO
		_snap_to_floor()
		return
	if state == State.DEAD or _airborne:
		return
	if not is_on_floor():
		velocity.y += gravity * delta
	match state:
		State.CHASE:
			_face_player()
			velocity.x = facing * PHASE_SPEED[phase_idx]
			_step_t += delta
			if _step_t > 0.5:
				_step_t = 0.0
				_camera_shake(1.5 * size_mult, 0.1)
				_burst_at(global_position, Color(0.6, 0.55, 0.7), 6, 90.0)
		_:
			velocity.x = move_toward(velocity.x, 0.0, 1400.0 * delta)
	var _pre_pos := global_position
	move_and_slide()
	if not _pos_is_sane(global_position):
		# move_and_slide() can return NaN when the boss is left floating
		# beside the player after a slam: it was pushed up onto the
		# player's head, the player walked away, and the next slide runs
		# on that stale floor state (observed 2026-12-07: pre_pos
		# (192.2, 608.7), on_floor=true, overlapping nothing, post
		# (nan, nan)). It can also return a huge FINITE position when
		# the solver shoves the boss out of the world — e.g. wedged
		# between the player and an arena wall (observed Stage 5 run
		# 11: y = 5,742,318). Recover instead of freezing: restore the
		# pre-slide position if it was sane, else the last known-good
		# one, drop to the floor, and continue the fight.
		push_warning("GateHound: move_and_slide returned out-of-bounds position %s; recovering." % str(global_position))
		global_position = _pre_pos if _pos_is_sane(_pre_pos) else _last_good_pos
		velocity = Vector2.ZERO
		_snap_to_floor()
	# Half-width-aware arena clamp (Phase 5): the old centre-based
	# clamp let the boss's BODY overlap the end walls (at Phase III
	# the half-width is 175px, so the centre could sit at arena_left
	# with the body 167px inside the portcullis/gate wall). A body
	# overlapping a wall is the fall-through trigger family (see
	# above), so the clamp keeps the whole body inside the arena,
	# exactly like the leap landing clamp (_leap_min_x/_leap_max_x).
	global_position.x = clampf(global_position.x, _leap_min_x(), _leap_max_x())
	_slide_off_player()
	# Only a real standing position is a valid recovery target: on
	# the floor (or a side platform) and inside the sane bounds. A
	# falling or mid-leap position must never poison the recovery
	# target (run 11: the old unconditional update recorded the fall
	# itself, so the net could not have recovered even if it had
	# checked for huge values).
	if is_on_floor() and _pos_is_sane(global_position):
		_last_good_pos = global_position

# If the boss ended up standing on the player (a moving
# CharacterBody2D), slide it off immediately. A boss left balancing on
# the player's head is stranded floating when the player walks away,
# and the next move_and_slide() on that stale floor state returns NaN
# (observed 2026-12-07: boss at (192.2, 608.7), on_floor=true,
# overlapping nothing, move_and_slide -> (nan, nan)). Sliding off the
# side puts the boss beside the player so it falls cleanly to the
# real floor instead.
func _slide_off_player() -> void:
	if player == null or not is_on_floor():
		return
	var n := get_slide_collision_count()
	for i in n:
		var col := get_slide_collision(i)
		if col.get_collider() == player and col.get_normal().y < -0.7:
			var dx := global_position.x - player.global_position.x
			var dir := 1.0 if dx >= 0.0 else -1.0
			var clear := base_shape_size.x * size_mult * 0.5 + 20.0
			global_position.x = player.global_position.x + dir * clear
			# Phase 5: never slide the boss's body into an end wall —
			# a wall overlap + move_and_slide is the fall-through
			# trigger family (Stage 5 run 11). The half-width-aware
			# leap bounds keep the whole body inside the arena.
			global_position.x = clampf(global_position.x, _leap_min_x(), _leap_max_x())
			velocity.y = 0.0
			return

# ======================= Fight flow =======================
func activate() -> void:
	# Alias for the arena (boss_arena.gd calls activate()).
	if state == State.DORMANT:
		start_fight()

func start_fight() -> void:
	if state != State.DORMANT:
		return
	var token := _fight_token
	state = State.INTRO
	_set_boss_cam_offset(phase_idx)  # ISSUE 1: frame the boss before the roar
	if health_bar_scene:
		_bar = health_bar_scene.instantiate()
		get_tree().current_scene.add_child(_bar)
		if _bar.has_method("setup"):
			_bar.setup(self)
	await _roar(false)
	if token != _fight_token or state != State.INTRO:
		return  # reset_fight() ran during the intro
	if _bar != null and _bar.has_method("play_intro"):
		_bar.play_intro()
	await get_tree().create_timer(1.2).timeout
	if token != _fight_token or state != State.INTRO:
		return  # reset_fight() ran during the intro
	invulnerable = false
	_ai_loop()

func reset_fight() -> void:
	# The arena calls this when the player respawns at Checkpoint 3:
	# the fight starts over from scratch. Also restores the camera
	# zoom and the time scale (a reset can land mid-death slow-mo).
	_fight_token += 1
	Engine.time_scale = 1.0
	health = max_health
	phase_idx = 0
	size_mult = 1.0
	rage = 0.0
	state = State.DORMANT
	invulnerable = true
	_phase_pending = false
	_interrupt = false
	_stagger = false
	_airborne = false
	_forced_attack = ""
	last_attack = ""
	ai_enabled = true
	_eye_energy = 0.3
	_squash = Vector2.ONE
	global_position = _spawn_position
	_last_good_pos = _spawn_position
	velocity = Vector2.ZERO
	_clear_hazards()
	_apply_size(1.0)
	_set_rage(0.0)
	claw_hitbox.monitoring = false
	_tail_hitbox.monitoring = false
	visuals.reset_limbs()
	tail_tip.position = TAIL_TIP_REST
	claw_arm.rotation = 0.0
	visual.modulate = Color(1, 1, 1, 1)
	visual.visible = true
	if _bar != null and is_instance_valid(_bar):
		_bar.queue_free()
		_bar = null
	_restore_camera_zoom()
	health_changed.emit(health, max_health)

# Test/debug hook: run this attack next (skips the inter-attack pause).
func force_attack(attack_name: String) -> void:
	_forced_attack = attack_name

func _ai_loop() -> void:
	var token := _fight_token
	while state != State.DEAD and state != State.DORMANT:
		if token != _fight_token:
			return
		if _phase_pending:
			await _phase_transition()
			if token != _fight_token or state == State.DEAD or state == State.DORMANT:
				return
		# Parked by tests (ai_enabled = false) between attacks; phase
		# transitions above still run while parked.
		state = State.IDLE
		while not ai_enabled and state != State.DEAD and state != State.DORMANT and token == _fight_token:
			if _phase_pending:
				break  # exit the park so the transition below can run
			await get_tree().create_timer(0.2).timeout
		if token != _fight_token or state == State.DEAD or state == State.DORMANT:
			return
		# Short pause, pacing toward the player if far away.
		var far := player != null and absf(player.global_position.x - global_position.x) > 180.0 * size_mult
		if _forced_attack == "":
			state = State.CHASE if far else State.IDLE
			await get_tree().create_timer(PHASE_PAUSE[phase_idx]).timeout
			if token != _fight_token or state == State.DEAD or state == State.DORMANT:
				return
			if not ai_enabled:
				continue  # parked while pausing: re-park, do not attack
		else:
			state = State.IDLE
		var attack := _pick_attack()
		last_attack = attack
		attacks_run[attack] = int(attacks_run.get(attack, 0)) + 1
		state = State.ATTACK
		_interrupt = false
		_face_player()
		match attack:
			"bite":
				await _attack_bite()
			"claw":
				await _attack_claw()
			"howl":
				await _attack_howl()
			"triple":
				await _attack_triple()
			"tail":
				await _attack_tail()
			"leap":
				await _attack_leap()
		if token != _fight_token or state == State.DEAD or state == State.DORMANT:
			return
		# Phase II+ combinations (Step 5): sometimes chain a second
		# attack onto the SAME pick — no extra pause, no second pick
		# counted. Runs before _reset_limbs() so a parried follow-up
		# still staggers via the _stagger check below.
		await _maybe_combo(attack)
		if token != _fight_token or state == State.DEAD or state == State.DORMANT:
			return
		_reset_limbs()
		if _stagger and state != State.DEAD and state != State.DORMANT:
			await _do_stagger()

func _pick_attack() -> String:
	if _forced_attack != "":
		var forced := _forced_attack
		_forced_attack = ""
		return forced
	var dist := 9999.0
	if player != null:
		dist = absf(player.global_position.x - global_position.x)
	var near := dist < 220.0 * size_mult
	# Attack pools per phase (redesign plan §6): Phase I is the
	# central head only (bite + claw); Phase II adds the Howl wave
	# and the Tail sweep; Phase III adds the Triple Assault and the
	# Leap finisher. Close range favours bite/claw/tail, far range
	# favours the Howl wave; triple and leap are phase-gated. The
	# pools are FIXED (Step 5) — the phase differences beyond the
	# pools are the combinations (_maybe_combo), the feints
	# (_telegraph) and the phase-scaled telegraphs (telegraph_for).
	var pool := {}
	match phase_idx:
		0:
			pool = {"bite": 4, "claw": 3} if near else {"bite": 2, "claw": 2}
		1:
			pool = {"bite": 3, "claw": 3, "tail": 2, "howl": 1} if near else {"howl": 3, "bite": 1, "claw": 1, "tail": 1}
		_:
			pool = {"bite": 3, "claw": 3, "tail": 2, "triple": 2, "leap": 2, "howl": 1} if near else {"howl": 3, "triple": 2, "leap": 2, "bite": 1, "claw": 1, "tail": 1}
	pool.erase(last_attack)
	# The no-repeat rule also bans the combo follow-up of the
	# previous pick (last_combo): without this, a "bite -> combo
	# howl -> bite" line would put two bites back-to-back in the pick
	# sequence. The ban lasts exactly one pick: it is cleared below
	# once the next pick is chosen.
	if last_combo != "":
		pool.erase(last_combo)
	var total := 0
	for k in pool:
		total += pool[k]
	var roll := randi() % total
	var chosen := "bite"
	for k in pool:
		roll -= pool[k]
		if roll < 0:
			chosen = k
			break
	last_combo = ""
	return chosen

# Phase-scaled telegraphs (Step 5). Phase I is slow and readable
# (0.45s) so the player learns each attack; Phase III is fastest —
# but NEVER below ~0.30s, so every attack stays readable and
# counterable. The attack functions read their telegraph from here,
# so the values are the single source of truth (and testable).
func telegraph_for(attack: String) -> float:
	match attack:
		"bite":
			return 0.45 - 0.05 * phase_idx  # 0.45 / 0.40 / 0.35
		"howl":
			return 0.45 - 0.05 * phase_idx  # 0.45 / 0.40 / 0.35
		"claw":
			return maxf(0.30, 0.45 - 0.08 * phase_idx)  # 0.45 / 0.37 / 0.30
		"tail":
			return 0.55 - 0.10 * phase_idx  # 0.55 / 0.45 / 0.35
		_:
			return 0.45

# Phase II+ attack combinations (Step 5). After a Claw Slam or a
# Central Bite, the boss sometimes chains a second attack onto the
# SAME pick (no extra pause, no second pick counted, and the
# follow-up is never the just-used attack):
#   Phase II:  Howl wave after claw/bite (35%).
#   Phase III: Howl wave (30%) or Tail sweep (20%) after claw/bite;
#              Howl wave after a tail sweep (25%).
# The follow-up has its own full telegraph (see telegraph_for), so
# it stays readable; a parried follow-up still staggers (the AI loop
# checks _stagger after the combo). Triple Assault and the Leap
# finisher never combo — they are already multi-part attacks.
# DECISION (Step 5): the Guardian-style multi-hit escalation (a
# 2-swipe Claw Slam / 2-strike Tail sweep in later phases) is NOT
# added. Step 4 deliberately replaced it with a single slam whose
# ground shockwaves carry the threat; a second swipe would double-dip
# with the shockwaves and muddy readability. The phase differences
# come from the wider pools + these combinations + feints + shorter
# pauses + faster telegraphs, and the Triple Assault is already the
# multi-hit choreography in Phase III.
func _maybe_combo(attack: String) -> void:
	if _interrupt or _stagger or state == State.DEAD or state == State.DORMANT:
		return
	if phase_idx == 0:
		return
	var follow := ""
	var roll := randf()
	if phase_idx == 1:
		if attack in ["claw", "bite"] and roll < 0.35:
			follow = "howl"
	else:
		if attack in ["claw", "bite"]:
			if roll < 0.30:
				follow = "howl"
			elif roll < 0.50:
				follow = "tail"
		elif attack == "tail" and roll < 0.25:
			follow = "howl"
	if follow == "":
		return
	combos_run += 1
	last_combo = follow
	# NOTE: last_attack is deliberately NOT overwritten here — it
	# stays the pick, so _pick_attack can ban BOTH the pick and the
	# combo follow-up from the next pick (see _pick_attack).
	_face_player()
	if follow == "howl":
		await _howl_subattack()
	elif follow == "tail":
		await _attack_tail()

# Telegraph one head, with a Phase II+ visual feint on a different
# head first (see visuals.feint_head): the decoy raises briefly and
# fades while the real head stays raised, brighter and longer. The
# feint is visual only — the AI has already picked the real head.
func _telegraph(which: String) -> void:
	if phase_idx >= 1:
		var decoys: Array[String] = ["central", "left", "right"]
		decoys.erase(which)
		visuals.feint_head(decoys[randi() % decoys.size()])
	visuals.telegraph_head(which)

func _wait(sec: float) -> bool:
	await get_tree().create_timer(sec).timeout
	return not _interrupt and state != State.DEAD and state != State.DORMANT

func _approach(range_px: float, timeout: float) -> void:
	var t := 0.0
	state = State.CHASE
	while t < timeout and player != null and absf(player.global_position.x - global_position.x) > range_px and not _interrupt and state != State.DORMANT and state != State.DEAD:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
	if state != State.DORMANT and state != State.DEAD:
		state = State.ATTACK

# ======================= Attack: CENTRAL BITE =======================
# The Devourer's signature. Telegraph (0.45s): the central head pulls
# back, glows, "!" appears. Active: the head lunges forward and the
# bite hitbox (the claw hitbox zone, in front of the boss at torso
# height — a head-height hitbox could never reach a grounded player)
# is live for 0.15s. Recover: the head returns. Parryable: a parry
# staggers the boss 1.4s with 1.5x damage (via _deal_damage).
func _attack_bite() -> void:
	if not await _bite_subattack("central", telegraph_for("bite")):
		return
	await _wait(0.3)

# One head-bite: telegraph -> lunge -> 0.15s hit window -> recover.
# Shared by the standalone Central Bite and the Triple Assault's
# first two sub-attacks (right head bites low, central head bites
# high — "low/high" is which head strikes, the hitbox zone is the
# same torso-height zone in front of the boss). Returns false if the
# bite was parried or the fight ended mid-way.
func _bite_subattack(which: String, tele: float) -> bool:
	await _approach(claw_range * size_mult, 1.6)
	if _interrupt or state == State.DEAD or state == State.DORMANT:
		return false
	_face_player()
	_telegraph(which)
	_flash(Color(1.0, 0.4, 0.3), 0.3)
	if not await _wait(tele):
		return false
	velocity.x = facing * 200.0 * size_mult  # short lunge with the bite
	visuals.strike_head(which)
	_hit_window(claw_hitbox, 0.15, BITE_DAMAGE, true)  # parallel on purpose
	_camera_shake(3.0 * size_mult, 0.15)
	if not await _wait(0.3):
		return false
	visuals.recover_head(which)
	return true

# ======================= Attack: CLAW SLAM =======================
# Re-skinned old Claw: one heavy slam per pick (the old 2-swipe
# escalation in later phases is gone — the ground impact carries the
# threat now). Telegraph: the central head raises, the foreleg lifts
# and the body leans back, and a red danger zone fills on the ground
# under the claw. Active: the claw strikes the ground, the hitbox is
# live 0.16s, and two jumpable ground shockwaves rush out from the
# impact. Recover: the claw returns. Parryable -> stagger 1.4s, 1.5x.
func _attack_claw() -> void:
	await _approach(claw_range * size_mult, 1.6)
	if _interrupt or state == State.DEAD or state == State.DORMANT:
		return
	_face_player()
	_telegraph("central")
	_flash(Color(1.0, 0.4, 0.3), 0.3)
	visuals.claw_raise()
	var wind := telegraph_for("claw")
	var impact_x := global_position.x + facing * 130.0 * size_mult
	_make_danger_zone(impact_x, 100.0 * size_mult, wind)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(claw_arm, "rotation", deg_to_rad(claw_raise_deg), wind)
	await tw.finished
	if _interrupt or state == State.DEAD or state == State.DORMANT:
		return
	velocity.x = facing * 220.0 * size_mult  # lunge
	visuals.strike_head("central")
	visuals.claw_slam()
	_hit_window(claw_hitbox, 0.16, CLAW_DAMAGE, true)  # parallel on purpose
	var tw2 := create_tween().set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	tw2.tween_property(claw_arm, "rotation", deg_to_rad(claw_swipe_deg), 0.10)
	await tw2.finished
	_camera_shake(3.0 * size_mult, 0.15)
	_burst_at(Vector2(impact_x, global_position.y), Color(0.8, 0.7, 0.9), 14, 200.0)
	_spawn_shockwaves(impact_x, CLAW_DAMAGE, 40.0)
	if not await _wait(0.35 - 0.05 * phase_idx):
		return
	create_tween().tween_property(claw_arm, "rotation", 0.0, 0.2)
	await _wait(0.3)

# A red ground danger zone that fills over `duration` and frees
# itself just after (jump_marker.gd with no player to follow, so it
# stays where it was put). Used by the Claw Slam impact point.
func _make_danger_zone(x: float, radius: float, duration: float) -> Node2D:
	var scr := _load_hazard_script(JUMP_MARKER_PATH)
	if scr == null:
		return null
	var marker := scr.new() as Node2D
	if marker == null:
		return null
	marker.set("radius", radius)
	marker.set("duration", duration)
	marker.set("lock_time", 0.0)
	marker.set("player", null)
	get_tree().current_scene.add_child(marker)
	marker.global_position = Vector2(x, global_position.y)
	return marker

# Two jumpable ground waves rushing left/right from `origin_x`
# (shockwave.gd). Only a grounded player can be hit by them. Used by
# the Claw Slam impact and the Leap finisher landing.
func _spawn_shockwaves(origin_x: float, damage: int, start_dist: float) -> void:
	var sw := _make_shockwave()
	if sw == null:
		return
	sw.set("origin_x", origin_x)
	sw.set("ground_y", global_position.y)
	sw.set("player", player)
	sw.set("start_dist", start_dist)
	sw.connect("hit_player", func(p): _deal_damage(p, damage, false))
	get_tree().current_scene.add_child(sw)

# ======================= Attack: TAIL SWEEP (Phase II+) =======================
# Same timing/damage as the Guardian's tail, one sweep per pick (the
# old 2-strike escalation in later phases is gone). The tail itself
# is part of the Body sprite (static), so the hitbox rides on
# TailTip: it winds back, then whips forward and down in front of
# the boss for the 0.2s hit window, then returns to the spike tip.
# The sweep is low: a crouching player is still hit; jumping or
# dashing clears it. The central head rears for the telegraph and
# snaps forward for the sweep. Parryable -> stagger 1.4s, 1.5x.
func _attack_tail() -> void:
	await _approach(tail_range * size_mult, 1.4)
	if _interrupt or state == State.DEAD or state == State.DORMANT:
		return
	_face_player()
	_telegraph("central")
	_flash(Color(1.0, 0.4, 0.3), 0.3)
	# Wind up: the tip drags back, the head rears.
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(tail_tip, "position", TAIL_TIP_REST + Vector2(-30, -14), telegraph_for("tail"))
	await tw.finished
	if _interrupt or state == State.DEAD or state == State.DORMANT:
		return
	_hit_window(_tail_hitbox, 0.2, TAIL_DAMAGE, true)  # parallel on purpose
	# Sweep forward in front: the tip whips forward, the head snaps.
	visuals.strike_head("central")
	var tw2 := create_tween().set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	tw2.tween_property(tail_tip, "position", TAIL_TIP_SLAM, 0.12)
	await tw2.finished
	_camera_shake(5.0 * size_mult, 0.25)
	_burst_at(_tail_hitbox.global_position, Color(0.8, 0.7, 0.9), 14, 200.0)
	if not await _wait(0.45):
		return
	# Return the tip to its rest position at the spike.
	var tw3 := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw3.tween_property(tail_tip, "position", TAIL_TIP_REST, 0.35)
	await _wait(0.3)

# ======================= Attack: HOWL WAVE =======================
# The Howler's attack (replaces the old eye lasers' role: a ranged
# attack that forces jump/dodge). Telegraph (0.45s): the LEFT head
# raises, brightens (via _eye_energy, same mechanism as the old
# laser charge), the mouth glows violet and energy gathers. Active:
# a dark_wave.gd wave spawns at the left head's MouthMarker, at
# ground level, and travels horizontally toward the player (520
# px/s). The player must jump or dash through it. NOT parryable:
# blocking reduces it 80% like any normal block, but a parry-window
# block never staggers the boss (parryable=false in _deal_damage).
func _attack_howl() -> void:
	if not await _howl_subattack():
		return
	await _wait(0.3)

# One Howl wave: telegraph -> spawn the wave -> recover. Shared by
# the standalone Howl wave and the Triple Assault's final sub-attack.
# Returns false if the fight ended mid-way.
func _howl_subattack() -> bool:
	_face_player()
	_telegraph("left")
	var tele := telegraph_for("howl")
	create_tween().tween_property(self, "_eye_energy", 1.0, tele)
	_burst_at(mouth_marker.global_position, Color(0.6, 0.2, 1.0), 10, 40.0)
	if not await _wait(tele):
		return false
	visuals.strike_head("left")
	_fire_howl_wave()
	_flash(Color(0.6, 0.2, 1.0), 0.3)
	create_tween().tween_property(self, "_eye_energy", 0.3, 0.4)
	if not await _wait(0.3):
		return false
	visuals.recover_head("left")
	return true

# Spawn one dark-energy wave at the Howler's mouth (ground level so
# the wave hugs the floor the player stands on) travelling in the
# boss's facing direction. Damage is routed via hit_player so the
# boss's damage_scale applies and the wave stays NOT parryable.
func _fire_howl_wave() -> void:
	var scr := _load_hazard_script(DARK_WAVE_PATH)
	if scr == null:
		return
	var wave := scr.new() as Node2D
	if wave == null:
		return
	wave.set("direction", float(facing))
	wave.set("speed", 520.0)
	wave.set("range", 6200.0)
	wave.connect("hit_player", func(p): _deal_damage(p, HOWL_DAMAGE, false))
	get_tree().current_scene.add_child(wave)
	wave.global_position = Vector2(mouth_marker.global_position.x, global_position.y)

# ======================= Attack: TRIPLE ASSAULT (Phase III) =======================
# Choreography, NOT a new projectile. The three heads attack in a
# coordinated sequence, reusing the other attacks: (a) the RIGHT
# head (Hunter) bites low — quick telegraph, parryable, 1 dmg;
# (b) the CENTRAL head (Devourer) bites high — parryable, 1 dmg;
# (c) the LEFT head (Howler) fires a Howl wave — 1 dmg, not
# parryable. Short gap (~0.25s) between sub-attacks; each one is
# independently parryable/blockable/dodgeable as per its type, and a
# parry on either bite staggers the boss and ends the sequence. The
# whole Triple Assault counts as ONE attack pick. The heads never
# all attack simultaneously — one strikes while the others idle.
func _attack_triple() -> void:
	await _approach(claw_range * size_mult, 1.6)
	if _interrupt or state == State.DEAD or state == State.DORMANT:
		return
	if not await _bite_subattack("right", 0.35):
		return
	if not await _wait(0.25):
		return
	if not await _bite_subattack("central", 0.45):
		return
	if not await _wait(0.25):
		return
	if not await _howl_subattack():
		return
	await _wait(0.3)
	await _wait(0.3)

# ======================= Attack: LEAP FINISHER (Phase III) =======================
# Re-skinned Jump Slam: the red circle marker follows the player
# 0.4s then locks and fills, the whole body crouches and leaps in an
# arc (all three heads snap forward) and lands exactly on the
# marker — 1 dmg in the circle, 1 dmg from two jumpable ground
# shockwaves — 3 jumps in a row, then recovery. Same numbers and
# NaN safety net as the Guardian's slam.
func _attack_leap() -> void:
	for i in 3:
		_face_player()
		var marker := _make_marker()
		if marker == null:
			return  # jump_marker script not present; cannot aim a leap
		_telegraph("central")
		create_tween().tween_property(self, "_squash", Vector2(1.12, 0.82), CROUCH_T)
		if not await _wait(CROUCH_T):
			# The marker may already be gone: _die() / phase
			# transitions clear group "boss_hazard" (which the marker
			# joins), so a boss killed mid-crouch leaves a freed
			# marker behind — queue_free() on it is a script error.
			if is_instance_valid(marker):
				marker.queue_free()
			return
		var start := global_position
		var end := Vector2(_clamp_leap_x(marker.global_position.x), start.y)
		_airborne = true
		velocity = Vector2.ZERO
		# All three heads snap forward for the leap.
		visuals.strike_head("central")
		visuals.strike_head("left")
		visuals.strike_head("right")
		create_tween().tween_property(self, "_squash", Vector2(0.9, 1.15), 0.12)
		_camera_shake(3.0, 0.1)
		var tw := create_tween()
		tw.tween_method(func(t: float):
			if state != State.DEAD:
				global_position = start.lerp(end, t) + Vector2(0, -SLAM_ARC * size_mult * 4.0 * t * (1.0 - t)),
			0.0, 1.0, AIR_T)
		await tw.finished
		_airborne = false
		_land_slam()
		if not await _wait(0.55 - 0.1 * i):
			return
	await _wait(0.8)

# Leap landing clamp (Step 3 known issue, FIXED here): the landing
# tween bypasses physics, so the landing target must stay clear of
# the arena end walls by the boss's own half-width + 10px. The old
# [arena_left, arena_right] clamp was set for the 56-wide Guardian;
# at Phase 3 this body is 350px wide, so a leap aimed at the far
# left/right landed overlapping a wall and the solver shoved the
# boss 71px through the floor (Step 3 test). The arena geometry
# itself is unchanged. (Wall faces: portcullis right face 45432,
# end-wall left face 51118; arena_left/right sit just inside them,
# so this clamp is conservative by a few px on each side.)
func _leap_min_x() -> float:
	return arena_left + base_shape_size.x * size_mult * 0.5 + 10.0

func _leap_max_x() -> float:
	return arena_right - base_shape_size.x * size_mult * 0.5 - 10.0

# The arena's two side platforms (ArenaPlat1/2 in threshold.tscn:
# 200x24, tops at y=54, x 46400..46600 and 49400..49600). When the
# boss is on the main floor (y=130) its body spans y -62..130 at
# Phase 3, so a leap landing centred over a platform lets the solver
# shove the 350px-wide body UP onto the platform (y=54), where it
# gets stuck and cannot hit a grounded player (its hitboxes sit 76px
# too high, and the player's sword cannot reach up to it either).
# So when the player is on the main floor, the landing x is also
# clamped clear of both platforms (nearest edge of the exclusion
# zone). When the player is up on a platform themselves, the clamp
# is skipped so the boss can leap up there with them. The leap may
# whiff the circle when the player camps under a platform — the
# shockwaves still reach a grounded player, and the other attacks
# still work.
const PLATFORM_ZONES := [Vector2(46400, 46600), Vector2(49400, 49600)]  # (min_x, max_x)
const MAIN_FLOOR_Y := 130.0

# Out-of-world guard (Phase 5, 2026-12-09): the boss fell through the
# arena floor once (Stage 5 run 11, T13c: y = 5,742,318) and the fight
# became unwinnable. The old NaN net only catches NaN, not huge
# finite values, and _last_good_pos was overwritten every frame, so
# the recovery target was poisoned too. The arena floor is y=130
# (bottom 194) and the side platforms are y=54; nothing legitimate
# puts the boss below y=300 — the deepest solver dip observed while
# wedged against a wall is y~171, still inside the 64px floor slab.
# The bound was first set to 900 and PROVED too loose in testing:
# the boss fell through during a leap landing over a side platform
# and came to rest on a lower surface at y~899.57, inside the old
# bound, so the net fired but recovered it to that lower surface
# instead of the arena floor. 300 sits 106px below the floor bottom
# and far above any legitimate dip; the highest leap arc peaks at
# y ~ -170 in Phase III.
const OUT_OF_WORLD_Y := 300.0
const OUT_OF_WORLD_TOP_Y := -3000.0

func _pos_is_sane(p: Vector2) -> bool:
	# A position the boss may legitimately be in: finite, inside the
	# arena vertically (floor 130, platforms 54, leap arc to ~-170)
	# and not absurdly far outside it horizontally.
	return p.is_finite() and p.y < OUT_OF_WORLD_Y and p.y > OUT_OF_WORLD_TOP_Y and p.x > arena_left - 1000.0 and p.x < arena_right + 1000.0

func _clamp_leap_x(x: float) -> float:
	var clamped := clampf(x, _leap_min_x(), _leap_max_x())
	if player != null and absf(player.global_position.y - MAIN_FLOOR_Y) < 20.0:
		var half := base_shape_size.x * size_mult * 0.5 + 10.0
		for zone in PLATFORM_ZONES:
			var lo: float = zone.x - half
			var hi: float = zone.y + half
			if clamped > lo and clamped < hi:
				clamped = lo if clamped - lo < hi - clamped else hi
				clamped = clampf(clamped, _leap_min_x(), _leap_max_x())
	return clamped

func _make_marker() -> Node2D:
	var scr := _load_hazard_script(JUMP_MARKER_PATH)
	if scr == null:
		return null
	var marker := scr.new() as Node2D
	if marker == null:
		return null
	marker.set("radius", SLAM_RADIUS * size_mult)
	marker.set("duration", CROUCH_T + AIR_T)
	marker.set("lock_time", 0.4)
	marker.set("player", player)
	get_tree().current_scene.add_child(marker)
	marker.global_position = Vector2(player.global_position.x, global_position.y) if player != null else global_position
	return marker

func _land_slam() -> void:
	_squash = Vector2(1.25, 0.75)
	create_tween().tween_property(self, "_squash", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_camera_shake(12.0, 0.45)
	_burst_at(global_position, Color(0.8, 0.7, 0.9), 30, 260.0)
	var inside := player != null and absf(player.global_position.x - global_position.x) < SLAM_RADIUS * size_mult
	if inside and _player_grounded():
		_deal_damage(player, SLAM_DAMAGE, false)
	_separate_from_player()
	_snap_to_floor()
	_spawn_shockwaves(global_position.x, SLAM_WAVE_DAMAGE, SLAM_RADIUS * size_mult)

func _make_shockwave() -> Node2D:
	var scr := _load_hazard_script(SHOCKWAVE_PATH)
	if scr == null:
		return null
	return scr.new() as Node2D

func _separate_from_player() -> void:
	# The slam tween teleports the boss onto the landing marker — where
	# the player was standing. If the boss lands exactly centred on the
	# player, the next move_and_slide() resolves a perfectly symmetric
	# overlap: the separation direction is undefined and the physics
	# solver can return NaN, poisoning the boss's position and velocity
	# (observed 2026-12-07: boss pos/vel went (nan, nan) after a slam
	# that landed on a stationary player). Shove a grounded player just
	# outside the boss's footprint on landing; they already took the
	# slam damage if they were inside the circle, and a jumping player
	# never overlaps the box, so they are left alone.
	if player == null or not (player is CharacterBody2D):
		return
	if not (player as CharacterBody2D).is_on_floor():
		return
	var half_w := base_shape_size.x * size_mult * 0.5 + 20.0
	var dx := player.global_position.x - global_position.x
	if absf(dx) < half_w:
		var dir := 1.0 if dx >= 0.0 else -1.0
		player.global_position.x = global_position.x + dir * half_w

func _snap_to_floor() -> void:
	# After a slam the boss can be left floating on the player's head:
	# the solver parks it at the player's top (~48px above the floor),
	# one pixel beside them, and the next move_and_slide() on that
	# degenerate corner contact returns NaN (observed 2026-12-07:
	# pre_pos (109.9, 608.7), player 66px right, post move_and_slide
	# (nan, nan)). Raycast straight down, ignoring the player, and put
	# the feet back on the floor the boss actually landed on.
	var space := get_world_2d().direct_space_state
	if space == null:
		return
	var query := PhysicsRayQueryParameters2D.create(global_position, global_position + Vector2(0, 400.0), world_mask)
	var excl: Array[RID] = [get_rid()]
	if player != null and player is PhysicsBody2D:
		excl.append((player as PhysicsBody2D).get_rid())
	query.exclude = excl
	var hit := space.intersect_ray(query)
	if hit.has("position"):
		global_position.y = (hit["position"] as Vector2).y

func _player_grounded() -> bool:
	return (player as CharacterBody2D).is_on_floor() if player is CharacterBody2D else true

# ======================= Damage in / out =======================
func _hit_window(area: Area2D, duration: float, damage: int, parryable: bool) -> void:
	var hit := false
	area.monitoring = true
	var t := 0.0
	while t < duration and state != State.DEAD and state != State.DORMANT and not _interrupt:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if hit:
			continue
		for b in area.get_overlapping_bodies():
			if b.is_in_group("player"):
				hit = true
				_deal_damage(b, damage, parryable)
				break
	area.monitoring = false

func _deal_damage(target: Node, amount: int, parryable: bool) -> void:
	var result := BossDamage.hurt_player(target, int(round(amount * damage_scale)), global_position, parryable)
	if result == "parried" and parryable:
		_interrupt = true
		_stagger = true

# The player's sword calls take_damage(amount, from_direction, heavy,
# launch) — FOUR args. A 3-param version crashes on the 4th.
func take_damage(amount: int, from_direction: float = 0.0, heavy: bool = false, launch: bool = false) -> void:
	if invulnerable or _phase_pending or state in [State.DEAD, State.DORMANT, State.INTRO, State.TRANSITION]:
		return
	var dmg := int(round(amount * (STAGGER_DAMAGE_MULT if state == State.STAGGER else 1.0)))
	var floor_hp := int(max_health * PHASE_FLOORS[phase_idx])
	health = maxi(health - dmg, floor_hp)
	health_changed.emit(health, max_health)
	_hit_flash()
	if health <= 0:
		_die()
	elif health <= floor_hp and phase_idx < 2:
		_phase_pending = true

func _do_stagger() -> void:
	_stagger = false
	state = State.STAGGER
	velocity = Vector2.ZERO
	_flash(Color.WHITE, 0.3)
	_camera_shake(4.0, 0.2)
	await get_tree().create_timer(STAGGER_TIME).timeout
	if state == State.STAGGER:
		state = State.IDLE

# ======================= Phase transition / death =======================
func _phase_transition() -> void:
	var token := _fight_token
	_phase_pending = false
	state = State.TRANSITION
	invulnerable = true
	_clear_hazards()
	velocity = Vector2.ZERO
	phase_idx += 1
	_set_boss_cam_offset(phase_idx)  # ISSUE 1: new phase's framing, before the roar
	phase_changed.emit(phase_idx + 1)
	var arena := _arena()
	if arena != null and arena.has_method("notify_phase_change"):
		arena.notify_phase_change(phase_idx + 1)
	await _roar(true)
	if token != _fight_token:
		return
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_method(_apply_size, size_mult, PHASE_SIZE[phase_idx], 1.2)
	tw.tween_method(_set_rage, rage, PHASE_RAGE[phase_idx], 1.2)
	await tw.finished
	if token != _fight_token:
		return
	var cam := get_viewport().get_camera_2d()
	if cam != null:
		# Base-relative: camera.gd's base_zoom is 1.5 (Issue 6 size fix),
		# so phase zooms are 1.5 / 1.35 / 1.2, not absolute 1.0 / 0.9 / 0.8.
		var base := 1.0
		if "base_zoom" in cam:
			base = cam.base_zoom
		var z := base * (1.0 - 0.1 * phase_idx)  # zoom out so the bigger boss fits
		# Bound to the camera: a boss-bound tween would die with it.
		cam.create_tween().tween_property(cam, "zoom", Vector2(z, z), 1.0)
	invulnerable = false
	state = State.IDLE

func _roar(big: bool) -> void:
	visuals.roar()
	create_tween().tween_property(self, "_eye_energy", 1.0, 0.4)
	_flash(Color.WHITE, 0.4)
	await get_tree().create_timer(0.4).timeout
	# The phase transitions are the biggest roars, and Phase III's is
	# the biggest of all (Step 5): intro 6.0, Phase II 13.0, Phase III
	# 16.0. phase_idx is already the NEW phase when the transition
	# calls this (see _phase_transition).
	last_roar_shake = (10.0 + 3.0 * phase_idx) if big else 6.0
	_camera_shake(last_roar_shake, 1.1)
	# Shockwave ring / dust push (visual only: damage disabled).
	var sw := _make_shockwave()
	if sw != null:
		sw.set("origin_x", global_position.x)
		sw.set("ground_y", global_position.y)
		sw.set("player", null)
		sw.set("damage_enabled", false)
		sw.set("start_dist", 40.0)
		get_tree().current_scene.add_child(sw)
	_burst_at(mouth_marker.global_position, Color(1.0, 0.5, 0.2), 40, 320.0)
	await get_tree().create_timer(1.0).timeout
	create_tween().tween_property(self, "_eye_energy", 0.4, 0.5)

func _die() -> void:
	var token := _fight_token
	state = State.DEAD
	_interrupt = true
	_clear_hazards()
	velocity = Vector2.ZERO
	Engine.time_scale = 0.25
	_camera_shake(14.0, 1.5)
	await get_tree().create_timer(0.8, true, false, true).timeout  # real-time wait
	if token != _fight_token:
		return  # reset_fight() ran mid-death; the fight restarts instead
	Engine.time_scale = 1.0
	for i in 14:
		var p := global_position + Vector2(randf_range(-60, 60), randf_range(-140, -10)) * size_mult
		_burst_at(p, Color(1.0, randf_range(0.4, 0.9), 0.2), 18, 220.0)
		_camera_shake(5.0, 0.1)
		await get_tree().create_timer(0.1).timeout
		if token != _fight_token:
			return
	_flash(Color.WHITE, 0.6)
	var tw := create_tween()
	tw.tween_property(visual, "modulate:a", 0.0, 1.2)
	await tw.finished
	if token != _fight_token:
		return
	_restore_camera_zoom()
	defeated.emit(gold_reward)
	var arena := _arena()
	if arena != null and arena.has_method("notify_defeated"):
		arena.notify_defeated()
	_spawn_chest()
	if _bar != null and is_instance_valid(_bar):
		if _bar.has_method("fade_out"):
			_bar.fade_out()
		else:
			_bar.queue_free()
		_bar = null
	queue_free()

func _spawn_chest() -> void:
	# Treasure chest on the arena floor near the boss (same pattern as
	# the old Gatekeeper): runtime load with an exists() guard, and a
	# deferred add_child — _die() runs from take_damage(), which the
	# player's sword calls from a body_entered callback mid-flush.
	var chest_path := "res://scenes/pickups/chest.tscn"
	if not ResourceLoader.exists(chest_path):
		push_warning("GateHound: chest.tscn not present, skipping chest spawn")
		return
	var chest_scene: PackedScene = load(chest_path)
	var chest: Node2D = chest_scene.instantiate()
	chest.global_position = Vector2(clampf(global_position.x + 70.0, arena_left + 100.0, arena_right - 100.0), global_position.y)
	chest_spawned = true
	last_chest = chest
	get_parent().call_deferred("add_child", chest)

func _clear_hazards() -> void:
	for h in get_tree().get_nodes_in_group("boss_hazard"):
		h.queue_free()

# ======================= Visual helpers =======================
func _load_hazard_script(path: String) -> GDScript:
	# Hazard scripts (dark_wave, jump_marker, shockwave). Dynamic
	# load (not a class_name reference) so this file still parses if
	# one is missing; missing scripts warn instead of breaking the
	# boss.
	if ResourceLoader.exists(path):
		return load(path) as GDScript
	push_warning("GateHound: hazard script not present: " + path)
	return null

func _apply_size(s: float) -> void:
	size_mult = s
	visuals.size_mult = s
	var shp := body_col.shape as RectangleShape2D
	shp.size = base_shape_size * s
	body_col.position.y = -shp.size.y * 0.5
	# The hurtbox is a child of Visual, so its shape is in
	# Visual-local units: divide by the base visual scale so it
	# matches the body collision in world space.
	var hshp := hurt_col.shape as RectangleShape2D
	hshp.size = base_shape_size * s / BASE_VISUAL_SCALE
	hurt_col.position.y = -hshp.size.y * 0.5

func _set_rage(v: float) -> void:
	rage = v
	visuals.set_rage_value(v)

func _face_player() -> void:
	if player == null:
		return
	var d := signf(player.global_position.x - global_position.x)
	if d != 0.0:
		facing = int(d)

func _reset_limbs() -> void:
	_interrupt = false
	claw_hitbox.monitoring = false
	_tail_hitbox.monitoring = false
	_airborne = false
	visuals.reset_limbs()
	create_tween().tween_property(claw_arm, "rotation", 0.0, 0.2)
	create_tween().tween_property(tail_tip, "position", TAIL_TIP_REST, 0.3)
	create_tween().tween_property(self, "_squash", Vector2.ONE, 0.2)
	create_tween().tween_property(self, "_eye_energy", 0.3, 0.3)

func _flash(c: Color, t: float) -> void:
	visuals.flash(c, t)

func _hit_flash() -> void:
	visuals.hit_flash()

func _burst_at(pos: Vector2, color: Color, amount := 16, speed := 160.0) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = amount
	p.lifetime = 0.5
	p.explosiveness = 1.0
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, 400)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 4.0
	p.color = color
	p.texture = _dot_tex
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p.z_index = 20
	get_tree().current_scene.add_child(p)
	p.global_position = pos
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)

func _camera_shake(strength: float, duration: float) -> void:
	# camera.gd owns the offset; ask it to shake (guarded).
	var cam: Node = get_tree().get_first_node_in_group("camera")
	if cam != null and cam.has_method("shake"):
		cam.shake(strength, duration)

func _set_boss_cam_offset(phase: int) -> void:
	# ISSUE 1: frame the boss for this phase (camera.gd applies it to the
	# follow target, clamped to the level). Guarded like the base_zoom
	# reads below, so a camera without the property is left alone.
	var cam := get_viewport().get_camera_2d()
	if cam != null and "boss_frame_y_offset" in cam:
		cam.boss_frame_y_offset = PHASE_CAM_Y_OFFSET[clampi(phase, 0, 2)]

func _restore_camera_zoom() -> void:
	var cam := get_viewport().get_camera_2d()
	if cam != null:
		# Restore to the camera's base zoom (1.5), not Vector2.ONE,
		# or the Issue 6 size increase would be lost after the fight.
		var base := 1.0
		if "base_zoom" in cam:
			base = cam.base_zoom
		# Bound to the CAMERA, not the boss: _die() calls this right
		# before queue_free(), and a boss-bound tween would die with it.
		cam.create_tween().tween_property(cam, "zoom", Vector2(base, base), 0.5)
		# ISSUE 1: the fight is over, so the framing offset goes back
		# to 0 with the zoom (the camera lerps back to the player).
		if "boss_frame_y_offset" in cam:
			cam.boss_frame_y_offset = 0.0

func _arena() -> Node:
	return get_tree().get_first_node_in_group("boss_arena")
