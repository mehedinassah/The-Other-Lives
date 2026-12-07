extends CharacterBody2D
class_name Player

# Stages 3 + 4 (Master Prompt) - Sword attacks, hit reactions, parry.
#
# Sword attacks (J / left click):
#   - Horizontal slash: the basic swing. Damage 1.
#   - Upward slash: hold W / Up + J on the ground. Damage 1, launches
#     the enemy up into the air, so you can follow up.
#   - Downward slash: J while falling in the air (hold S / Down in air
#     also works). Damage 1, and if it hits you bounce up a little.
#   - Heavy attack: the 3rd hit in a quick combo. Damage 2, big
#     knockback, long stagger. No extra button - keep swinging.
#   - Whiff: if a swing hits nothing, recovery is 0.25s longer.
#     A missed attack leaves you open, so timing matters.
#
# Parry (Stage 4): press block (L / right click) just before an attack
# lands - within 0.18s. A parry takes no damage, shows PARRY!, and
# stuns the swordsman for 1.5s. Block too early and it is just a
# normal block. Crouch ducks under slash / thrust (head height),
# but NOT overhead (it comes down low) - block or dodge that one.
# Jump dodges thrust / slash the same way.
#
# Combat rules from before, still in force:
# - Block: max 1 second per hold, then 1 second cooldown.
# - Dodge: D+Shift right, A+Shift left, through enemies.
#   Dodge before the attack: no damage. Dodge during a swing: half.

@export var speed: float = 220.0
@export var jump_velocity: float = -420.0
@export var acceleration: float = 1400.0
@export var friction: float = 1800.0
@export var attack_cooldown: float = 0.35
@export var attack_duration: float = 0.15
@export var heavy_cooldown: float = 0.6
@export var heavy_duration: float = 0.25
@export var dodge_speed: float = 580.0
@export var dodge_duration: float = 0.25
@export var dodge_cooldown: float = 0.8
@export var block_max_time: float = 1.0
@export var block_cooldown: float = 1.0
@export var parry_window: float = 0.18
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
# Backwards-compatible names used by the old animation code.
const IDLE_TEX: Texture2D = preload("res://assets/sprites/hero/idle_1.png")
const WALK_A_TEX: Texture2D = preload("res://assets/sprites/hero/walk_1.png")
const WALK_B_TEX: Texture2D = preload("res://assets/sprites/hero/walk_4.png")
const ATTACK_TEX: Texture2D = preload("res://assets/sprites/hero/attack1_3.png")

var health: int = 5
var gold: int = 0
var facing: float = 1.0
var is_blocking: bool = false
var is_dodging: bool = false
var is_crouching: bool = false
var is_dead: bool = false
var _cooldown_timer: float = 0.0
var _attack_timer: float = 0.0
var _attack_type: int = AttackType.HORIZONTAL
var _attack_damage: int = 1
var _attack_hit: bool = false
var _combo_count: int = 0
var _combo_timer: float = 0.0
var _dodge_timer: float = 0.0
var _dodge_cooldown_timer: float = 0.0
var _dodge_direction: float = 1.0
var _dodge_was_late: bool = false
var _invuln_timer: float = 0.0
var _flash_timer: float = 0.0
var _block_timer: float = 1.0
var _block_cooldown_timer: float = 0.0
var _was_blocking: bool = false
var _parry_timer: float = 0.0
var _parry_label_timer: float = 0.0
var _half_damage_accum: float = 0.0
var _anim_timer: float = 0.0
var _walk_frame: bool = false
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

