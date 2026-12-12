extends CharacterBody2D
class_name Player

# The Other Lives - samurai player controller (upgraded 2026-12-07 from the
# user's "Godot Samurai Character Agent Prompt"). Built ON TOP of the
# existing controller: jump/double jump, sword combat, block/parry, crouch,
# Arash transformation, health/gold/checkpoints and the full level reset on
# respawn are all preserved. What changed:
#
# - Walk -> Run: hold a direction ~0.2s, walk (120) becomes run (240).
#   Phase 1 movement feel (2026-12-09): measured in-game (see
#   files/verification-publishable-feel-phase1/). Walk 90->120, run
#   190->240, accel 1400->2000, friction 1800->2600, turn 4200->5200,
#   run delay 0.25->0.20. Time-to-run 0.37s->0.30s, stop 8.5px->9.2px,
#   turn drift 6.0px->7.7px. Run 240 is the fastest speed that keeps
#   the 400px BridgeLong void unskippable: worst case (coyote +
#   double jump + air dash) reaches ~381px vs the 400px void. Run 260
#   reaches ~406px and run 280's double jump ALONE reaches 424.7px —
#   both would let a skilled player skip the bridge entirely, so the
#   speed is capped here instead of redesigning the void. Jump
#   velocity (-420) and gravity (980) are UNCHANGED: single jump
#   93.6px, double jump 187.1px, all vertical clearances preserved.
# - DASH replaces the old dodge (Shift or K). 0.18s, 420 px/s, 0.45s
#   cooldown, i-frames for the first 0.12s (no damage, replacing the old
#   dodge half-damage rule), ghost-trail afterimages, dust, squash/stretch.
#   D+Shift = dash forward, A+Shift = dash back (keeps facing the enemy).
#   Dash can cancel into attack/spin in its first 60%. Air dash allowed.
# - Light combo: attack_1 -> attack_2 -> attack_3 (the heavy finisher).
#   Input buffering: a click during an attack is queued and fires at the
#   cancel window (last ~35% of the swing). Combo window 0.45s after the
#   final active frame; expires = reset to attack_1. Small forward lunge
#   per hit (60 / 70 / 140). Hitbox is active ONLY during the active
#   frames of each swing; each enemy is hit once per swing.
# - Block (hold Right Click / L): shield materializes with a flicker,
#   movement while blocking is 30% walk speed, no run, no attack.
#   Perfect parry (hit within the first 0.18s of block_start) = 0 damage,
#   flash, hit-stop, enemy staggered 1.5s. Normal block = damage reduced
#   80% (fractional damage accumulates, so 5 blocked dmg-1 hits = 1 HP).
#   Mid-air parry: block also works in the air, 1 air parry per jump
#   (reset on landing). While air-blocking you fall slowly (clamped to
#   air_block_fall_speed) and a perfect air parry gives a small bounce
#   and restores one air jump, so you can recover after the parry.
#   take_hit(damage, from_direction) is the new entry point; the old
#   take_damage(amount, from_direction) still works (it routes here).
# - Spin attack (Shift + Left Click): 360 spinning slash, circular hitbox,
#   re-hits every 0.15s, cooldown 0.8s, cloth whips. Spin wins over a
#   normal attack while Shift is held.
# - Cape + sash: verlet cloth (secondary_motion.gd), navy #1b2a52 with an
#   orange #f0a030 edge. Sways in idle, streams out when running/dashing,
#   whips on spin. Created in code; no new art files.
# - Idle feels alive: 1px breathing bob + cloth sway with no input.
#
# Prompt numbers deliberately NOT adopted (see the report):
# - Gravity 1500: NO. Kept 980 (Godot default). Jump -420 with gravity
#   1500 only rises ~59px, which breaks the 108px platforms.
# - "No jump": NO. Chapter 1 is a platformer; jump + double jump stay.
# - Parry window 0.15s: NO. Kept the user-approved 0.18s.
# - Damage scale (attack_1 = 10, finisher = 30): NO. This game uses
#   dmg 1 per swing / dmg 2 for the heavy finisher (enemy HP 4, boss 24).
#   The finisher keeps the 3x knockback, hit-stop and shake instead.
#
# Animation frames (Batch 4 item 1, 2026-12-08): dedicated dash / spin /
# block sets now exist as real frames (assets/sprites/hero/dash_*,
# spin_*, block_*). The procedural fallbacks they replace:
#   dash_forward: was RUN frames + stretch.
#   dash_back:    was DODGE texture + stretch.
#   block_start / block_hold / block_end: was idle frame + shield
#                 materialize/flicker/dissolve tweens (tweens kept;
#                 the frames replace the idle pose, not the shield).
#   spin_attack:  was ATTACK2 frames + a 360 rotation tween. The tween
#                 is GONE now — the 4 spin frames carry the rotation.
#   attack_3:     TODO 6-7 frame overhead slam — still ATTACK2 frames +
#                 ground shockwave VFX + stronger hit-stop/shake.
#   hurt: HURT_TEX (exists). idle/walk/run/attack_1/attack_2/jump/fall/
#   crouch/dead all exist as hero frames.

@export var walk_speed: float = 120.0
@export var run_speed: float = 240.0
@export var run_delay: float = 0.20
@export var jump_velocity: float = -420.0
@export var acceleration: float = 2000.0
@export var friction: float = 2600.0
@export var attack_cooldown: float = 0.35
@export var attack_duration: float = 0.15
@export var heavy_cooldown: float = 0.6
@export var heavy_duration: float = 0.25
@export var dash_speed: float = 600.0
@export var dash_time: float = 0.20
@export var dash_cooldown: float = 0.45
@export var dash_iframes: float = 0.12
# Ledge mantle: the highest a ledge can be above Arash's feet
# and still be climbed onto (he is 48px tall).
@export var mantle_height: float = 40.0
# Drop-through: how long floor snap stays off after dropping
# through a one-way platform, so it cannot re-grab him.
@export var drop_through_time: float = 0.25
@export var spin_cooldown: float = 0.8
@export var spin_duration: float = 0.3
@export var combo_window: float = 0.45
@export var block_max_time: float = 1.0
@export var block_cooldown: float = 1.0
@export var parry_window: float = 0.18
@export var block_move_mult: float = 0.3
@export var air_parries_per_jump: int = 1
@export var air_block_fall_speed: float = 120.0
@export var air_parry_bounce: float = 200.0
@export var turn_acceleration: float = 5200.0
@export var jump_buffer_time: float = 0.12
@export var coyote_time: float = 0.1
@export var dash_buffer_time: float = 0.12
@export var max_health: int = 5

enum AttackType { HORIZONTAL, UPWARD, DOWNWARD, HEAVY }

