extends CharacterBody2D
class_name Flyer

# Gloomwing - flying egg-dropping creature (Chapter 1, Zone C).
# Distinct from the swordsman (ground melee) and the archer (ranged):
# it attacks from above and is only punishable when it dips low.
#
# Behaviour:
#   PATROL - slow horizontal patrol over a zone (~300px wide),
#            ~150-200px above the floor.
#   TRACK  - the player is below it: follow the player's x at ~80 px/s
#            (slower than the player's run speed, so the player can
#            outrun it).
#   TELL   - 0.6s telegraph: screech, dip down ~40px, flash pale.
#   DROP   - release an egg, then...
#   RECOVER- rise slowly for ~1.5s back to patrol height.
#   STAGGER- hit by the sword: brief recoil.
#   DEFEATED- falls to the floor, stays dead until the player respawns
#            at a checkpoint (reset_to_spawn() revives it).
#
# Vulnerability: HP 3. The dip brings it low enough for a jump +
# upward slash to connect. Chapter 1 is sword-only (no Arash), so
# this dip is the flyer's main vulnerability.
#
# It hovers - it does not use floor gravity like the swordsman.
# Its position is driven by a hover spring toward a target height.

const EGG_SCENE: PackedScene = preload("res://scenes/enemies/egg.tscn")

const FLYER_TEX_PATH: String = "res://assets/sprites/enemies/flyer.png"
const FLYER_DOWN_TEX_PATH: String = "res://assets/sprites/enemies/flyer_wings_down.png"
const FLYER_HURT_TEX_PATH: String = "res://assets/sprites/enemies/flyer_hurt.png"
const FLYER_DEAD_TEX_PATH: String = "res://assets/sprites/enemies/flyer_dead.png"

@export var max_health: int = 3
@export var respawn_time: float = 2.0
@export var patrol_speed: float = 40.0
@export var track_speed: float = 80.0
@export var patrol_left: float = 490.0
@export var patrol_right: float = 790.0
# Patrol height. -1 means "use the height this node was placed at".
@export var patrol_y: float = -1.0
@export var tell_time: float = 0.6
@export var dip_amount: float = 40.0
@export var recover_time: float = 1.5
@export var attack_cooldown: float = 2.0
@export var detect_range_x: float = 300.0
@export var attack_range_x: float = 60.0

enum State { PATROL, TRACK, TELL, DROP, RECOVER, STAGGER, DEFEATED }

var health: int = 3
var state: int = State.PATROL
var _state_timer: float = 0.0
var _attack_timer: float = 1.0
var _respawn_timer: float = 0.0
var _spawn_position: Vector2 = Vector2.ZERO
var _patrol_direction: float = 1.0
var _flash_timer: float = 0.0
var _flap_timer: float = 0.0
var _wings_up: bool = true
var _player: Node2D = null
var _screeched: bool = false
var _corpse_settled: bool = false

@onready var visual: Sprite2D = $Visual
@onready var hp_label: Label = $HpLabel
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

var _flyer_tex: Texture2D = null
var _flyer_down_tex: Texture2D = null
var _flyer_hurt_tex: Texture2D = null
var _flyer_dead_tex: Texture2D = null


func _fx() -> Node:
	return get_tree().get_first_node_in_group("impact_fx")


func _sfx() -> Node:
	return get_tree().get_first_node_in_group("sfx")


func _camera_shake(strength: float, duration: float) -> void:
	var camera: Node = get_tree().get_first_node_in_group("camera")
	if camera != null and camera.has_method("shake"):
		camera.shake(strength, duration)


func _load_textures() -> void:
	# A missing import must never break this script at load: textures
	# are loaded at runtime, with a code-generated fallback.
	if ResourceLoader.exists(FLYER_TEX_PATH):
		_flyer_tex = load(FLYER_TEX_PATH)
	if ResourceLoader.exists(FLYER_DOWN_TEX_PATH):
		_flyer_down_tex = load(FLYER_DOWN_TEX_PATH)
	if ResourceLoader.exists(FLYER_HURT_TEX_PATH):
		_flyer_hurt_tex = load(FLYER_HURT_TEX_PATH)
	if ResourceLoader.exists(FLYER_DEAD_TEX_PATH):
		_flyer_dead_tex = load(FLYER_DEAD_TEX_PATH)
	if _flyer_tex == null:
		_flyer_tex = _make_fallback_texture()
	if _flyer_down_tex == null:
		_flyer_down_tex = _flyer_tex
	if _flyer_hurt_tex == null:
		_flyer_hurt_tex = _flyer_tex
	if _flyer_dead_tex == null:
		_flyer_dead_tex = _flyer_down_tex