func is_attacking() -> bool:
	return _attack_timer > 0.0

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
	if not was_on_floor:
		velocity.y += get_gravity().y * delta
		_fall_velocity = velocity.y

	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta
	if _combo_timer > 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			_combo_count = 0
	if _dodge_cooldown_timer > 0.0:
		_dodge_cooldown_timer -= delta
	if _block_cooldown_timer > 0.0:
		_block_cooldown_timer -= delta
	if _invuln_timer > 0.0:
		_invuln_timer -= delta
	if _land_timer > 0.0:
		_land_timer -= delta
	if _parry_timer > 0.0:
		_parry_timer -= delta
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
		if _attack_timer <= 0.0:
			_end_attack()

	# Phase 2 - transform (F). Costs Vessel energy, drains while
	# transformed, reverts automatically at 0. Press F again to revert.
	if Input.is_action_just_pressed("transform") and not is_blocking and not is_crouching and _has_transformation():
		if transformation.is_transformed():
			transformation.revert()
		else:
			var arash: Resource = transformation.get_identity("arash")
			if arash != null and transformation.transform_to(arash):
				_show_transform_fx(arash)
	_update_vessel_label()

	is_crouching = Input.is_action_pressed("crouch") and is_on_floor() and not is_dodging and not is_blocking
	_update_collision_shape()

	# Block - hold L or right mouse, max 1 second. Pressing block starts
	# the parry window: 0.18s during which a hit is a parry, not a block.
	if Input.is_action_just_pressed("block"):
		_parry_timer = parry_window
	var want_block: bool = Input.is_action_pressed("block") and is_on_floor() and not is_dodging and not is_crouching and _block_cooldown_timer <= 0.0
	if want_block:
		if not _was_blocking:
			_block_timer = block_max_time
		_block_timer -= delta
		if _block_timer <= 0.0:
			is_blocking = false
			_block_timer = block_max_time
			_block_cooldown_timer = block_cooldown
		else:
			is_blocking = true
	else:
		is_blocking = false
		if _was_blocking:
			_block_timer = block_max_time
	_was_blocking = is_blocking
	block_visual.visible = is_blocking
	if is_blocking:
		block_visual.position = Vector2(20.0 * facing, -24.0)
		var remaining: float = clampf(_block_timer / block_max_time, 0.0, 1.0)
		block_visual.modulate = Color(1, 1, 1, 0.4 + 0.6 * remaining)

	if Input.is_action_just_pressed("dodge") and _dodge_cooldown_timer <= 0.0 and is_on_floor() and not is_dodging and not is_blocking and not is_crouching:
		is_dodging = true
		_dodge_timer = dodge_duration
		_dodge_cooldown_timer = dodge_cooldown
		_dodge_direction = facing
		var dodge_input: float = Input.get_axis("move_left", "move_right")
		if dodge_input != 0.0:
			_dodge_direction = 1.0 if dodge_input > 0.0 else -1.0
		_dodge_was_late = _is_any_enemy_striking()
		_set_enemies_passable(true)

	if is_dodging:
		_dodge_timer -= delta
		velocity.x = _dodge_direction * dodge_speed
		if _dodge_timer <= 0.0:
			is_dodging = false
			_set_enemies_passable(false)
	else:
		if Input.is_action_just_pressed("jump") and not is_blocking and not is_crouching:
			if is_on_floor():
				velocity.y = jump_velocity
				_jumps_used = 1
			elif _jumps_used < 2:
				# Double jump: press jump again in mid-air (W / Space / Up,
				# in any combination — they all feed the "jump" action).
				velocity.y = jump_velocity
				_jumps_used = 2
				var dj_fx: Node = _fx()
				if dj_fx != null and dj_fx.has_method("burst"):
					dj_fx.burst(global_position + Vector2(0, -8), Color(0.85, 0.9, 1.0), 10, 160)
				var dj_sfx: Node = _sfx()
				if dj_sfx != null and dj_sfx.has_method("play_jump"):
					dj_sfx.play_jump()
		var direction: float = Input.get_axis("move_left", "move_right")
		if is_blocking or is_crouching:
			velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		elif direction != 0.0:
			var move_speed: float = speed
			if _is_transformed():
				move_speed = transformation.current_identity.speed
			velocity.x = move_toward(velocity.x, direction * move_speed, acceleration * delta)
			facing = 1.0 if direction > 0.0 else -1.0
			sprite.scale.x = facing
		else:
			velocity.x = move_toward(velocity.x, 0.0, friction * delta)

		if Input.is_action_just_pressed("attack") and _cooldown_timer <= 0.0 and not is_blocking and not is_crouching:
			if _is_transformed():
				_fire_identity_attack()
			else:
				_start_attack()

	_was_in_air = not was_on_floor
	move_and_slide()

	if _was_in_air and is_on_floor():
		_land_timer = 0.14 if _fall_velocity > 350.0 else 0.08
		_fall_velocity = 0.0

	_update_animation(delta)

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
	return null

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
	sprite.texture = frames[_anim_frame]