# Hero frames, cut from the sprite sheet the user provided
# (dark navy armor, gold trim, red visor, katana on back).
# Idle / walk / run: 6 frames each. Attack 1 (horizontal): 4 frames.
# Attack 2 (overhead, used for heavy): 5 frames.
const IDLE_FRAMES: Array[Texture2D] = [
	preload("res://assets/sprites/hero/idle_1.png"),
	preload("res://assets/sprites/hero/idle_2.png"),
	preload("res://assets/sprites/hero/idle_3.png"),
	preload("res://assets/sprites/hero/idle_4.png"),
	preload("res://assets/sprites/hero/idle_5.png"),
	preload("res://assets/sprites/hero/idle_6.png"),
]
const WALK_FRAMES: Array[Texture2D] = [
	preload("res://assets/sprites/hero/walk_1.png"),
	preload("res://assets/sprites/hero/walk_2.png"),
	preload("res://assets/sprites/hero/walk_3.png"),
	preload("res://assets/sprites/hero/walk_4.png"),
	preload("res://assets/sprites/hero/walk_5.png"),
	preload("res://assets/sprites/hero/walk_6.png"),
]
const RUN_FRAMES: Array[Texture2D] = [
	preload("res://assets/sprites/hero/run_1.png"),
	preload("res://assets/sprites/hero/run_2.png"),
	preload("res://assets/sprites/hero/run_3.png"),
	preload("res://assets/sprites/hero/run_4.png"),
	preload("res://assets/sprites/hero/run_5.png"),
	preload("res://assets/sprites/hero/run_6.png"),
]
const ATTACK1_FRAMES: Array[Texture2D] = [
	preload("res://assets/sprites/hero/attack1_1.png"),
	preload("res://assets/sprites/hero/attack1_2.png"),
	preload("res://assets/sprites/hero/attack1_3.png"),
	preload("res://assets/sprites/hero/attack1_4.png"),
]
const ATTACK2_FRAMES: Array[Texture2D] = [
	preload("res://assets/sprites/hero/attack2_1.png"),
	preload("res://assets/sprites/hero/attack2_2.png"),
	preload("res://assets/sprites/hero/attack2_3.png"),
	preload("res://assets/sprites/hero/attack2_4.png"),
	preload("res://assets/sprites/hero/attack2_5.png"),
]
const JUMP_TEX: Texture2D = preload("res://assets/sprites/hero/jump.png")
const FALL_TEX: Texture2D = preload("res://assets/sprites/hero/fall.png")
const CROUCH_TEX: Texture2D = preload("res://assets/sprites/hero/crouch.png")
const DODGE_TEX: Texture2D = preload("res://assets/sprites/hero/dodge.png")
const HURT_TEX: Texture2D = preload("res://assets/sprites/hero/hurt.png")
const DEAD_TEX: Texture2D = preload("res://assets/sprites/hero/dead.png")
# Batch 4 item 1 — dash / spin / block frames. Dash forward is 3 frames
# (launch / the existing dive pose / recovery stride); dash back is 2
# (hop / slide-land); spin is 4 (blade right / up / left / low — one
# full turn); block is 3 single poses (raise / hold / parry flash).
# Arash variants live in the same folder (arash_*) and are wired through
# IdentityData (dash_forward_frames / dash_back_frames / spin_frames /
# block_*_texture), so a transformed Arash never falls back to navy.
const DASH_FORWARD_FRAMES: Array[Texture2D] = [
	preload("res://assets/sprites/hero/dash_forward_1.png"),
	preload("res://assets/sprites/hero/dodge.png"),
	preload("res://assets/sprites/hero/dash_forward_3.png"),
]
const DASH_BACK_FRAMES: Array[Texture2D] = [
	preload("res://assets/sprites/hero/dash_back_1.png"),
	preload("res://assets/sprites/hero/dash_back_2.png"),
]
const SPIN_FRAMES: Array[Texture2D] = [
	preload("res://assets/sprites/hero/spin_1.png"),
	preload("res://assets/sprites/hero/spin_2.png"),
	preload("res://assets/sprites/hero/spin_3.png"),
	preload("res://assets/sprites/hero/spin_4.png"),
]
const BLOCK_START_TEX: Texture2D = preload("res://assets/sprites/hero/block_start.png")
const BLOCK_HOLD_TEX: Texture2D = preload("res://assets/sprites/hero/block_hold.png")
const BLOCK_PARRY_TEX: Texture2D = preload("res://assets/sprites/hero/block_parry.png")
# Backwards-compatible names used by the old animation code.
const IDLE_TEX: Texture2D = preload("res://assets/sprites/hero/idle_1.png")
const WALK_A_TEX: Texture2D = preload("res://assets/sprites/hero/walk_1.png")
const WALK_B_TEX: Texture2D = preload("res://assets/sprites/hero/walk_4.png")
const ATTACK_TEX: Texture2D = preload("res://assets/sprites/hero/attack1_3.png")
# Combo data, mapped onto the existing sword system:
#   attack_1 = 1st horizontal swing, attack_2 = 2nd horizontal swing,
#   attack_3 = the heavy finisher (3rd hit). Upward/downward slashes are
#   NOT part of the combo chain (air state / W+J picks them, as before).
# Active frames are indices into the frame array actually played:
#   attack_1/attack_2 use ATTACK1_FRAMES (4 frames) -> active [1, 2]
#   attack_3 (heavy) uses ATTACK2_FRAMES (5 frames) -> active [2, 3]
const COMBO_DATA := {
	"attack_1": {"lunge": 60.0, "active": Vector2i(1, 2)},
	"attack_2": {"lunge": 70.0, "active": Vector2i(1, 2)},
	"attack_3": {"lunge": 140.0, "active": Vector2i(2, 3)},
}
const CAPE_COLOR := Color(0.106, 0.165, 0.322) # navy #1b2a52
const CAPE_EDGE_COLOR := Color(0.941, 0.627, 0.188) # orange #f0a030
const GHOST_COLOR := Color(0.3, 0.55, 1.0, 0.55)
const SecondaryMotionScript: GDScript = preload("res://scripts/player/secondary_motion.gd")

var health: int = 5
var gold: int = 0
var facing: float = 1.0
var is_blocking: bool = false
var is_dashing: bool = false
var is_spinning: bool = false
var is_crouching: bool = false
var is_dead: bool = false
var _cooldown_timer: float = 0.0
var _attack_timer: float = 0.0
var _attack_elapsed: float = 0.0
var _attack_duration_current: float = 0.0
var _attack_type: int = AttackType.HORIZONTAL
var _attack_damage: int = 1
var _attack_hit: bool = false
var _attack_queued: bool = false
var _sword_was_active: bool = false
var _combo_count: int = 0
var _combo_timer: float = 0.0
var _dash_timer: float = 0.0
var _mantle_cooldown_timer: float = 0.0
var _drop_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _dash_direction: float = 1.0
var _dash_forward: bool = true
var _ghost_timer: float = 0.0
var _spin_timer: float = 0.0
var _spin_cooldown_timer: float = 0.0
var _spin_rehit_timer: float = 0.0
var _move_hold_timer: float = 0.0
var _is_running: bool = false
var _jump_buffer_timer: float = 0.0
var _coyote_timer: float = 0.0
var _dash_buffer_timer: float = 0.0
var _invuln_timer: float = 0.0
var _flash_timer: float = 0.0
var _block_timer: float = 1.0
var _block_cooldown_timer: float = 0.0
var _was_blocking: bool = false
var _air_parries_used: int = 0
var _parry_timer: float = 0.0
var _block_start_timer: float = 0.0
var _parry_label_timer: float = 0.0
var _block_damage_accum: float = 0.0
var _anim_timer: float = 0.0
var _anim_name: String = ""
var _anim_frame: int = 0
var _land_timer: float = 0.0
var _death_timer: float = 0.0
var _jumps_used: int = 0
var _respawn_fade_timer: float = 0.0
var _was_in_air: bool = false
var _fall_velocity: float = 0.0
var _hit_bodies: Array = []
var _spawn_position: Vector2 = Vector2.ZERO
var _squash_scale: Vector2 = Vector2.ONE
var _squash_tween: Tween = null
# Stage 1 climbing (vertical traversal prototype, 2026-12-09). Minimal
# additions only: a climbing state, the nearby-Climbable list the
# Climbable areas register into, and the climb/dismount helpers.
# Physics values (walk/run/jump/gravity/dash) are untouched.
var is_climbing: bool = false
var _climbable: Climbable = null
var _nearby_climbables: Array = []
var _climb_moving: bool = false
# Stage 1 climbing: the Space key's own edge, tracked every frame.
# W and Space share the "jump" action, so a player HOLDING W to climb
# gets no is_action_just_pressed("jump") when they press Space (the
# action never transitions) — the jump-off would silently fail. The
# Space edge is the reliable signal; it is updated at the end of
# _physics_process and reset on death/respawn.
var _space_was_pressed: bool = false
# Code-created nodes (keeps the .tscn diff at zero — the Player subtree in
# player.tscn / threshold.tscn is untouched).
var _cape_anchor: Marker2D = null
var _cape: Line2D = null
var _cape_edge: Line2D = null
var _sash_anchor: Marker2D = null
var _sash: Line2D = null
var _vfx_container: Node2D = null

@onready var sprite: Sprite2D = $Visual
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var crouch_collision_shape: CollisionShape2D = $CrouchCollisionShape2D
@onready var sword_area: Area2D = $SwordArea
@onready var sword_visual: Sprite2D = $SwordArea/SwordVisual
@onready var block_visual: Sprite2D = $BlockVisual
@onready var hp_label: Label = $HpLabel
@onready var parry_label: Label = $ParryLabel
@onready var vessel_label: Label = $VesselLabel
@onready var transformation: Node = get_node_or_null("Transformation")

func _ready() -> void:
	health = max_health
	_block_timer = block_max_time
	_spawn_position = global_position
	sword_area.monitoring = false
	sword_visual.visible = false
	block_visual.visible = false
	parry_label.text = ""
	sword_area.body_entered.connect(_on_sword_body_entered)
	_update_hp_label()
	_build_secondary_nodes()

func _build_secondary_nodes() -> void:
	# Cape + sash (verlet cloth) and the VFX/ghost container, all created
	# in code so player.tscn and threshold.tscn stay untouched.
	_cape_anchor = Marker2D.new()
	_cape_anchor.name = "CapeAnchor"
	_cape_anchor.position = Vector2(-10, -42)
	add_child(_cape_anchor)
	_sash_anchor = Marker2D.new()
	_sash_anchor.name = "SashAnchor"
	_sash_anchor.position = Vector2(-4, -18)
	add_child(_sash_anchor)
	# Orange edge first (drawn behind the navy cape).
	_cape_edge = Line2D.new()
	_cape_edge.name = "CapeEdge"
	_cape_edge.top_level = true
	_cape_edge.default_color = CAPE_EDGE_COLOR
	_cape_edge.width = 8.0
	_cape_edge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_cape_edge)
	_cape = Line2D.new()
	_cape.name = "Cape"
	_cape.set_script(SecondaryMotionScript)
	_cape.top_level = true
	_cape.default_color = CAPE_COLOR
	_cape.width = 6.0
	_cape.anchor_path = _cape_anchor.get_path()
	_cape.segments = 8
	_cape.segment_length = 3.0
	_cape.edge_line = _cape_edge
	add_child(_cape)
	_sash = Line2D.new()
	_sash.name = "Sash"
	_sash.set_script(SecondaryMotionScript)
	_sash.top_level = true
	_sash.default_color = CAPE_EDGE_COLOR
	_sash.width = 4.0
	_sash.anchor_path = _sash_anchor.get_path()
	_sash.segments = 5
	_sash.segment_length = 3.0
	_sash.wind_strength = 40.0
	add_child(_sash)
	# Ghost afterimages + code-drawn slash/shockwave VFX live here.
	_vfx_container = Node2D.new()
	_vfx_container.name = "GhostContainer"
	_vfx_container.top_level = true
	add_child(_vfx_container)