func _make_fallback_texture() -> Texture2D:
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for y in range(8, 24):
		for x in range(10, 22):
			image.set_pixel(x, y, Color(0.19, 0.2, 0.34, 1))
	for x in range(2, 10):
		image.set_pixel(x, 6 + (10 - x) / 2, Color(0.14, 0.15, 0.26, 1))
	for x in range(22, 30):
		image.set_pixel(x, 6 + (x - 22) / 2, Color(0.14, 0.15, 0.26, 1))
	image.set_pixel(13, 12, Color(0.84, 0.19, 0.19, 1))
	image.set_pixel(18, 12, Color(0.84, 0.19, 0.19, 1))
	return ImageTexture.create_from_image(image)


func _ready() -> void:
	add_to_group("enemy")
	health = max_health
	_spawn_position = global_position
	if patrol_y < 0.0:
		patrol_y = global_position.y
	_load_textures()
	visual.texture = _flyer_tex
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# First attack waits a full cooldown, so a level can place the
	# flyer without it dropping an egg the moment the player arrives.
	_attack_timer = attack_cooldown
	_set_state(State.PATROL, 0.0)
	_update_hp_label()


func _set_state(new_state: int, duration: float) -> void:
	state = new_state
	_state_timer = duration
	if new_state == State.TELL:
		_screeched = false


func stun(duration: float) -> void:
	# Called by a successful player parry. A flying creature cannot
	# be parried in melee, but keep the interface for consistency.
	if state == State.DEFEATED:
		return
	_set_state(State.STAGGER, duration)


func _physics_process(delta: float) -> void:
	if state == State.DEFEATED:
		# Stay dead until the player respawns at a checkpoint: the
		# corpse falls and settles, but never comes back on a timer.
		if _corpse_settled:
			return
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		if not is_on_floor():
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

	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0 and state != State.TELL:
			visual.modulate = Color(1, 1, 1, 1)
	if _state_timer > 0.0:
		_state_timer -= delta
	if _attack_timer > 0.0:
		_attack_timer -= delta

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

	var to_player_x: float = 0.0
	var player_below: bool = false
	if _player != null:
		to_player_x = _player.global_position.x - global_position.x
		# The player is "below" when roughly underneath and lower.
		player_below = _player.global_position.y > global_position.y + 20.0

	var target_y: float = patrol_y
	var target_x_speed: float = 0.0

	match state:
		State.PATROL:
			if global_position.x <= patrol_left:
				_patrol_direction = 1.0
			elif global_position.x >= patrol_right:
				_patrol_direction = -1.0
			target_x_speed = _patrol_direction * patrol_speed
			if player_below and absf(to_player_x) < detect_range_x:
				_set_state(State.TRACK, 0.0)
		State.TRACK:
			var direction: float = 1.0 if to_player_x > 0.0 else -1.0
			target_x_speed = direction * track_speed
			if not player_below or absf(to_player_x) > detect_range_x + 60.0:
				_set_state(State.PATROL, 0.0)
			elif absf(to_player_x) < attack_range_x and _attack_timer <= 0.0:
				_set_state(State.TELL, tell_time)
		State.TELL:
			# Telegraph: hover in place, dip down, flash pale, screech.
			target_y = patrol_y + dip_amount
			target_x_speed = 0.0
			visual.modulate = Color(1.7, 1.7, 1.9, 1)
			if not _screeched:
				_screeched = true
				var sfx: Node = _sfx()
				if sfx != null and sfx.has_method("play_screech"):
					sfx.play_screech()
			if _state_timer <= 0.0:
				visual.modulate = Color(1, 1, 1, 1)
				_drop_egg()
				_set_state(State.DROP, 0.12)
		State.DROP:
			# Brief beat after the release, still low, then recover.
			target_y = patrol_y + dip_amount
			target_x_speed = 0.0
			if _state_timer <= 0.0:
				_set_state(State.RECOVER, recover_time)
		State.RECOVER:
			# Rise slowly back to patrol height. Vulnerable window.
			target_y = patrol_y
			target_x_speed = 0.0
			if _state_timer <= 0.0:
				_attack_timer = attack_cooldown
				_set_state(State.PATROL, 0.0)
		State.STAGGER:
			# Recoil from a hit; hover holds its height.
			target_y = patrol_y
			target_x_speed = move_toward(velocity.x, 0.0, 800.0 * delta)
			if _state_timer <= 0.0:
				_attack_timer = attack_cooldown
				_set_state(State.PATROL, 0.0)

	# Hover spring: pull toward the target height. In RECOVER the
	# rise is slow on purpose (a recovery window for the player).
	var rise_speed: float = 320.0
	if state == State.RECOVER:
		rise_speed = 90.0
	velocity.y = clampf((target_y - global_position.y) * 8.0, -rise_speed, 320.0)
	if state == State.STAGGER:
		velocity.x = target_x_speed
	else:
		velocity.x = target_x_speed

	visual.scale.x = -1.0 if velocity.x < -5.0 else (1.0 if velocity.x > 5.0 else visual.scale.x)
	_update_animation(delta)
	move_and_slide()


