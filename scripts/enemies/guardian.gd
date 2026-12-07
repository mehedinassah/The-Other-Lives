extends CharacterBody2D
class_name Guardian

## THE GUARDIAN — Chapter 1 boss. A huge Cerberus-like hellhound with
## a segmented tail, claws, eye lasers and fire breath. Three rage
## phases (HP 66% / 33%), parryable claw/tail, cinematic intro/death.
##
## Adapted from the user prompt's reference code, fixed for this
## project (see NOTES below). Worker 1 owns this file + Guardian.tscn
## + boss_damage.gd + boss_fx.gdshader. Worker 2 owns the projectile
## scripts (laser_beam.gd, fireball.gd, jump_marker.gd, shockwave.gd);
## they are loaded dynamically with an exists() guard, so this script
## still parses and the claw/tail/phase logic still runs before
## Worker 2 lands. Worker 3 owns boss_arena.gd / threshold.tscn /
## the boss health bar (called here only through guarded methods).
##
## NOTES — prompt fixes (verified 2026-12-07, do not "fix back"):
##  * Player max HP is 5 (not 3), player damage is 1 / heavy 2.
##    max_health 200 => ~3-4 min at ~1 landed hit/s (see _DPS note).
##  * take_damage() takes FOUR args: the player's sword calls
##    body.take_damage(dmg, facing, heavy, launch). A 3-param version
##    would crash on the 4th argument.
##  * Collision layers: player AND world are layer 1 (bit value 1);
##    enemy is layer 2. So player_mask = 1, world_mask = 1 (the
##    prompt's 2/1 are wrong here). Guardian: layer 2, mask 1.
##  * Group "boss" ONLY (never "enemy": the level reset iterates
##    group "enemy" calling reset_to_spawn(), which this boss lacks).
##    The sword hits it via has_method("take_damage"), not via group.
##  * The gatekeeper sprite faces RIGHT (eye at x~70, tail to the
##    left), so art_faces_left = false. The prompt's "true" is wrong.
##  * TAIL GEOMETRY: the prompt's uniform-curl model (every segment
##    -22 deg x tail_curl) curls the tail into a tight loop whose tip
##    never drops below y -100 — it can never touch the player.
##    Simulated 2026-12-07 (8 x 26px segments, base at rear-top):
##    uniform curl 1.3 puts the tip at (-26,-163) local; the player
##    is 48px tall. Fixed with a ROOT SWING: TailSeg0 rotates
##    (rest 190 deg -> wind 230 -> slam 275) while each segment adds
##    +(4 + curl*22) deg. Simulated slam tip: (+82,-41) local —
##    in front of the boss at player torso height. tail_root_*
##    exports tune this; tail_curl_wind/slam are the per-segment curl.
##  * Camera shake goes through camera.gd's shake() (group "camera"),
##    never by tweening camera.offset (that fights camera.gd).
##    Phase zoom tweens camera.zoom and is restored to (1,1) on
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
@export var max_health := 200
@export var gold_reward := 100
@export var damage_scale := 1.0  # global multiplier for all boss damage
@export var art_faces_left := false  # gatekeeper_idle.png faces RIGHT
@export var arena_left := 45440.0
@export var arena_right := 51080.0
@export var auto_start := false
@export var base_shape_size := Vector2(56, 70)
@export var gravity := 1800.0
@export var player_mask := 1  # player is collision layer 1 (bit value 1)
@export var world_mask := 1  # world is collision layer 1 (bit value 1)
@export var health_bar_scene: PackedScene
@export var claw_range := 120.0
@export var tail_range := 120.0
@export var claw_raise_deg := -70.0  # arm rotation when winding up
@export var claw_swipe_deg := 45.0  # arm rotation at end of swipe
@export var tail_curl_wind := 1.1  # per-segment curl arched over (see NOTES)
@export var tail_curl_slam := 0.9  # per-segment curl at the slam
@export var tail_root_rest := 190.0  # TailSeg0 rotation at rest (deg)
@export var tail_root_wind := 230.0  # TailSeg0 rotation arched over (deg)
@export var tail_root_slam := 275.0  # TailSeg0 rotation at the slam (deg)

# ---------- Balance (damage values fixed by the designer) ----------
const CLAW_DAMAGE := 2
const TAIL_DAMAGE := 2
const LASER_DAMAGE := 3
const FIRE_DAMAGE := 2
const FLAME_PATCH_DAMAGE := 1
const SLAM_DAMAGE := 3
const SLAM_WAVE_DAMAGE := 2