func is_attacking() -> bool:
	return _attack_timer > 0.0 or is_spinning

# ---------------- Stage 1 climbing ----------------
# The Climbable areas call register/unregister on body enter/exit.
# Entry rule (the Up/jump conflict): W and Up share the "jump" action
# with Space, so the PHYSICAL key decides — W or Up while overlapping
# a Climbable starts climbing, Space always jumps. Down (crouch) while
# standing at the TOP of a Climbable starts a descent instead of
# crouching. Away from any Climbable, every key behaves as before.
func register_climbable(c: Climbable) -> void:
	if c != null and not _nearby_climbables.has(c):
		_nearby_climbables.append(c)

func unregister_climbable(c: Climbable) -> void:
	_nearby_climbables.erase(c)
	if _climbable == c:
		# Left the area mid-climb (should not happen — the player is
		# clamped inside it — but never leave a dangling reference).
		_exit_climb()

func _best_climbable() -> Climbable:
	var best: Climbable = null
	var best_d: float = 1e9
	for c in _nearby_climbables:
		if not is_instance_valid(c):
			continue
		var d: float = absf(float(c.global_position.x) - global_position.x)
		if d < best_d:
			best_d = d
			best = c
	return best

func _climb_key_pressed() -> bool:
	# The vertical keys only: W or Up arrow. Space is deliberately
	# NOT here — Space always jumps, even next to a ladder.
	return Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)

func _start_climb(c: Climbable) -> void:
	is_climbing = true
	_climbable = c
	_climb_moving = false
	is_dashing = false
	is_spinning = false
	is_blocking = false
	is_crouching = false
	_attack_queued = false
	_attack_timer = 0.0
	_end_attack()
	_end_spin()
	_set_enemies_passable(false)
	velocity = Vector2.ZERO
	_jump_buffer_timer = 0.0
	_dash_buffer_timer = 0.0

func _exit_climb() -> void:
	is_climbing = false
	_climbable = null
	_climb_moving = false
	velocity.y = 0.0

func _dismount_top() -> void:
	if _climbable == null:
		_exit_climb()
		return
	var p: Vector2 = _climbable.dismount_top_position()
	_exit_climb()
	global_position = p
	velocity = Vector2.ZERO
	# The Up press that triggered the dismount also set the jump
	# buffer — eat it, or the player hops off the floor on arrival.
	_jump_buffer_timer = 0.0

func _dismount_bottom() -> void:
	if _climbable == null:
		_exit_climb()
		return
	var p: Vector2 = _climbable.dismount_bottom_position()
	_exit_climb()
	global_position = p
	velocity = Vector2.ZERO
	_jump_buffer_timer = 0.0

func _process_climbing(delta: float) -> void:
	# Gravity stays off while climbing: velocity is zeroed and the
	# position is moved directly, so releasing Up/Down hangs the
	# player perfectly still (no slide, no drift).
	if _climbable == null or not is_instance_valid(_climbable):
		_exit_climb()
		return
	var c: Climbable = _climbable
	global_position.x = move_toward(global_position.x, c.global_position.x, 600.0 * delta)
	velocity.x = 0.0
	velocity.y = 0.0
	# Jump off mid-climb: Space (W/Up climb; Space always jumps).
	# Uses the Space key's OWN edge (see _space_was_pressed), not
	# is_action_just_pressed("jump"): W and Space share the "jump"
	# action, so a player holding W to climb gets no just_pressed when
	# they press Space, and the jump-off would silently fail.
	if Input.is_physical_key_pressed(KEY_SPACE) and not _space_was_pressed:
		_jump_buffer_timer = 0.0
		_exit_climb()
		velocity.y = jump_velocity
		_jumps_used = 1
		var dir: float = Input.get_axis("move_left", "move_right")
		velocity.x = dir * 120.0
		return
	var top_y: float = c.top_y()
	var bottom_y: float = c.bottom_y()
	var up: bool = _climb_key_pressed()
	var down: bool = Input.is_action_pressed("crouch")
	_climb_moving = up or down
	if up and global_position.y <= top_y + 2.0:
		_dismount_top()
		return
	if down and global_position.y >= bottom_y - 2.0:
		_dismount_bottom()
		return
	var vy: float = 0.0
	if up:
		vy = -c.climb_speed
	elif down:
		vy = c.climb_speed
	global_position.y = clampf(global_position.y + vy * delta, top_y, bottom_y)

func _has_transformation() -> bool:
	return transformation != null and transformation.has_method("is_transformed")

func _is_transformed() -> bool:
	return _has_transformation() and transformation.is_transformed()

# Stage 5 helpers: sparks / hit-stop / sound / camera shake.
func _fx() -> Node:
	return get_tree().get_first_node_in_group("impact_fx")

func _sfx() -> Node:
	return get_tree().get_first_node_in_group("sfx")

func _camera_shake(strength: float, duration: float) -> void:
	var camera: Node = get_tree().get_first_node_in_group("camera")
	if camera != null and camera.has_method("shake"):
		camera.shake(strength, duration)

# Hit-stop through the existing ImpactFX (guarded, proven). The prompt's
# own _hit_stop awaited a timer in the player and could leave
# Engine.time_scale stuck if the player was freed mid-freeze.
func _do_hit_stop(duration: float) -> void:
	var fx: Node = _fx()
	if fx != null and fx.has_method("hit_stop"):
		fx.hit_stop(duration)