func _drop_egg() -> void:
	var egg: Area2D = EGG_SCENE.instantiate()
	egg.global_position = global_position + Vector2(0, 16)
	get_parent().add_child(egg)


func take_damage(amount: int, from_direction: float, heavy: bool = false, launch: bool = false) -> void:
	if state == State.DEFEATED:
		return
	health -= amount
	_update_hp_label()
	visual.modulate = Color(1.8, 1.8, 1.8, 1)
	_flash_timer = 0.12
	# Light hit: small recoil. Heavy hit: strong knockback.
	velocity.x = from_direction * (320.0 if heavy else 160.0)
	# Launch (upward slash): knocked up into the air; the hover
	# spring pulls it back down to patrol height afterwards.
	if launch:
		velocity.y = -160.0
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst") and fx.has_method("hit_stop"):
		fx.burst(global_position, Color(1, 1, 1, 1), 10, 180.0)
		fx.hit_stop(0.08)
	var sfx: Node = _sfx()
	if sfx != null:
		if heavy and sfx.has_method("play_heavy"):
			sfx.play_heavy()
		elif sfx.has_method("play_hit"):
			sfx.play_hit()
	_camera_shake(6.0, 0.15)
	if health <= 0:
		_die()
	else:
		# A hit interrupts the tell / drop and staggers it.
		_set_state(State.STAGGER, 0.5 if heavy else 0.25)


func _die() -> void:
	_set_state(State.DEFEATED, 0.0)
	# Clear any hit flash: the DEFEATED branch returns before the
	# flash timer runs, so a leftover 1.8 modulate would stick on
	# the corpse forever. The dead frame carries the "dead" read
	# itself (crumpled pose, X eyes), so no dark tint is needed.
	visual.modulate = Color(1, 1, 1, 1)
	visual.texture = _flyer_dead_tex
	_update_collision()
	hp_label.text = "Defeated!"
	_grant_kill_gold()

func _grant_kill_gold() -> void:
	var player: Node = get_tree().get_first_node_in_group("player")
	if player != null and player.has_method("add_gold"):
		player.add_gold(1)
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst"):
		fx.burst(global_position, Color(1.0, 0.85, 0.3, 1), 10, 180.0)

func reset_to_spawn() -> void:
	# Called by the player on checkpoint respawn: a killed flyer
	# comes back at its post, alive and at full health.
	_respawn()


func _respawn() -> void:
	health = max_health
	global_position = _spawn_position
	velocity = Vector2.ZERO
	_patrol_direction = 1.0
	visual.texture = _flyer_tex
	visual.modulate = Color(1, 1, 1, 1)
	_attack_timer = attack_cooldown
	_corpse_settled = false
	_set_state(State.PATROL, 0.0)
	_update_collision()
	_update_hp_label()


func _update_collision() -> void:
	# Collision stays on while the defeated flyer is falling so it
	# lands on the floor; it is disabled once it has landed (see the
	# DEFEATED branch in _physics_process) and re-enabled on respawn.
	collision_shape.set_deferred("disabled", false)


func _update_animation(delta: float) -> void:
	# Wing flap: slow while patrolling, frantic during the tell.
	var flap_interval: float = 0.08 if state == State.TELL else 0.18
	_flap_timer -= delta
	if _flap_timer <= 0.0:
		_flap_timer = flap_interval
		_wings_up = not _wings_up
	if state == State.DEFEATED:
		visual.texture = _flyer_dead_tex
	elif state == State.STAGGER:
		visual.texture = _flyer_hurt_tex
	else:
		visual.texture = _flyer_tex if _wings_up else _flyer_down_tex


func _update_hp_label() -> void:
	hp_label.text = "HP: %d" % health