# _DPS note (max_health = 200): the player lands ~0.7-1.2 hits/s in a
# real fight (boss moves, attacks, player dodges), avg ~1.15 dmg per
# landed hit (mostly 1, occasional heavy 2; parry staggers give 1.5x
# windows). 200 / (1.0 * 1.15) ~= 175s; 200 / (0.7 * 1.15) ~= 250s.
# Minus ~5s of invulnerable transitions => ~3-4 minutes. Retune via
# the max_health export; the fight-duration test measures it.

const PHASE_SIZE = [1.0, 1.35, 1.75]
const PHASE_SPEED = [60.0, 85.0, 110.0]
const PHASE_PAUSE = [1.5, 1.1, 0.7]
const PHASE_RAGE = [0.0, 0.55, 1.0]
const PHASE_FLOORS = [0.66, 0.33, 0.0]  # HP ratio floors for the next phase
const BEAM_TELE = [0.75, 0.6, 0.45]
const BEAM_FIRE = [0.55, 0.5, 0.45]
const SLAM_RADIUS := 110.0
const CROUCH_T := 0.45
const AIR_T := 0.55
const SLAM_ARC := 170.0
const STAGGER_TIME := 1.4
const STAGGER_DAMAGE_MULT := 1.5

# Worker 2 projectile scripts (loaded dynamically; see NOTES).
const LASER_BEAM_PATH := "res://scripts/enemies/laser_beam.gd"
const FIREBALL_PATH := "res://scripts/enemies/fireball.gd"
const JUMP_MARKER_PATH := "res://scripts/enemies/jump_marker.gd"
const SHOCKWAVE_PATH := "res://scripts/enemies/shockwave.gd"

# ---------- Nodes ----------
@onready var visual: Node2D = $Visual
@onready var body_col: CollisionShape2D = $CollisionShape2D
@onready var hurt_col: CollisionShape2D = $Visual/Hurtbox/CollisionShape2D
@onready var eye_marker: Marker2D = $Visual/Head/EyeMarker
@onready var mouth_marker: Marker2D = $Visual/Head/MouthMarker
@onready var jaw: Node2D = $Visual/Head/Jaw
@onready var eyes_glow: Sprite2D = $Visual/Head/Eyes
@onready var claw_arm: Node2D = $Visual/ClawArm
@onready var claw_hitbox: Area2D = $Visual/ClawArm/ClawHitbox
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
var _tail_segments: Array[Node2D] = []
var _tail_curl := 0.0
var _tail_sway := 1.0
var _tail_root := 190.0
var _tail_hitbox: Area2D
var _fx: ShaderMaterial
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
	body_col.shape = body_col.shape.duplicate()
	hurt_col.shape = hurt_col.shape.duplicate()
	_fx = visual.material as ShaderMaterial
	_collect_tail($Visual/TailSeg0)
	_make_textures()
	_tail_hitbox = _tail_segments.back().get_node("TailHitbox")
	_tail_hitbox.monitoring = false
	claw_hitbox.monitoring = false
	_tail_root = tail_root_rest
	_apply_size(1.0)
	_set_rage(0.0)
	if auto_start:
		start_fight()

func _collect_tail(root: Node2D) -> void:
	var cur: Node2D = root
	while cur != null:
		_tail_segments.append(cur)
		var nxt: Node2D = null
		for c in cur.get_children():
			if c is Node2D and String(c.name).begins_with("TailSeg"):
				nxt = c
				break
		cur = nxt

# ======================= Procedural temp art =======================
# TODO(artist): replace the generated textures + gatekeeper_idle.png
# Body with final pixel art. Every generated texture is built here in
# code (no new image files, .ctex count unchanged). The scene only
# carries the node tree; the textures below are placeholders.
func _make_textures() -> void:
	_dot_tex = _radial_tex(16, 16, Color(1, 1, 1, 1), Color(1, 1, 1, 0))
	# Body keeps the gatekeeper_idle.png texture from the scene.
	# Eyes: additive glow dot.
	eyes_glow.texture = _radial_tex(20, 20, Color(1, 0.65, 0.75, 1), Color(1, 0.2, 0.4, 0))
	# Tail segments: dark plate + gold spike ridge; last one a blade.
	for i in _tail_segments.size():
		var seg_sprite: Sprite2D = _tail_segments[i].get_node_or_null("Sprite") as Sprite2D
		if seg_sprite == null:
			continue
		if i == _tail_segments.size() - 1:
			seg_sprite.texture = _tail_spike_tex()
		else:
			seg_sprite.texture = _tail_seg_tex()
	# Claw arm + jaw: dark shapes with pale claws / teeth.
	($Visual/ClawArm/ClawSprite as Sprite2D).texture = _claw_tex()
	($Visual/Head/Jaw/JawSprite as Sprite2D).texture = _jaw_tex()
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