func _update_animation(delta: float) -> void:
	sprite.position = Vector2(0, -24)
	if is_dead:
		sprite.texture = DEAD_TEX
		sprite.position = Vector2(0, -12)
		return
	if _land_timer > 0.0:
		sprite.scale = Vector2(facing * 1.15, 0.85)
		sprite.texture = _identity_texture("idle") if _identity_texture("idle") != null else IDLE_TEX
		return
	sprite.scale = Vector2(facing, 1.0)
	if is_dodging:
		_play_frames(RUN_FRAMES, 0.05, delta, "dodge")
	elif _attack_timer > 0.0:
		if _is_transformed():
			sprite.texture = _identity_texture("attack") if _identity_texture("attack") != null else ATTACK_TEX
		elif _attack_type == AttackType.HEAVY:
			_play_frames(ATTACK2_FRAMES, 0.05, delta, "attack2")
		else:
			_play_frames(ATTACK1_FRAMES, 0.04, delta, "attack1")
	elif _flash_timer > 0.0:
		sprite.texture = HURT_TEX
	elif is_blocking:
		sprite.texture = _identity_texture("idle") if _identity_texture("idle") != null else IDLE_FRAMES[0]
	elif is_crouching:
		sprite.texture = CROUCH_TEX
	elif not is_on_floor():
		sprite.texture = JUMP_TEX if velocity.y < 0.0 else FALL_TEX
	elif absf(velocity.x) > 20.0:
		if _is_transformed():
			_play_frames(WALK_FRAMES, 0.1, delta, "walk")
		else:
			_play_frames(WALK_FRAMES, 0.1, delta, "walk")
	else:
		_play_frames(IDLE_FRAMES, 0.18, delta, "idle")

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

func _start_attack() -> void:
	# Combo: hits within 0.5s of each other count up. The 3rd is heavy.
	if _combo_timer > 0.0:
		_combo_count += 1
	else:
		_combo_count = 1
	_combo_timer = 0.5
	_attack_hit = false
	_hit_bodies.clear()

	# Choose the attack type.
	if _combo_count >= 3:
		_attack_type = AttackType.HEAVY
		_attack_damage = 2
		_cooldown_timer = heavy_cooldown
		_attack_timer = heavy_duration
		sword_area.position = Vector2(32.0 * facing, -24.0)
		sword_visual.rotation_degrees = 0.0
		sword_visual.scale = Vector2(facing * 1.3, 1.3)
	elif not is_on_floor() and velocity.y < 0.0:
		# Rising in the air: upward slash, sword pointing up.
		_attack_type = AttackType.UPWARD
		_attack_damage = 1
		_cooldown_timer = attack_cooldown + 0.05
		_attack_timer = attack_duration
		sword_area.position = Vector2(10.0 * facing, -52.0)
		sword_visual.rotation_degrees = -90.0 * facing
		sword_visual.scale = Vector2(facing, 1.0)
	elif not is_on_floor() and velocity.y > 0.0:
		# Falling in the air: downward slash, sword pointing down.
		_attack_type = AttackType.DOWNWARD
		_attack_damage = 1
		_cooldown_timer = attack_cooldown + 0.05
		_attack_timer = attack_duration
		sword_area.position = Vector2(20.0 * facing, 8.0)
		sword_visual.rotation_degrees = 90.0 * facing
		sword_visual.scale = Vector2(facing, 1.0)
	elif is_on_floor() and Input.is_action_pressed("jump"):
		# Holding W / Up + J on the ground: upward slash, sword up.
		_attack_type = AttackType.UPWARD
		_attack_damage = 1
		_cooldown_timer = attack_cooldown + 0.05
		_attack_timer = attack_duration
		sword_area.position = Vector2(10.0 * facing, -52.0)
		sword_visual.rotation_degrees = -90.0 * facing
		sword_visual.scale = Vector2(facing, 1.0)
	else:
		_attack_type = AttackType.HORIZONTAL
		_attack_damage = 1
		_cooldown_timer = attack_cooldown
		_attack_timer = attack_duration
		sword_area.position = Vector2(28.0 * facing, -24.0)
		sword_visual.rotation_degrees = 0.0
		sword_visual.scale = Vector2(facing, 1.0)

	sword_area.monitoring = true
	sword_visual.visible = true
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