func _physics_process(delta: float) -> void:
	if is_dead:
		_death_timer -= delta
		if not is_on_floor():
			velocity.y += get_gravity().y * delta
		move_and_slide()
		_update_animation(delta)
		if _death_timer <= 0.0:
			_respawn()
		return
	if global_position.y > 900.0:
		_respawn()
		return

	var was_on_floor: bool = is_on_floor()
	if was_on_floor:
		_jumps_used = 0
		_air_parries_used = 0
		_coyote_timer = coyote_time
	if not was_on_floor:
		velocity.y += get_gravity().y * delta
		_fall_velocity = velocity.y

	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta
	if _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			_combo_count = 0
	if _dash_cooldown_timer > 0.0:
		_dash_cooldown_timer -= delta
	if _jump_buffer_timer > 0.0:
		_jump_buffer_timer -= delta
	if _coyote_timer > 0.0:
		_coyote_timer -= delta
	if _dash_buffer_timer > 0.0:
		_dash_buffer_timer -= delta
	if _spin_cooldown_timer > 0.0:
		_spin_cooldown_timer -= delta
	if _block_cooldown_timer > 0.0:
		_block_cooldown_timer -= delta
	if _mantle_cooldown_timer > 0.0:
		_mantle_cooldown_timer -= delta
	if _drop_timer > 0.0:
		_drop_timer -= delta
	floor_snap_length = 0.0 if _drop_timer > 0.0 else 0.1
	if _invuln_timer > 0.0:
		_invuln_timer -= delta
	if _land_timer > 0.0:
		_land_timer -= delta
	if _parry_timer > 0.0:
		_parry_timer -= delta
	if _block_start_timer > 0.0:
		_block_start_timer -= delta
	if _parry_label_timer > 0.0:
		_parry_label_timer -= delta
		if _parry_label_timer <= 0.0:
			parry_label.text = ""
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			sprite.modulate = Color(1, 1, 1, 1)
	if _respawn_fade_timer > 0.0:
		# Emerging from the checkpoint: fade in from transparent.
		_respawn_fade_timer -= delta
		var fade_alpha: float = clampf(1.0 - (_respawn_fade_timer / 0.4), 0.0, 1.0)
		sprite.modulate = Color(1, 1, 1, fade_alpha)
	if _attack_timer > 0.0:
		_attack_timer -= delta
		_attack_elapsed += delta
		# Buffered input: fire the queued swing as soon as the cancel
		# window opens (the last ~35% of the current swing).
		if _attack_queued and _attack_elapsed >= _attack_duration_current * 0.65:
			_attack_queued = false
			_end_attack()
			_start_attack()
		elif _attack_timer <= 0.0:
			_end_attack()

	# Phase 2 - transform (F). Costs Vessel energy, drains while
	# transformed, reverts automatically at 0. Press F again to revert.
	# Stage 1 climbing: no transforming mid-climb.
	if Input.is_action_just_pressed("transform") and not is_blocking and not is_crouching and not is_climbing and _has_transformation():
		if transformation.is_transformed():
			transformation.revert()
		else:
			var arash: Resource = transformation.get_identity("arash")
			if arash != null and transformation.transform_to(arash):
				_show_transform_fx(arash)
	_update_vessel_label()

	# Input buffering (Issue 8): record jump/dash presses here, before
	# the dash/spin/movement chain, so a press is never lost just
	# because it happened mid-dash, mid-spin, or a few frames before
	# landing. _try_jump() and the dash check below consume the buffers
	# when the action can actually fire.
	if Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time
	if Input.is_action_just_pressed("dash"):
		_dash_buffer_timer = dash_buffer_time

	# Stage 1 drop-through: Down + Jump while standing on a one-way
	# drop-through platform drops through it instead of jumping. The
	# platform (group "drop_through_platform") owns the shape toggle;
	# this only fires it and eats the jump buffer so no jump follows.
	if Input.is_action_just_pressed("jump") and Input.is_action_pressed("crouch") and is_on_floor() and not is_climbing:
		for p in get_tree().get_nodes_in_group("drop_through_platform"):
			if p.has_method("is_player_on_top") and p.is_player_on_top():
				p.drop_through()
				_jump_buffer_timer = 0.0
				break

	is_crouching = Input.is_action_pressed("crouch") and is_on_floor() and not is_dashing and not is_spinning and not is_blocking and not is_climbing
	_update_collision_shape()

	# Block - hold L or right mouse, max 1 second. Pressing block starts
	# the parry window: 0.18s during which a hit is a parry, not a block.
	if Input.is_action_just_pressed("block"):
		_parry_timer = parry_window
	# Mid-air parry: no is_on_floor() gate any more. Ground blocks are
	# unlimited (timer/cooldown still apply); air blocks are limited to
	# air_parries_per_jump per jump. _was_blocking keeps a block that
	# already started alive, so starting an air block doesn't end it
	# on the very next frame once _air_parries_used has been spent.
	# Climbing still blocks: no block while on a ladder/chain.
	var want_block: bool = Input.is_action_pressed("block") and not is_dashing and not is_spinning and not is_crouching and not is_climbing and _block_cooldown_timer <= 0.0 and (_was_blocking or is_on_floor() or _air_parries_used < air_parries_per_jump)
	if want_block:
		if not _was_blocking:
			_block_timer = block_max_time
			if not is_on_floor():
				_air_parries_used += 1
			_block_start_fx()
		_block_timer -= delta
		if _block_timer <= 0.0:
			is_blocking = false
			_block_timer = block_max_time
			_block_cooldown_timer = block_cooldown
			_block_end_fx()
		else:
			is_blocking = true
	else:
		is_blocking = false
		if _was_blocking:
			_block_timer = block_max_time
			_block_end_fx()
	_was_blocking = is_blocking
	# Slow hover while air-blocking, so the parry is usable instead of
	# a straight plummet. Gravity still applies; this just caps the
	# fall speed while the shield is up in the air.
	if is_blocking and not is_on_floor():
		velocity.y = minf(velocity.y, air_block_fall_speed)
	block_visual.visible = is_blocking
	if is_blocking:
		block_visual.position = Vector2(20.0 * facing, -24.0)
		# Subtle flicker while the shield is held.
		var flicker: float = 0.75 + sin(Time.get_ticks_msec() * 0.02) * 0.1
		block_visual.modulate = Color(1, 1, 1, flicker)

	# Spin attack (Shift + Left Click) has priority over a normal attack.
	# It also wins right after a dash, while Shift is still held.
	if Input.is_action_just_pressed("attack") and Input.is_action_pressed("dash") and _spin_cooldown_timer <= 0.0 and not is_blocking and not is_spinning and not is_climbing:
		_start_spin()

	# Dash cancel into a normal attack (first 60% of the dash). Shift
	# still held = spin, handled above; this is the plain-click cancel.
	if is_dashing and Input.is_action_just_pressed("attack") and _dash_timer > dash_time * 0.4 and _cooldown_timer <= 0.0 and not is_blocking and not is_spinning:
		is_dashing = false
		_set_enemies_passable(false)
		_start_attack()

	# Dash (Shift or K). Not while blocking. Cancels out of an attack
	# only inside the cancel window. The press is buffered (Issue 8):
	# a dash pressed during the 0.45s cooldown, or during an attack
	# before its cancel window, fires as soon as a dash can start
	# instead of being dropped. Dashing from a crouch is allowed (the
	# old `not is_crouching` gate ate the press).
	if _dash_buffer_timer > 0.0 and _dash_cooldown_timer <= 0.0 and not is_dashing and not is_spinning and not is_blocking and not is_climbing:
		if not is_attacking() or _in_cancel_window():
			_start_dash()
			_dash_buffer_timer = 0.0

	# Stage 1 climbing entry: W/Up near a Climbable climbs (the
	# physical key decides — see _climb_key_pressed), Down at the TOP
	# of a Climbable starts a descent. Space always jumps. No
	# Climbable nearby = everything behaves exactly as before.
	if not is_climbing and not is_dashing and not is_spinning and not is_attacking():
		var climb_candidate: Climbable = _best_climbable()
		if climb_candidate != null and Input.is_action_just_pressed("jump") and _climb_key_pressed():
			# Grounded, or in the air below the top (jump up and grab).
			if is_on_floor() or global_position.y > climb_candidate.top_y():
				_start_climb(climb_candidate)
				_jump_buffer_timer = 0.0
		elif climb_candidate != null and is_on_floor() and Input.is_action_just_pressed("crouch") and global_position.y < climb_candidate.top_y() + 40.0:
			_start_climb(climb_candidate)

	if is_climbing:
		_process_climbing(delta)
	elif is_dashing:
		_dash_timer -= delta
		var dash_t: float = clampf(1.0 - (_dash_timer / dash_time), 0.0, 1.0)
		velocity.x = _dash_direction * dash_speed * (1.0 - dash_t * dash_t * 0.6)
		_ghost_timer -= delta
		if _ghost_timer <= 0.0:
			_ghost_timer = 0.03
			_spawn_ghost()
		if _dash_timer <= 0.0:
			is_dashing = false
			velocity.x *= 0.3
			_squash(Vector2(0.85, 1.15), 0.1)
			_set_enemies_passable(false)
			# A jump pressed during the dash fires now (Issue 8).
			_try_jump()
	elif is_spinning:
		_spin_timer -= delta
		velocity.x = move_toward(velocity.x, 0.0, 500.0 * delta)
		_spin_rehit_timer += delta
		if _spin_rehit_timer >= 0.15:
			_spin_rehit_timer = 0.0
			_hit_bodies.clear() # allow the spin to re-hit
			_spin_recheck_overlaps()
		if _spin_timer <= 0.0:
			_end_spin()
			# A jump pressed during the spin fires now (Issue 8).
			_try_jump()
	else:
		# Drop through a one-way platform (Dead Cells style): hold
		# Down and press Jump while standing on one. The 4px nudge
		# puts his feet below the platform's top surface, and a
		# one-way shape only collides from above, so he falls
		# through instead of landing back on it. On solid ground
		# Down + Jump is just a normal jump.
		if is_on_floor() and Input.is_action_pressed("crouch") and _jump_buffer_timer > 0.0 and _standing_on_one_way():
			_drop_timer = drop_through_time
			_jump_buffer_timer = 0.0
			position.y += 4.0
			velocity.y = 60.0
		else:
			# Jump (buffered, Issue 8): _try_jump() fires a press made up
			# to 0.12s ago, from the floor, in coyote time, or as the
			# double jump — and jumping from a crouch is allowed (the old
			# `not is_crouching` gate ate the press).
			_try_jump()
		var direction: float = Input.get_axis("move_left", "move_right")
		if is_blocking:
			# Blocking: slow shuffle at 30% walk speed, no run, no attack.
			velocity.x = move_toward(velocity.x, direction * walk_speed * block_move_mult, acceleration * delta)
			if direction != 0.0:
				facing = 1.0 if direction > 0.0 else -1.0
		elif is_crouching:
			velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		elif direction != 0.0:
			# Walk -> Run: hold a direction ~0.2s to start running.
			_move_hold_timer += delta
			_is_running = _move_hold_timer >= run_delay
			var move_speed: float = run_speed if _is_running else walk_speed
			if _is_transformed():
				move_speed = transformation.current_identity.speed
			# Turning around (Issue 7): when the input opposes the
			# current velocity, accelerate much harder. At the plain
			# 2000 px/s^2 the character slides ~14px the wrong way and
			# needs ~0.24s to reach full speed the other way, which
			# reads as "stuck" when running backwards. The turn
			# acceleration (5200) cuts that to ~0.18s with ~8px of
			# wrong-way drift (measured in-game, Phase 1 metrics),
			# and D->A behaves exactly like A->D.
			var accel: float = acceleration
			if velocity.x != 0.0 and signf(direction) != signf(velocity.x):
				accel = turn_acceleration
			velocity.x = move_toward(velocity.x, direction * move_speed, accel * delta)
			facing = 1.0 if direction > 0.0 else -1.0
		else:
			_move_hold_timer = 0.0
			_is_running = false
			velocity.x = move_toward(velocity.x, 0.0, friction * delta)

		if Input.is_action_just_pressed("attack") and not is_blocking and not is_crouching:
			if _is_transformed():
				if _cooldown_timer <= 0.0:
					_fire_identity_attack()
			elif is_attacking():
				# Click during a swing: buffer it (fires at the cancel
				# window) instead of dropping it. This must NOT require
				# the cooldown — the cooldown outlasts the swing, so
				# gating on it would eat every buffered click.
				_attack_queued = true
			elif _cooldown_timer <= 0.0:
				_start_attack()

	_was_in_air = not was_on_floor
	move_and_slide()
	_try_mantle()

	if _was_in_air and is_on_floor():
		_air_parries_used = 0
		_land_timer = 0.14 if _fall_velocity > 350.0 else 0.08
		_squash(Vector2(1.15, 0.85), 0.14)
		_fall_velocity = 0.0

	_sync_cloth_anchors()
	_update_animation(delta)
	# Stage 1 climbing: track the Space key's edge for the jump-off
	# (see _space_was_pressed). Updated here, after the climbing
	# branch has read it, so the edge is exactly one frame wide.
	_space_was_pressed = Input.is_physical_key_pressed(KEY_SPACE)