func _fill_tri(img: Image, a: Vector2i, b: Vector2i, c: Vector2i, col: Color) -> void:
	var min_x := mini(a.x, mini(b.x, c.x))
	var max_x := maxi(a.x, maxi(b.x, c.x))
	var min_y := mini(a.y, mini(b.y, c.y))
	var max_y := maxi(a.y, maxi(b.y, c.y))
	var d := float((b.y - c.y) * (a.x - c.x) + (c.x - b.x) * (a.y - c.y))
	if absf(d) < 0.001:
		return
	for y in range(min_y, max_y + 1):
		for x in range(min_x, max_x + 1):
			var w0 := float((b.y - c.y) * (x - c.x) + (c.x - b.x) * (y - c.y)) / d
			var w1 := float((c.y - a.y) * (x - c.x) + (a.x - c.x) * (y - c.y)) / d
			if w0 >= 0.0 and w1 >= 0.0 and 1.0 - w0 - w1 >= 0.0:
				img.set_pixel(x, y, col)

func _tail_seg_tex() -> ImageTexture:
	var img := Image.create(26, 12, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(0, 3, 26, 7), Color(0.10, 0.08, 0.19, 1))
	img.fill_rect(Rect2i(0, 3, 26, 2), Color(0.23, 0.16, 0.33, 1))
	_fill_tri(img, Vector2i(10, 3), Vector2i(16, 3), Vector2i(13, 0), Color(0.85, 0.65, 0.2, 1))
	img.fill_rect(Rect2i(0, 9, 26, 1), Color(0.05, 0.04, 0.10, 1))
	return ImageTexture.create_from_image(img)

func _tail_spike_tex() -> ImageTexture:
	var img := Image.create(30, 14, false, Image.FORMAT_RGBA8)
	_fill_tri(img, Vector2i(0, 3), Vector2i(0, 11), Vector2i(29, 7), Color(0.85, 0.85, 0.95, 1))
	_fill_tri(img, Vector2i(0, 5), Vector2i(0, 9), Vector2i(29, 7), Color(1, 1, 1, 1))
	img.fill_rect(Rect2i(0, 5, 4, 4), Color(0.10, 0.08, 0.19, 1))
	return ImageTexture.create_from_image(img)

func _claw_tex() -> ImageTexture:
	var img := Image.create(48, 24, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(14, 8, 34, 9), Color(0.10, 0.08, 0.19, 1))
	img.fill_rect(Rect2i(14, 8, 34, 3), Color(0.23, 0.16, 0.33, 1))
	_fill_tri(img, Vector2i(16, 8), Vector2i(16, 12), Vector2i(0, 6), Color(0.9, 0.9, 0.95, 1))
	_fill_tri(img, Vector2i(16, 12), Vector2i(16, 16), Vector2i(0, 14), Color(0.9, 0.9, 0.95, 1))
	_fill_tri(img, Vector2i(16, 16), Vector2i(16, 20), Vector2i(2, 22), Color(0.85, 0.85, 0.9, 1))
	return ImageTexture.create_from_image(img)

func _jaw_tex() -> ImageTexture:
	var img := Image.create(30, 14, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(0, 2, 30, 10), Color(0.08, 0.06, 0.16, 1))
	img.fill_rect(Rect2i(0, 2, 30, 2), Color(0.2, 0.14, 0.3, 1))
	_fill_tri(img, Vector2i(6, 2), Vector2i(10, 2), Vector2i(8, 6), Color(0.95, 0.95, 1, 1))
	_fill_tri(img, Vector2i(16, 2), Vector2i(20, 2), Vector2i(18, 6), Color(0.95, 0.95, 1, 1))
	_fill_tri(img, Vector2i(24, 2), Vector2i(28, 2), Vector2i(26, 6), Color(0.95, 0.95, 1, 1))
	return ImageTexture.create_from_image(img)