func _on_sword_body_entered(body: Node2D) -> void:
	if body in _hit_bodies:
		return
	if not body.has_method("take_damage"):
		return
	_hit_bodies.append(body)
	_attack_hit = true
	var heavy: bool = _attack_type == AttackType.HEAVY
	var launch: bool = _attack_type == AttackType.UPWARD
	# Stage 5: sparks, hit-stop, sound, shake at the hit point.
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst") and fx.has_method("hit_stop"):
		if heavy:
			fx.burst(body.global_position + Vector2(0, -24), Color(1, 0.85, 0.2, 1), 16, 260.0)
			fx.hit_stop(0.2)
		else:
			fx.burst(body.global_position + Vector2(0, -24), Color(1, 1, 1, 1), 10, 180.0)
			fx.hit_stop(0.08)
	var sfx: Node = _sfx()
	if sfx != null:
		if heavy and sfx.has_method("play_heavy"):
			sfx.play_heavy()
		elif sfx.has_method("play_hit"):
			sfx.play_hit()
	_camera_shake(12.0 if heavy else 6.0, 0.25 if heavy else 0.15)
	# take_damage(amount, from_direction, heavy, launch) on the enemy.
	# Other bodies (if any) just get the basic two arguments.
	if body.has_method("take_damage"):
		body.take_damage(_attack_damage, facing, heavy, launch)
	# Downward slash that connects bounces you up a little.
	if _attack_type == AttackType.DOWNWARD:
		velocity.y = -200.0

func take_damage(amount: int, from_direction: float) -> void:
	if is_dead:
		return
	if _invuln_timer > 0.0:
		return
	# Parry: block pressed within 0.18s of the hit, facing the attacker.
	# No damage, PARRY! shows, and the attacker is stunned for 1.5s.
	if is_blocking and _parry_timer > 0.0 and facing == -from_direction:
		parry_label.text = "PARRY!"
		_parry_label_timer = 0.6
		sprite.modulate = Color(1, 0.9, 0.3, 1)
		_flash_timer = 0.15
		var fx: Node = _fx()
		if fx != null and fx.has_method("burst") and fx.has_method("hit_stop"):
			fx.burst(global_position + Vector2(20.0 * facing, -24), Color(1, 0.85, 0.2, 1), 18, 280.0)
			fx.hit_stop(0.2)
		var sfx: Node = _sfx()
		if sfx != null and sfx.has_method("play_parry"):
			sfx.play_parry()
		_camera_shake(12.0, 0.25)
		_stun_nearest_enemy(1.5)
		return
	if is_dodging:
		if not _dodge_was_late:
			return
		_half_damage_accum += float(amount) * 0.5
		if _half_damage_accum >= 1.0:
			var lost: int = int(_half_damage_accum)
			_half_damage_accum -= float(lost)
			health -= lost
			_update_hp_label()
			sprite.modulate = Color(1, 0.4, 0.4, 1)
			_flash_timer = 0.15
			if health <= 0:
				_die()
		return
	if is_blocking and facing == -from_direction:
		velocity.x = from_direction * 120.0
		var fx: Node = _fx()
		if fx != null and fx.has_method("burst") and fx.has_method("hit_stop"):
			fx.burst(global_position + Vector2(20.0 * facing, -24), Color(0.5, 0.8, 1, 1), 8, 150.0)
			fx.hit_stop(0.05)
		var sfx: Node = _sfx()
		if sfx != null and sfx.has_method("play_block"):
			sfx.play_block()
		return
	health -= amount
	_update_hp_label()
	sprite.modulate = Color(1, 0.4, 0.4, 1)
	_flash_timer = 0.15
	velocity.x = from_direction * 220.0
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst") and fx.has_method("hit_stop"):
		fx.burst(global_position + Vector2(0, -24), Color(1, 0.3, 0.3, 1), 10, 180.0)
		fx.hit_stop(0.08)
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_hurt"):
		sfx.play_hurt()
	_camera_shake(6.0, 0.2)
	if health <= 0:
		_die()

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
	is_dodging = false
	is_blocking = false
	_set_enemies_passable(false)
	_end_attack()
	velocity = Vector2.ZERO
	sprite.texture = DEAD_TEX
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
	_half_damage_accum = 0.0
	_combo_count = 0
	_combo_timer = 0.0
	is_dead = false
	global_position = _spawn_position
	velocity = Vector2.ZERO
	is_dodging = false
	is_blocking = false
	is_crouching = false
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
	_end_attack()
	_invuln_timer = 1.0
	_land_timer = 0.0
	_jumps_used = 0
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
	_update_collision_shape()
	_update_hp_label()
	hp_label.text = "HP: %d" % health

func _update_hp_label() -> void:
	hp_label.text = "HP: %d" % health