func _sync_cloth_anchors() -> void:
	# The cape/sash anchors live on the player's back; they must flip
	# with facing. Guarded — the nodes are created in _ready, but the
	# player can exist in a test without them.
	if _cape_anchor != null:
		_cape_anchor.position.x = -10.0 * facing
	if _sash_anchor != null:
		_sash_anchor.position.x = -4.0 * facing

func _update_collision_shape() -> void:
	collision_shape.disabled = is_crouching
	crouch_collision_shape.disabled = not is_crouching

func _identity_texture(kind: String) -> Texture2D:
	# When transformed, use the identity's sprites if it has them.
	if _is_transformed():
		var identity: Resource = transformation.current_identity
		if identity != null:
			if kind == "walk_a" and identity.walk_a_texture != null:
				return identity.walk_a_texture
			if kind == "walk_b" and identity.walk_b_texture != null:
				return identity.walk_b_texture
			if kind == "attack" and identity.attack_texture != null:
				return identity.attack_texture
			if kind == "idle" and identity.idle_texture != null:
				return identity.idle_texture
			if kind == "jump" and identity.jump_texture != null:
				return identity.jump_texture
			if kind == "fall" and identity.fall_texture != null:
				return identity.fall_texture
			if kind == "hurt" and identity.hurt_texture != null:
				return identity.hurt_texture
			if kind == "dead" and identity.dead_texture != null:
				return identity.dead_texture
			if kind == "dodge" and identity.dodge_texture != null:
				return identity.dodge_texture
			if kind == "crouch" and identity.crouch_texture != null:
				return identity.crouch_texture
			if kind == "block_start" and identity.block_start_texture != null:
				return identity.block_start_texture
			if kind == "block_hold" and identity.block_hold_texture != null:
				return identity.block_hold_texture
			if kind == "block_parry" and identity.block_parry_texture != null:
				return identity.block_parry_texture
	return null

func _frames_for(kind: String, hero_frames: Array) -> Array:
	# When transformed, use the identity's frame set for this animation
	# ("idle" / "walk" / "run") if it has one; otherwise the hero frames.
	# Every caller falls back to the hero set, so an identity with no
	# frames for a state still animates instead of breaking.
	if _is_transformed():
		var identity: Resource = transformation.current_identity
		if identity != null:
			var frames: Array = identity.get(kind + "_frames")
			if frames != null and frames.size() > 0:
				return frames
	return hero_frames

func _play_frames(frames: Array, frame_time: float, delta: float, anim_name: String) -> void:
	# Cycle through a frame array. Switching animation resets to frame 0.
	if _anim_name != anim_name:
		_anim_name = anim_name
		_anim_frame = 0
		_anim_timer = frame_time
	_anim_timer -= delta
	if _anim_timer <= 0.0:
		_anim_timer = frame_time
		_anim_frame = (_anim_frame + 1) % frames.size()
		# The frame changed: update the sword's active window (attacks
		# only hit during their active frames, not the whole swing).
		if _anim_name == "attack1" or _anim_name == "attack2":
			_update_sword_active()
	sprite.texture = frames[_anim_frame]

func _update_sword_active() -> void:
	# Hitbox on only while the current frame is inside the attack's
	# active window. Fires the slash VFX once, on the first active frame.
	if _attack_timer <= 0.0:
		return
	var key: String = "attack_3" if _attack_type == AttackType.HEAVY else ("attack_2" if _combo_count == 2 else "attack_1")
	var active: Vector2i = COMBO_DATA[key]["active"]
	var in_window: bool = _anim_frame >= active.x and _anim_frame <= active.y
	sword_area.monitoring = in_window
	if in_window and not _sword_was_active:
		_play_slash_vfx()
	_sword_was_active = in_window

func _in_cancel_window() -> bool:
	return _attack_timer > 0.0 and _attack_elapsed >= _attack_duration_current * 0.65

func _update_animation(delta: float) -> void:
	var bob: float = 0.0
	if not is_dead and is_on_floor() and absf(velocity.x) <= 20.0 and not is_blocking and not is_crouching and not is_dashing and not is_spinning and _attack_timer <= 0.0:
		# Idle: 1px breathing bob so he never looks fully static.
		bob = round(sin(Time.get_ticks_msec() * 0.003) * 0.6)
	sprite.position = Vector2(0, -24 + bob)
	if is_dead:
		sprite.texture = _identity_texture("dead") if _identity_texture("dead") != null else DEAD_TEX
		sprite.position = Vector2(0, -12)
		sprite.scale = Vector2(facing, 1.0) * _squash_scale
		return
	if _land_timer > 0.0:
		sprite.scale = Vector2(facing, 1.0) * _squash_scale
		sprite.texture = _identity_texture("idle") if _identity_texture("idle") != null else IDLE_TEX
		return
	sprite.scale = Vector2(facing, 1.0) * _squash_scale
	# Run lean: a slight forward tilt while running (not during a spin,
	# where the spin frames carry the turn and rotation stays 0).
	if not is_spinning:
		sprite.rotation = 0.06 * facing if _is_running and is_on_floor() else 0.0
	if is_dashing:
		if _dash_forward:
			_play_frames(_frames_for("dash_forward", DASH_FORWARD_FRAMES), 0.05, delta, "dash_forward")
		else:
			_play_frames(_frames_for("dash_back", DASH_BACK_FRAMES), 0.06, delta, "dash_back")
	elif is_spinning:
		# The 4 spin frames carry the rotation (blade right / up / left /
		# low); the old 360 rotation tween is gone — it would double the
		# turn. _frames_for gives Arash its own set while transformed.
		_play_frames(_frames_for("spin", SPIN_FRAMES), 0.055, delta, "spin_attack")
	elif is_climbing:
		# Stage 1 climbing: no dedicated climb frames exist (see the
		# Stage 1 report). Cycle the idle frames slowly while moving,
		# hold the first idle frame while hanging still.
		if _climb_moving:
			_play_frames(IDLE_FRAMES, 0.12, delta, "climb")
		else:
			sprite.texture = IDLE_TEX
	elif _attack_timer > 0.0:
		if _is_transformed():
			sprite.texture = _identity_texture("attack") if _identity_texture("attack") != null else ATTACK_TEX
		elif _attack_type == AttackType.HEAVY:
			_play_frames(ATTACK2_FRAMES, 0.05, delta, "attack2")
		else:
			_play_frames(ATTACK1_FRAMES, 0.04, delta, "attack1")
	elif _flash_timer > 0.0:
		sprite.texture = _identity_texture("hurt") if _identity_texture("hurt") != null else HURT_TEX
	elif is_blocking:
		# Block poses, in order: the raise (first 0.1s of the block),
		# then the parry flash pose while the 0.18s parry window is open,
		# then the braced hold. The shield sprite (block_visual) still
		# materializes/flickers over the top — the frames are the body,
		# not the shield.
		if _block_start_timer > 0.0:
			sprite.texture = _identity_texture("block_start") if _identity_texture("block_start") != null else BLOCK_START_TEX
		elif _parry_timer > 0.0:
			sprite.texture = _identity_texture("block_parry") if _identity_texture("block_parry") != null else BLOCK_PARRY_TEX
		else:
			sprite.texture = _identity_texture("block_hold") if _identity_texture("block_hold") != null else BLOCK_HOLD_TEX
	elif is_crouching:
		sprite.texture = _identity_texture("crouch") if _identity_texture("crouch") != null else CROUCH_TEX
	elif not is_on_floor():
		if velocity.y < 0.0:
			sprite.texture = _identity_texture("jump") if _identity_texture("jump") != null else JUMP_TEX
		else:
			sprite.texture = _identity_texture("fall") if _identity_texture("fall") != null else FALL_TEX
	elif absf(velocity.x) > 20.0:
		if _is_running:
			_play_frames(_frames_for("run", RUN_FRAMES), 0.07, delta, "run")
		else:
			_play_frames(_frames_for("walk", WALK_FRAMES), 0.11, delta, "walk")
	else:
		_play_frames(_frames_for("idle", IDLE_FRAMES), 0.18, delta, "idle")

func _is_any_enemy_striking() -> bool:
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy.has_method("is_striking") and enemy.is_striking():
			return true
	return false

func _set_enemies_passable(passable: bool) -> void:
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy.has_method("set_dodge_passable"):
			enemy.set_dodge_passable(passable)

func _show_transform_fx(identity: Resource) -> void:
	# Blue burst + name flash when transforming.
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst"):
		fx.burst(global_position + Vector2(0, -24), identity.tint, 16, 260.0)
	parry_label.text = identity.display_name.to_upper()
	_parry_label_timer = 1.0

func _update_vessel_label() -> void:
	if not _has_transformation():
		vessel_label.text = "Vessel: --"
		return
	if transformation.is_transformed():
		vessel_label.text = "%s: %d" % [transformation.current_identity.display_name.to_upper(), int(transformation.energy)]
	else:
		vessel_label.text = "Vessel: %d" % int(transformation.energy)