# ======================= Per-frame =======================
func _process(delta: float) -> void:
	_t += delta
	# Visual scale + flip + squash. Art faces right: facing 1 keeps
	# the sprite as drawn, facing -1 mirrors it.
	var sx := (facing if not art_faces_left else -facing) * size_mult * _squash.x
	visual.scale = Vector2(sx, size_mult * _squash.y)
	# Breathing (1.5px bob).
	if state != State.DEAD:
		visual.position.y = round(sin(_t * 1.6) * 1.5 * size_mult)
	# Tail: idle sway + curl + root swing (see NOTES for the geometry).
	# Segment 0 carries the root swing; the rest add the per-segment
	# curl on top. Sway is a travelling sine down the chain.
	for i in _tail_segments.size():
		var sway := sin(_t * 2.2 - i * 0.55) * deg_to_rad(7.0) * _tail_sway
		var curl_step := deg_to_rad(4.0 + _tail_curl * 22.0)
		if i == 0:
			_tail_segments[i].rotation = deg_to_rad(_tail_root) + curl_step + sway * 0.5
		else:
			_tail_segments[i].rotation = sway + curl_step
	# Eyes glow pulse.
	eyes_glow.modulate = _eye_color() * Color(1, 1, 1, clamp(_eye_energy + 0.15 * sin(_t * 4.0), 0.0, 1.0))
	shadow.scale = Vector2(size_mult, size_mult)
	if _tail_hitbox != null:
		debug_tail_tip = _tail_hitbox.global_position

func _eye_color() -> Color:
	return Color(1.0, 0.25, 0.45).lerp(Color(1.0, 0.9, 0.7), rage)

func _physics_process(delta: float) -> void:
	if is_nan(global_position.x) or is_nan(global_position.y) or is_nan(velocity.x) or is_nan(velocity.y):
		# Safety net (see the recovery after move_and_slide below):
		# never freeze on a poisoned transform; restore the last
		# known-good position and drop to the floor.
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
	if is_nan(global_position.x) or is_nan(global_position.y):
		# move_and_slide() can return NaN when the boss is left floating
		# beside the player after a slam: it was pushed up onto the
		# player's head, the player walked away, and the next slide runs
		# on that stale floor state (observed 2026-12-07: pre_pos
		# (192.2, 608.7), on_floor=true, overlapping nothing, post
		# (nan, nan)). Recover instead of freezing: restore the last
		# good position, drop to the floor, and continue the fight.
		push_warning("Guardian: move_and_slide returned NaN; recovering to last good position.")
		global_position = _pre_pos
		velocity = Vector2.ZERO
		_snap_to_floor()
	global_position.x = clamp(global_position.x, arena_left, arena_right)
	_slide_off_player()
	if not is_nan(global_position.x) and not is_nan(global_position.y):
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
	_tail_curl = 0.0
	_tail_sway = 1.0
	_tail_root = tail_root_rest
	_eye_energy = 0.3
	_squash = Vector2.ONE
	global_position = _spawn_position
	velocity = Vector2.ZERO
	_clear_hazards()
	_apply_size(1.0)
	_set_rage(0.0)
	claw_hitbox.monitoring = false
	_tail_hitbox.monitoring = false
	claw_arm.rotation = 0.0
	jaw.rotation = 0.0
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
			"claw":
				await _attack_claw()
			"tail":
				await _attack_tail()
			"laser":
				await _attack_laser()
			"fire":
				await _attack_fire()
			"slam":
				await _attack_slam()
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
	var pool := {}
	if near:
		pool = {"claw": 4, "tail": 3, "fire": 1, "laser": 1}
	else:
		pool = {"laser": 3, "fire": 3, "claw": 1, "tail": 1}
	if phase_idx >= 2:
		pool["slam"] = 4
	pool.erase(last_attack)
	var total := 0
	for k in pool:
		total += pool[k]
	var roll := randi() % total
	for k in pool:
		roll -= pool[k]
		if roll < 0:
			return k
	return "claw"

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