func _fire_identity_attack() -> void:
	# Arash's Piercing Strike: a fast bolt that goes through enemies.
	var identity: Resource = transformation.current_identity
	if identity == null or identity.projectile_scene == null:
		return
	_cooldown_timer = identity.attack_cooldown
	_attack_timer = attack_duration
	_attack_duration_current = attack_duration
	_attack_elapsed = 0.0
	_attack_type = AttackType.HORIZONTAL
	var bolt: Area2D = identity.projectile_scene.instantiate()
	bolt.global_position = global_position + Vector2(28.0 * facing, -24.0)
	bolt.direction = facing
	bolt.speed = identity.projectile_speed
	bolt.damage = identity.attack_damage
	bolt.range = identity.projectile_range
	if facing < 0.0:
		bolt.scale.x = -1.0
	get_parent().add_child(bolt)
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_swing"):
		sfx.play_swing()

# ---------------- Jump buffering / coyote time (Issue 8) ----------------
func _try_jump() -> void:
	# Fire a buffered jump if one can happen now. Called every frame
	# from normal movement, and once when a dash/spin ends, so a press
	# is honoured on the frame it becomes possible instead of being
	# dropped. Blocking deliberately still gates the jump — but the
	# buffer is NOT consumed while blocking, so releasing block within
	# the 0.12s window still jumps. Ground-jump behaviour (no FX) and
	# double-jump behaviour (burst + sound) are unchanged.
	if _jump_buffer_timer <= 0.0 or is_blocking:
		return
	if (is_on_floor() or _coyote_timer > 0.0) and _jumps_used == 0:
		# Ground jump, or coyote jump just after walking off a ledge.
		velocity.y = jump_velocity
		_jumps_used = 1
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0
	elif _jumps_used < 2:
		# Double jump: press jump again in mid-air (W / Space / Up,
		# in any combination — they all feed the "jump" action).
		velocity.y = jump_velocity
		_jumps_used = 2
		_jump_buffer_timer = 0.0
		var dj_fx: Node = _fx()
		if dj_fx != null and dj_fx.has_method("burst"):
			dj_fx.burst(global_position + Vector2(0, -8), Color(0.85, 0.9, 1.0), 10, 160)
		var dj_sfx: Node = _sfx()
		if dj_sfx != null and dj_sfx.has_method("play_jump"):
			dj_sfx.play_jump()

# One-way platform underfoot? The floor from the last
# move_and_slide is in group "one_way_platform" (every floating
# platform in threshold.tscn). Used for Down + Jump drop-through.
func _standing_on_one_way() -> bool:
	for i in get_slide_collision_count():
		var collider: Node = get_slide_collision(i).get_collider()
		if collider != null and collider.is_in_group("one_way_platform"):
			return true
	return false

# Ledge mantle (auto-climb): in the air, pressed against a wall, and
# holding toward it — if the ledge top is within mantle_height above
# his feet, pull him up onto it. No extra button; holding toward the
# ledge is the intent. Only while falling or at the jump apex, so a
# fast upward jump that would clear the ledge anyway is left alone.
func _try_mantle() -> void:
	if is_on_floor() or is_dashing or is_spinning or is_dead:
		return
	if _mantle_cooldown_timer > 0.0 or velocity.y < -50.0:
		return
	if not is_on_wall():
		return
	var dir: float = Input.get_axis("move_left", "move_right")
	if dir == 0.0:
		return
	if signf(dir) != -signf(get_wall_normal().x):
		return
	# Step up in 8px increments: the first height where moving
	# forward is free is the ledge top — pull up onto it. If moving
	# up itself is blocked (overhang / ceiling), there is no mantle.
	var step: float = 8.0
	var steps: int = int(mantle_height / step)
	for i in range(1, steps + 1):
		var up: Vector2 = Vector2(0, -step * float(i))
		if test_move(global_transform, up):
			return
		var raised: Transform2D = global_transform.translated(up)
		if test_move(raised, Vector2(dir * 20.0, 0.0)):
			continue
		global_position += up + Vector2(dir * 20.0, 0.0)
		velocity.y = 0.0
		_mantle_cooldown_timer = 0.35
		_spawn_dust()
		return

# ---------------- Dash ----------------
func _start_dash() -> void:
	# D+Shift (direction = facing) = dash forward; A+Shift (direction
	# opposite facing) = dash back, keeping facing toward the enemy.
	# No direction held = dash forward.
	var input_dir: float = Input.get_axis("move_left", "move_right")
	_dash_forward = true
	_dash_direction = facing
	if input_dir != 0.0:
		_dash_direction = 1.0 if input_dir > 0.0 else -1.0
		_dash_forward = int(sign(input_dir)) == int(facing)
	is_dashing = true
	_dash_timer = dash_time
	_dash_cooldown_timer = dash_cooldown
	_invuln_timer = dash_iframes
	_ghost_timer = 0.0
	_attack_queued = false
	# Start the dash frames at frame 0 (the launch pose). _play_frames
	# only resets on an anim NAME change, and a second forward dash
	# would otherwise resume mid-cycle.
	_anim_name = ""
	_anim_frame = 0
	_squash(Vector2(1.35, 0.75), 0.12)
	_set_enemies_passable(true)
	_spawn_dust()
	if _cape != null and _cape.has_method("impulse"):
		_cape.impulse(Vector2(-_dash_direction * dash_speed * 0.02, -2))
	if _sash != null and _sash.has_method("impulse"):
		_sash.impulse(Vector2(-_dash_direction * dash_speed * 0.01, -1))

func _spawn_dust() -> void:
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst"):
		fx.burst(global_position + Vector2(0, -4), Color(0.6, 0.6, 0.65, 1), 6, 120)

func _spawn_ghost() -> void:
	# Fading blue silhouette of the current frame (dash afterimage).
	if _vfx_container == null or sprite.texture == null:
		return
	var g := Sprite2D.new()
	g.texture = sprite.texture
	g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	g.global_position = sprite.global_position
	g.scale = sprite.scale
	g.modulate = GHOST_COLOR
	_vfx_container.add_child(g)
	var tw := g.create_tween()
	tw.tween_property(g, "modulate:a", 0.0, 0.25)
	tw.tween_callback(g.queue_free)

# ---------------- Attacks ----------------
func _start_attack() -> void:
	# Combo: hits within 0.5s of each other count up. The 3rd is heavy.
	if _combo_timer > 0.0:
		_combo_count += 1
	else:
		_combo_count = 1
	_combo_timer = 0.5
	_attack_hit = false
	_attack_queued = false
	_attack_elapsed = 0.0
	_sword_was_active = false
	_hit_bodies.clear()
	# Force the animation frame back to 0 for every swing. _play_frames
	# only resets the frame when the anim NAME changes, and attack_1 /
	# attack_2 share the name "attack1" — without this, swing 2 starts
	# mid-cycle (frame 2), the active window [1,2] never recurs before
	# the buffered chain fires swing 3, and the middle hit always whiffs.
	_anim_name = ""
	_anim_frame = 0

	# Choose the attack type.
	if _combo_count >= 3:
		_attack_type = AttackType.HEAVY
		_attack_damage = 2
		_cooldown_timer = heavy_cooldown
		_attack_timer = heavy_duration
		_attack_duration_current = heavy_duration
		sword_area.position = Vector2(32.0 * facing, -24.0)
		sword_visual.rotation_degrees = 0.0
		sword_visual.scale = Vector2(facing * 1.3, 1.3)
		velocity.x = 140.0 * facing # finisher lunge
	elif not is_on_floor() and velocity.y < 0.0:
		# Rising in the air: upward slash, sword pointing up.
		_attack_type = AttackType.UPWARD
		_attack_damage = 1
		_cooldown_timer = attack_cooldown + 0.05
		_attack_timer = attack_duration
		_attack_duration_current = attack_duration
		sword_area.position = Vector2(10.0 * facing, -52.0)
		sword_visual.rotation_degrees = -90.0 * facing
		sword_visual.scale = Vector2(facing, 1.0)
	elif not is_on_floor() and velocity.y > 0.0:
		# Falling in the air: downward slash, sword pointing down.
		_attack_type = AttackType.DOWNWARD
		_attack_damage = 1
		_cooldown_timer = attack_cooldown + 0.05
		_attack_timer = attack_duration
		_attack_duration_current = attack_duration
		sword_area.position = Vector2(20.0 * facing, 8.0)
		sword_visual.rotation_degrees = 90.0 * facing
		sword_visual.scale = Vector2(facing, 1.0)
	elif is_on_floor() and Input.is_action_pressed("jump"):
		# Holding W / Up + J on the ground: upward slash, sword up.
		_attack_type = AttackType.UPWARD
		_attack_damage = 1
		_cooldown_timer = attack_cooldown + 0.05
		_attack_timer = attack_duration
		_attack_duration_current = attack_duration
		sword_area.position = Vector2(10.0 * facing, -52.0)
		sword_visual.rotation_degrees = -90.0 * facing
		sword_visual.scale = Vector2(facing, 1.0)
	else:
		_attack_type = AttackType.HORIZONTAL
		_attack_damage = 1
		_cooldown_timer = attack_cooldown
		_attack_timer = attack_duration
		_attack_duration_current = attack_duration
		sword_area.position = Vector2(28.0 * facing, -24.0)
		sword_visual.rotation_degrees = 0.0
		sword_visual.scale = Vector2(facing, 1.0)
		velocity.x = (60.0 if _combo_count == 1 else 70.0) * facing # lunge

	# The sword is NOT live yet — _update_sword_active() turns it on
	# only during the active frames of the swing.
	sword_area.monitoring = false
	sword_visual.visible = true
	_squash(Vector2(1.15, 0.9), 0.08)
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_swing"):
		sfx.play_swing()

func _end_attack() -> void:
	sword_area.monitoring = false
	sword_visual.visible = false
	sword_visual.rotation_degrees = 0.0
	sword_visual.scale = Vector2(facing, 1.0)
	# Whiff: a swing that hit nothing leaves you open a little longer.
	if not _attack_hit:
		_cooldown_timer = maxf(_cooldown_timer, 0.25)
	# Buffered input: a click queued during this swing chains at once.
	# (Not while dead — _die() also calls _end_attack.)
	if _attack_queued and not is_dead:
		_attack_queued = false
		_start_attack()

func _on_sword_body_entered(body: Node2D) -> void:
	if body in _hit_bodies:
		return
	# Phase 2 (Publishable Feel): breakable doors. A door has
	# hit_by_sword() instead of take_damage() (so arrows, enemy attacks
	# and Arash's bolt can never break one by accident). A sword hit
	# breaks it outright; the door plays its own break FX (debris,
	# sound, shake, hit-stop), so this returns early after marking the
	# swing a hit (no whiff penalty). The SwordArea only monitors
	# during active swing/spin frames, so walking up to a door never
	# breaks it. The downward-slash bounce still applies.
	if body.has_method("hit_by_sword"):
		_hit_bodies.append(body)
		_attack_hit = true
		body.hit_by_sword(_attack_damage, facing)
		if _attack_type == AttackType.DOWNWARD:
			velocity.y = -200.0
		return
	if not body.has_method("take_damage"):
		return
	_hit_bodies.append(body)
	_attack_hit = true
	if is_spinning:
		# Spin: dmg 1, knockback 200, light hit-stop/shake. Re-hits
		# every 0.15s because _hit_bodies is cleared on a timer.
		var sfx: Node = _sfx()
		if sfx != null and sfx.has_method("play_hit"):
			sfx.play_hit()
		_camera_shake(4.0, 0.12)
		_do_hit_stop(0.03)
		body.take_damage(1, facing, false, false)
		return
	var heavy: bool = _attack_type == AttackType.HEAVY
	var launch: bool = _attack_type == AttackType.UPWARD
	# Stage 5: sparks, hit-stop, sound, shake at the hit point.
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst") and fx.has_method("hit_stop"):
		if heavy:
			fx.burst(body.global_position + Vector2(0, -24), Color(1, 0.85, 0.2, 1), 16, 260.0)
			fx.hit_stop(0.2)
			_spawn_shockwave(global_position + Vector2(28.0 * facing, -4))
		else:
			fx.burst(body.global_position + Vector2(0, -24), Color(1, 1, 1, 1), 10, 180.0)
			fx.hit_stop(0.08)
	var sfx2: Node = _sfx()
	if sfx2 != null:
		if heavy and sfx2.has_method("play_heavy"):
			sfx2.play_heavy()
		elif sfx2.has_method("play_hit"):
			sfx2.play_hit()
	_camera_shake(12.0 if heavy else 6.0, 0.25 if heavy else 0.15)
	# take_damage(amount, from_direction, heavy, launch) on the enemy.
	# Other bodies (if any) just get the basic two arguments.
	if body.has_method("take_damage"):
		body.take_damage(_attack_damage, facing, heavy, launch)
	# Downward slash that connects bounces you up a little.
	if _attack_type == AttackType.DOWNWARD:
		velocity.y = -200.0

# ---------------- Spin ----------------
func _start_spin() -> void:
	# A spin interrupts a dash (Shift+Click during a dash spins).
	is_dashing = false
	_set_enemies_passable(false)
	# Cancel any in-progress sword swing: if its _attack_timer were left
	# running, _end_attack() would fire mid-spin and switch the spin's
	# hitbox off (sword_area.monitoring = false).
	_attack_timer = 0.0
	_attack_elapsed = 0.0
	is_spinning = true
	_spin_timer = spin_duration
	_spin_cooldown_timer = spin_cooldown
	_spin_rehit_timer = 0.0
	_hit_bodies.clear()
	_attack_queued = false
	# Start the spin frames at frame 0 (blade right). Same reset as the
	# dash: consecutive spins must not resume mid-cycle.
	_anim_name = ""
	_anim_frame = 0
	velocity.x = 110.0 * facing
	# Circular hitbox: the sword area recentres on the player and grows.
	sword_area.position = Vector2(0, -24)
	sword_area.scale = Vector2(2.2, 2.2)
	sword_area.monitoring = true
	# The sword visual stays HIDDEN during the spin (gameplay fix
	# 2026-12-08). It is a child of SwordArea, so the 2.2x hitbox
	# scale stretched the 40px katana into an 88px giant straight
	# sword on every Shift+click — and on any click while Shift was
	# still held after a dash, which is why it showed up on plain
	# left clicks. The 4 spin frames already draw the blade in every
	# direction and the arc VFX marks the spin's reach, so the
	# separate visual only duplicated the blade at the wrong size.
	# Hitbox, damage, timing and the spin itself are unchanged.
	sword_visual.visible = false
	_squash(Vector2(0.9, 1.1), 0.1)
	_camera_shake(2.0, 0.2)
	_spawn_arc_vfx(global_position + Vector2(0, -24), 44.0, Color(0.75, 0.9, 1.0, 0.9))
	if _cape != null and _cape.has_method("impulse"):
		_cape.impulse(Vector2(facing * -6, -3))
	if _sash != null and _sash.has_method("impulse"):
		_sash.impulse(Vector2(facing * -6, -3))
	# No rotation tween here any more: the 4 real spin frames carry the
	# 360 turn (Batch 4 item 1). The old tween double-turned the sprite
	# once frames existed, so it was removed, not kept as a fallback.

func _end_spin() -> void:
	is_spinning = false
	sprite.rotation = 0.0
	sword_area.monitoring = false
	sword_visual.visible = false
	sword_area.position = Vector2(28.0 * facing, -24.0)
	sword_area.scale = Vector2.ONE
	sword_visual.rotation_degrees = 0.0
	sword_visual.scale = Vector2(facing, 1.0)

func _spin_recheck_overlaps() -> void:
	# body_entered only fires when a body ENTERS the area. A body that
	# stays overlapped (e.g. the dummy standing in the spin) never
	# re-triggers it, so clearing _hit_bodies alone cannot re-hit.
	# Re-check the overlaps directly on each re-hit tick instead.
	# (Guard: get_overlapping_bodies() errors if monitoring is off.)
	if not sword_area.monitoring:
		return
	for body in sword_area.get_overlapping_bodies():
		if body is Node2D and body.has_method("take_damage"):
			_on_sword_body_entered(body)

# ---------------- Block visuals ----------------
func _block_start_fx() -> void:
	# Shield materializes: scale up from 0.6 + fade in (block_start fake).
	# Also starts the 0.1s raise pose (block_start frame) in the anim driver.
	_block_start_timer = 0.1
	block_visual.scale = Vector2(0.6, 0.6)
	block_visual.modulate = Color(1, 1, 1, 0.0)
	var tw := create_tween()
	tw.tween_property(block_visual, "scale", Vector2.ONE, 0.12)
	tw.parallel().tween_property(block_visual, "modulate:a", 0.85, 0.12)

func _block_end_fx() -> void:
	# Shield dissolves (block_end fake).
	var tw := create_tween()
	tw.tween_property(block_visual, "modulate:a", 0.0, 0.1)

# ---------------- Taking damage ----------------
# from_projectile marks ranged hits (arrows, hex orbs, egg bursts):
# parrying one negates/reflects it but never stuns the caster, who
# was never hit. Only a parried melee swing stuns the attacker.
func take_damage(amount: int, from_direction: float, from_projectile: bool = false) -> void:
	# Kept for every caller (enemies, hazards, projectiles): routes into
	# the prompt's take_hit, which owns block / parry / i-frames / hurt.
	take_hit(amount, from_direction, from_projectile)