# ======================= Attack: CLAW =======================
func _attack_claw() -> void:
	await _approach(claw_range * size_mult, 1.6)
	if _interrupt or state == State.DEAD or state == State.DORMANT:
		return
	var swipes := 1 if phase_idx == 0 else 2
	for i in swipes:
		_face_player()
		_warn("!", Color(1.0, 0.3, 0.2))
		_flash(Color(1.0, 0.4, 0.3), 0.3)
		var wind := 0.45 - 0.08 * phase_idx
		var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(claw_arm, "rotation", deg_to_rad(claw_raise_deg), wind)
		await tw.finished
		if _interrupt or state == State.DEAD or state == State.DORMANT:
			return
		velocity.x = facing * 220.0 * size_mult  # lunge
		_hit_window(claw_hitbox, 0.16, CLAW_DAMAGE, true)  # parallel on purpose
		var tw2 := create_tween().set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw2.tween_property(claw_arm, "rotation", deg_to_rad(claw_swipe_deg), 0.10)
		await tw2.finished
		_camera_shake(3.0 * size_mult, 0.15)
		if not await _wait(0.35 - 0.05 * phase_idx):
			return
		create_tween().tween_property(claw_arm, "rotation", 0.0, 0.2)
	await _wait(0.3)

# ======================= Attack: TAIL =======================
func _attack_tail() -> void:
	await _approach(tail_range * size_mult, 1.4)
	if _interrupt or state == State.DEAD or state == State.DORMANT:
		return
	var strikes := 1 if phase_idx == 0 else 2
	for i in strikes:
		_face_player()
		_warn("!", Color(1.0, 0.3, 0.2))
		_flash(Color(1.0, 0.4, 0.3), 0.3)
		create_tween().tween_property(self, "_tail_sway", 0.0, 0.15)
		# Arch up and over: root swings up, curl tightens.
		var tw_root := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw_root.tween_property(self, "_tail_root", tail_root_wind, 0.55 - 0.1 * phase_idx)
		await _tween_curl(tail_curl_wind, 0.55 - 0.1 * phase_idx, Tween.TRANS_SINE, Tween.EASE_OUT)
		if _interrupt or state == State.DEAD or state == State.DORMANT:
			return
		_hit_window(_tail_hitbox, 0.2, TAIL_DAMAGE, true)  # parallel on purpose
		# Slam down in front: root swings forward, curl relaxes a touch.
		var tw_root2 := create_tween().set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		tw_root2.tween_property(self, "_tail_root", tail_root_slam, 0.12)
		await _tween_curl(tail_curl_slam, 0.12, Tween.TRANS_EXPO, Tween.EASE_IN)
		_camera_shake(5.0 * size_mult, 0.25)
		_burst_at(_tail_hitbox.global_position, Color(0.8, 0.7, 0.9), 14, 200.0)
		if not await _wait(0.45):
			return
	await _tween_curl(0.0, 0.35)
	var tw_root3 := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw_root3.tween_property(self, "_tail_root", tail_root_rest, 0.35)
	create_tween().tween_property(self, "_tail_sway", 1.0, 0.4)

func _tween_curl(target: float, dur: float, trans := Tween.TRANS_SINE, ease_t := Tween.EASE_IN_OUT) -> void:
	var tw := create_tween().set_trans(trans).set_ease(ease_t)
	tw.tween_property(self, "_tail_curl", target, dur)
	await tw.finished

# ======================= Attack: LASER =======================
func _attack_laser() -> void:
	_warn("!", Color(1.0, 0.2, 0.5))
	create_tween().tween_property(self, "_eye_energy", 1.0, 0.7)
	_burst_at(eye_marker.global_position, Color(1.0, 0.3, 0.5), 10, 40.0)
	if not await _wait(0.7):
		return
	for step in _laser_pattern():
		_spawn_beam(step["aim"])
		if not await _wait(step["gap"]):
			return
	await _wait(BEAM_FIRE[phase_idx] + 0.4)
	create_tween().tween_property(self, "_eye_energy", 0.3, 0.4)

func _laser_pattern() -> Array:
	match phase_idx:
		0:
			return [{"aim": "head", "gap": 1.3}, {"aim": "feet", "gap": 1.3}]
		1:
			return [{"aim": "feet", "gap": 1.0}, {"aim": "head", "gap": 1.0}, {"aim": "sweep_down", "gap": 1.6}]
		_:
			return [{"aim": "head", "gap": 0.75}, {"aim": "feet", "gap": 0.75}, {"aim": "head", "gap": 0.75}, {"aim": "fan", "gap": 1.6}]

## Aim heights above the ground. HEAD_H is ABOVE the crouched collision
## (28px tall) and INSIDE the standing one (48px tall), so crouching
## dodges a head beam and standing does not. Verified 2026-12-07.
const HEAD_H := 34.0
const FEET_H := 5.0
const HIGH_H := 100.0

func _aim_angle(height: float) -> float:
	if player == null:
		return 0.0
	var target := Vector2(player.global_position.x, global_position.y - height)
	return (target - eye_marker.global_position).angle()

func _spawn_beam(kind: String) -> void:
	var tele: float = BEAM_TELE[phase_idx]
	var fire: float = BEAM_FIRE[phase_idx]
	match kind:
		"head":
			_make_beam(func(): return _aim_angle(HEAD_H), func(): return _aim_angle(HEAD_H), tele, fire)
		"feet":
			_make_beam(func(): return _aim_angle(FEET_H), func(): return _aim_angle(FEET_H), tele, fire)
		"sweep_down":
			_make_beam(func(): return _aim_angle(HIGH_H), func(): return _aim_angle(2.0), tele + 0.15, fire + 0.25)
		"fan":
			for h in [HIGH_H, HEAD_H, FEET_H]:
				_make_beam(func(): return _aim_angle(h), func(): return _aim_angle(h), tele + 0.1, fire)

func _make_beam(aim_start: Callable, aim_end: Callable, tele: float, fire: float) -> void:
	var scr := _load_hazard_script(LASER_BEAM_PATH)
	if scr == null:
		return  # Worker 2 script not present yet; guardian logic continues
	var beam := scr.new() as Node2D
	if beam == null:
		return
	beam.set("collision_mask", world_mask | player_mask)
	beam.set("follow", eye_marker)
	beam.set("player", player)
	beam.call("setup", aim_start, aim_end, tele, fire)
	beam.connect("hit_player", func(p): _deal_damage(p, LASER_DAMAGE, false))
	get_tree().current_scene.add_child(beam)

# ======================= Attack: FIRE BREATH =======================
func _attack_fire() -> void:
	_warn("!", Color(1.0, 0.5, 0.1))
	create_tween().tween_property(jaw, "rotation", deg_to_rad(28.0), 0.4)
	_burst_at(mouth_marker.global_position, Color(1.0, 0.5, 0.1), 12, 50.0)
	if not await _wait(0.65):
		return
	var volleys: int = [4, 6, 8][phase_idx]
	var per: int = [3, 4, 5][phase_idx]
	for w in volleys:
		for i in per:
			var f := i / float(max(per - 1, 1))
			var ang := lerpf(-70.0, -8.0, f) if w % 2 == 0 else lerpf(-8.0, -70.0, f)
			_spawn_fireball(ang + randf_range(-5.0, 5.0), randf_range(300.0, 620.0))
		_camera_shake(2.0, 0.08)
		if not await _wait(0.28 - 0.04 * phase_idx):
			return
	create_tween().tween_property(jaw, "rotation", 0.0, 0.3)
	await _wait(0.5)

func _spawn_fireball(angle_deg: float, speed: float) -> void:
	var scr := _load_hazard_script(FIREBALL_PATH)
	if scr == null:
		return  # Worker 2 script not present yet; guardian logic continues
	var fb := scr.new() as Node2D
	if fb == null:
		return
	fb.set("collision_mask", player_mask)
	fb.set("velocity", Vector2(facing, 0).rotated(deg_to_rad(angle_deg) * facing) * speed)
	fb.set("ground_y", global_position.y)
	fb.set("leave_flame", phase_idx >= 1)
	fb.set("flame_damage", int(round(FLAME_PATCH_DAMAGE * damage_scale)))
	fb.connect("hit_player", func(p): _deal_damage(p, FIRE_DAMAGE, false))
	get_tree().current_scene.add_child(fb)
	fb.global_position = mouth_marker.global_position