func take_hit(damage: int, from_direction: float, from_projectile: bool = false) -> String:
	if is_dead:
		return "dodged"
	# Stage 1 climbing: a hit knocks the player off the climbable.
	# Without this the hurt knockback would fight the climb snap and
	# could leave the player hanging in mid-air with no floor.
	if is_climbing:
		_exit_climb()
	# I-frames: dash (first 0.12s) and the post-respawn grace period.
	if _invuln_timer > 0.0:
		return "dodged"
	# Perfect parry: block pressed within 0.18s of the hit, facing the
	# attacker. No damage, PARRY! shows; a parried melee swing also
	# stuns the attacker for 1.5s (ranged hits never stun the caster).
	if is_blocking and _parry_timer > 0.0 and facing == -from_direction:
		parry_label.text = "PARRY!"
		_parry_label_timer = 0.6
		sprite.modulate = Color(1, 0.9, 0.3, 1)
		_flash_timer = 0.15
		var fx: Node = _fx()
		if fx != null and fx.has_method("burst"):
			fx.burst(global_position + Vector2(20.0 * facing, -24), Color(1, 0.85, 0.2, 1), 18, 280.0)
		_do_hit_stop(0.08)
		var sfx: Node = _sfx()
		if sfx != null and sfx.has_method("play_parry"):
			sfx.play_parry()
		_camera_shake(2.0, 0.12)
		if not from_projectile:
			_stun_nearest_enemy(1.5)
		if not is_on_floor():
			# Air parry reward: small bounce + one air jump back, so a
			# successful parry can save you instead of leaving you falling.
			velocity.y = -air_parry_bounce
			_jumps_used = mini(_jumps_used, 1)
		return "parried"
	# Normal block: damage reduced 80%, small pushback, shield flash.
	# Fractional damage accumulates (5 blocked dmg-1 hits = 1 HP lost).
	if is_blocking and facing == -from_direction:
		_block_damage_accum += float(damage) * 0.2
		velocity.x = from_direction * 120.0
		var fx2: Node = _fx()
		if fx2 != null and fx2.has_method("burst"):
			fx2.burst(global_position + Vector2(20.0 * facing, -24), Color(0.5, 0.8, 1, 1), 8, 150.0)
		_do_hit_stop(0.04)
		var sfx2: Node = _sfx()
		if sfx2 != null and sfx2.has_method("play_block"):
			sfx2.play_block()
		if _block_damage_accum >= 1.0:
			var lost: int = int(_block_damage_accum)
			_block_damage_accum -= float(lost)
			health -= lost
			_update_hp_label()
			sprite.modulate = Color(1, 0.4, 0.4, 1)
			_flash_timer = 0.15
			if health <= 0:
				_die()
		return "blocked"
	health -= damage
	_update_hp_label()
	sprite.modulate = Color(1, 0.4, 0.4, 1)
	_flash_timer = 0.15
	velocity.x = from_direction * 220.0
	var fx3: Node = _fx()
	if fx3 != null and fx3.has_method("burst"):
		fx3.burst(global_position + Vector2(0, -24), Color(1, 0.3, 0.3, 1), 10, 180.0)
	_do_hit_stop(0.08)
	var sfx3: Node = _sfx()
	if sfx3 != null and sfx3.has_method("play_hurt"):
		sfx3.play_hurt()
	_camera_shake(6.0, 0.2)
	if health <= 0:
		_die()
	return "hit"

func _stun_nearest_enemy(duration: float) -> void:
	var best: Node2D = null
	var best_distance: float = 9999.0
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if not enemy.has_method("stun"):
			continue
		var distance: float = absf(enemy.global_position.x - global_position.x)
		if distance < best_distance:
			best_distance = distance
			best = enemy
	if best != null and best_distance < 200.0:
		best.stun(duration)

func _die() -> void:
	is_dead = true
	if _has_transformation():
		transformation.revert()
	_death_timer = 0.8
	is_dashing = false
	is_spinning = false
	is_blocking = false
	# Stage 1 climbing: never die hanging on a ladder.
	is_climbing = false
	_climbable = null
	_space_was_pressed = false
	_set_enemies_passable(false)
	_end_attack()
	_end_spin()
	_squash_scale = Vector2.ONE
	sprite.rotation = 0.0
	velocity = Vector2.ZERO
	sprite.texture = DEAD_TEX
	# Clear the red hurt flash: the flash timer only counts down in the
	# alive branch of _physics_process, so without this the dead pose
	# stays red-tinted for the whole 0.8s death.
	sprite.modulate = Color(1, 1, 1, 1)
	sprite.position = Vector2(0, -12)
	hp_label.text = "HP: 0"

func set_spawn_position(pos: Vector2) -> void:
	# Called by checkpoints. Falling after this respawns here.
	_spawn_position = pos

func add_gold(amount: int) -> void:
	# Gold persists across deaths: never reset in _respawn().
	gold += amount

func _respawn() -> void:
	health = max_health
	_block_damage_accum = 0.0
	_combo_count = 0
	_combo_timer = 0.0
	_attack_queued = false
	is_dead = false
	global_position = _spawn_position
	velocity = Vector2.ZERO
	is_dashing = false
	is_spinning = false
	is_blocking = false
	is_crouching = false
	# Stage 1 climbing: respawn never hangs on a ladder.
	is_climbing = false
	_climbable = null
	_space_was_pressed = false
	_nearby_climbables.clear()
	_set_enemies_passable(false)
	# Killed enemies stay dead until the player respawns at a
	# checkpoint: bring them all back at their posts. The Gatekeeper
	# boss is skipped here - the boss arena resets him (reset_fight).
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(enemy):
			continue
		if enemy.has_method("reset_fight"):
			continue
		if enemy.has_method("reset_to_spawn"):
			enemy.reset_to_spawn()
	# Level reset: restore every consumed hazard/puzzle to its initial
	# state and clear leftover eggs, puddles and projectiles. Runs on
	# every respawn (death and fall). Gold, the HP upgrade, checkpoints
	# and the Gate are NOT touched here.
	for node in get_tree().get_nodes_in_group("resettable"):
		if is_instance_valid(node) and node.has_method("reset_to_initial"):
			node.reset_to_initial()
	for node in get_tree().get_nodes_in_group("hazard_leftover"):
		if is_instance_valid(node):
			node.queue_free()
	_attack_timer = 0.0
	_attack_elapsed = 0.0
	_end_attack()
	_end_spin()
	_invuln_timer = 1.0
	_land_timer = 0.0
	_jumps_used = 0
	_jump_buffer_timer = 0.0
	_dash_buffer_timer = 0.0
	_coyote_timer = 0.0
	_move_hold_timer = 0.0
	_is_running = false
	_squash_scale = Vector2.ONE
	sprite.rotation = 0.0
	parry_label.text = ""
	if _has_transformation():
		transformation.revert()
	sprite.texture = IDLE_TEX
	sprite.position = Vector2(0, -24)
	sprite.scale = Vector2(facing, 1.0)
	# Emerge from the checkpoint portal: start transparent and fade in,
	# with a burst of pale blue-violet energy at the respawn point. The
	# portal itself flares as the player comes through it.
	_respawn_fade_timer = 0.4
	sprite.modulate = Color(1, 1, 1, 0)
	var rs_fx: Node = _fx()
	if rs_fx != null and rs_fx.has_method("burst"):
		rs_fx.burst(global_position + Vector2(0, -24), Color(0.72, 0.78, 1.0), 24, 260)
		rs_fx.burst(global_position + Vector2(0, -24), Color(1.0, 1.0, 1.0), 10, 180)
	var cp: Node = get_tree().get_first_node_in_group("checkpoint")
	if cp != null and cp.has_method("flare"):
		cp.flare()
	# Re-pin the cloth to the anchor so it does not streak across the map.
	if _cape != null and _cape.has_method("reset_to_anchor"):
		_cape.reset_to_anchor()
	if _sash != null and _sash.has_method("reset_to_anchor"):
		_sash.reset_to_anchor()
	_update_collision_shape()
	_update_hp_label()
	hp_label.text = "HP: %d" % health

func _update_hp_label() -> void:
	hp_label.text = "HP: %d" % health

# ---------------- Juice helpers ----------------
func _squash(s: Vector2, t: float) -> void:
	# Squash & stretch via a multiplier (not by writing sprite.scale
	# directly — _update_animation owns sprite.scale every frame and
	# would fight a tween on it).
	_squash_scale = s
	if _squash_tween != null and _squash_tween.is_valid():
		_squash_tween.kill()
	_squash_tween = create_tween()
	_squash_tween.tween_property(self, "_squash_scale", Vector2.ONE, t).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _play_slash_vfx() -> void:
	# Crescent slash arc in front of the player (white-blue, code-drawn).
	_spawn_arc_vfx(global_position + Vector2(26.0 * facing, -24), 30.0, Color(0.85, 0.95, 1.0, 0.9), 2.4)

func _spawn_arc_vfx(center: Vector2, radius: float, color: Color, arc: float = TAU) -> void:
	# Code-drawn arc (slash / spin circle). No image file.
	if _vfx_container == null:
		return
	var line := Line2D.new()
	line.top_level = true
	line.width = 3.0
	line.default_color = color
	line.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var pts := PackedVector2Array()
	var steps := 18
	var base_angle: float = 0.0 if facing > 0.0 else PI
	for i in range(steps + 1):
		var a: float = base_angle - arc / 2.0 + arc * float(i) / steps
		pts.append(center + Vector2(cos(a), sin(a)) * radius)
	line.points = pts
	_vfx_container.add_child(line)
	var tw := line.create_tween()
	tw.tween_property(line, "modulate:a", 0.0, 0.18)
	tw.tween_callback(line.queue_free)

func _spawn_shockwave(pos: Vector2) -> void:
	# Ground shockwave for the attack_3 finisher: an expanding ring.
	if _vfx_container == null:
		return
	var ring := Line2D.new()
	ring.top_level = true
	ring.width = 3.0
	ring.default_color = Color(1.0, 0.85, 0.3, 0.9)
	ring.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var pts := PackedVector2Array()
	var steps := 24
	for i in range(steps + 1):
		var a: float = TAU * float(i) / steps
		pts.append(Vector2(cos(a), sin(a)) * 64.0)
	ring.points = pts
	ring.global_position = pos
	ring.scale = Vector2(0.15, 0.15)
	_vfx_container.add_child(ring)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector2.ONE, 0.3)
	tw.parallel().tween_property(ring, "modulate:a", 0.0, 0.3)
	tw.tween_callback(ring.queue_free)
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst"):
		fx.burst(pos, Color(1.0, 0.85, 0.3, 1), 12, 220)