# ======================= Attack: JUMP SLAM (phase 3) =======================
func _attack_slam() -> void:
	for i in 3:
		_face_player()
		var marker := _make_marker()
		if marker == null:
			return  # Worker 2 script not present yet; cannot aim a slam
		_warn("!", Color(1.0, 0.1, 0.1))
		create_tween().tween_property(self, "_squash", Vector2(1.12, 0.82), CROUCH_T)
		if not await _wait(CROUCH_T):
			marker.queue_free()
			return
		var start := global_position
		var end := Vector2(clampf(marker.global_position.x, arena_left, arena_right), start.y)
		_airborne = true
		velocity = Vector2.ZERO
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
	var sw := _make_shockwave()
	if sw != null:
		sw.set("origin_x", global_position.x)
		sw.set("ground_y", global_position.y)
		sw.set("player", player)
		sw.set("start_dist", SLAM_RADIUS * size_mult)
		sw.connect("hit_player", func(p): _deal_damage(p, SLAM_WAVE_DAMAGE, false))
		get_tree().current_scene.add_child(sw)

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
		var z := 1.0 - 0.1 * phase_idx  # zoom out so the bigger boss fits
		# Bound to the camera: a boss-bound tween would die with it.
		cam.create_tween().tween_property(cam, "zoom", Vector2(z, z), 1.0)
	invulnerable = false
	state = State.IDLE

func _roar(big: bool) -> void:
	create_tween().tween_property(jaw, "rotation", deg_to_rad(32.0), 0.3)
	create_tween().tween_property(self, "_eye_energy", 1.0, 0.4)
	_flash(Color.WHITE, 0.4)
	await get_tree().create_timer(0.4).timeout
	_camera_shake(12.0 if big else 6.0, 1.1)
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
	create_tween().tween_property(jaw, "rotation", 0.0, 0.3)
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
		push_warning("Guardian: chest.tscn not present, skipping chest spawn")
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
	# Worker 2's scripts. Dynamic load (not a class_name reference) so
	# this file still parses before Worker 2 lands; missing scripts
	# warn once per call site instead of breaking the boss.
	if ResourceLoader.exists(path):
		return load(path) as GDScript
	push_warning("Guardian: hazard script not present yet (Worker 2): " + path)
	return null

func _apply_size(s: float) -> void:
	size_mult = s
	var shp := body_col.shape as RectangleShape2D
	shp.size = base_shape_size * s
	body_col.position.y = -shp.size.y * 0.5
	var hshp := hurt_col.shape as RectangleShape2D
	hshp.size = base_shape_size * s
	hurt_col.position.y = -hshp.size.y * 0.5

func _set_rage(v: float) -> void:
	rage = v
	if _fx:
		_fx.set_shader_parameter("rage", v)
		_fx.set_shader_parameter("outline_color", Color(1.0, 0.45, 0.1).lerp(Color(0.9, 0.05, 0.15), v))
	embers.amount = int(lerpf(8.0, 70.0, v))
	mane.emitting = v > 0.3
	mane.amount = maxi(1, int(lerpf(0.0, 40.0, v)))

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
	var tw := create_tween().set_parallel()
	tw.tween_property(claw_arm, "rotation", 0.0, 0.2)
	tw.tween_property(jaw, "rotation", 0.0, 0.2)
	tw.tween_property(self, "_tail_curl", 0.0, 0.3)
	tw.tween_property(self, "_tail_root", tail_root_rest, 0.3)
	tw.tween_property(self, "_tail_sway", 1.0, 0.3)
	tw.tween_property(self, "_squash", Vector2.ONE, 0.2)
	tw.tween_property(self, "_eye_energy", 0.3, 0.3)

func _flash(c: Color, t: float) -> void:
	if _fx == null:
		return
	_fx.set_shader_parameter("flash_color", c)
	_fx.set_shader_parameter("flash", 0.8)
	create_tween().tween_method(func(v): _fx.set_shader_parameter("flash", v), 0.8, 0.0, t)

func _hit_flash() -> void:
	_flash(Color.WHITE, 0.08)

func _warn(txt: String, color: Color) -> void:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 40)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.z_index = 100
	get_tree().current_scene.add_child(l)
	l.global_position = global_position + Vector2(-10, -base_shape_size.y * size_mult - 60)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "global_position:y", l.global_position.y - 24, 0.5)
	tw.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)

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

func _restore_camera_zoom() -> void:
	var cam := get_viewport().get_camera_2d()
	if cam != null:
		# Bound to the CAMERA, not the boss: _die() calls this right
		# before queue_free(), and a boss-bound tween would die with it.
		cam.create_tween().tween_property(cam, "zoom", Vector2.ONE, 0.5)

func _arena() -> Node:
	return get_tree().get_first_node_in_group("boss_arena")
