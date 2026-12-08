extends Node
class_name Transformation

# Phase 2 - generic transformation manager.
# Holds Vessel energy and the current bound identity. The player
# controller asks this node to transform / revert and reads the
# current identity for speed, attack and sprites.
#
# Vessel energy: max 100. Transforming costs energy, staying
# transformed drains it, running out forces a revert. In base form
# energy regenerates. After reverting there is a 1 second cooldown.
#
# Identities are built in code in _ready() (Arash first). Adding a
# new identity means adding one builder here - no .tres file, no
# made-up uid, no global class registration to go stale. The
# player controller never changes when a new identity is added.
# (An earlier .tres version of Arash broke the whole test room on
# a stale import cache, because a failed resource broke the
# Transformation node and froze the player. Never again.)

signal transformed(identity: Resource)
signal reverted

@export var max_energy: float = 100.0
@export var regen_per_second: float = 5.0
@export var revert_cooldown: float = 1.0

var energy: float = 100.0
var current_identity: Resource = null
var identities: Array[Resource] = []
var _cooldown_timer: float = 0.0

func _ready() -> void:
	identities.append(_build_arash())

func _build_arash() -> Resource:
	var data: IdentityData = IdentityData.new()
	data.id = "arash"
	data.display_name = "Arash"
	data.tint = Color(0.3, 0.8, 1, 1)
	data.transform_cost = 20.0
	data.drain_per_second = 8.0
	data.speed = 240.0
	data.attack_name = "Piercing Strike"
	data.attack_damage = 1
	data.attack_cooldown = 0.5
	data.projectile_speed = 520.0
	data.projectile_range = 600.0
	data.projectile_scene = load("res://scenes/combat/piercing_strike.tscn")
	data.idle_texture = load("res://assets/sprites/hero/arash_idle.png")
	data.walk_a_texture = load("res://assets/sprites/hero/arash_walk_a.png")
	data.walk_b_texture = load("res://assets/sprites/hero/arash_walk_b.png")
	data.attack_texture = load("res://assets/sprites/hero/arash_attack.png")
	# Full Arash frame sets (electric-blue recolour of the cleaned hero
	# frames), so no state flickers back to the navy hero while transformed.
	data.idle_frames = [load("res://assets/sprites/hero/arash_idle.png"), load("res://assets/sprites/hero/arash_idle_2.png"), load("res://assets/sprites/hero/arash_idle_3.png"), load("res://assets/sprites/hero/arash_idle_4.png"), load("res://assets/sprites/hero/arash_idle_5.png"), load("res://assets/sprites/hero/arash_idle_6.png")]
	data.walk_frames = [load("res://assets/sprites/hero/arash_walk_a.png"), load("res://assets/sprites/hero/arash_walk_2.png"), load("res://assets/sprites/hero/arash_walk_b.png"), load("res://assets/sprites/hero/arash_walk_4.png"), load("res://assets/sprites/hero/arash_walk_5.png"), load("res://assets/sprites/hero/arash_walk_6.png")]
	data.run_frames = [load("res://assets/sprites/hero/arash_run_1.png"), load("res://assets/sprites/hero/arash_run_2.png"), load("res://assets/sprites/hero/arash_run_3.png"), load("res://assets/sprites/hero/arash_run_4.png"), load("res://assets/sprites/hero/arash_run_5.png"), load("res://assets/sprites/hero/arash_run_6.png")]
	data.jump_texture = load("res://assets/sprites/hero/arash_jump.png")
	data.fall_texture = load("res://assets/sprites/hero/arash_fall.png")
	data.hurt_texture = load("res://assets/sprites/hero/arash_hurt.png")
	data.dead_texture = load("res://assets/sprites/hero/arash_dead.png")
	data.dodge_texture = load("res://assets/sprites/hero/arash_dodge.png")
	data.crouch_texture = load("res://assets/sprites/hero/arash_crouch.png")
	# Batch 4 item 1 — Arash dash / spin / block sets (electric-blue
	# recolour of the new hero frames, same mapping as Batch 1).
	data.dash_forward_frames = [load("res://assets/sprites/hero/arash_dash_forward_1.png"), load("res://assets/sprites/hero/arash_dodge.png"), load("res://assets/sprites/hero/arash_dash_forward_3.png")]
	data.dash_back_frames = [load("res://assets/sprites/hero/arash_dash_back_1.png"), load("res://assets/sprites/hero/arash_dash_back_2.png")]
	data.spin_frames = [load("res://assets/sprites/hero/arash_spin_1.png"), load("res://assets/sprites/hero/arash_spin_2.png"), load("res://assets/sprites/hero/arash_spin_3.png"), load("res://assets/sprites/hero/arash_spin_4.png")]
	data.block_start_texture = load("res://assets/sprites/hero/arash_block_start.png")
	data.block_hold_texture = load("res://assets/sprites/hero/arash_block_hold.png")
	data.block_parry_texture = load("res://assets/sprites/hero/arash_block_parry.png")
	return data

func get_identity(id: String) -> Resource:
	for identity in identities:
		if identity != null and identity.id == id:
			return identity
	return null

func is_transformed() -> bool:
	return current_identity != null

func can_transform(identity: Resource) -> bool:
	if identity == null:
		return false
	if is_transformed():
		return false
	if _cooldown_timer > 0.0:
		return false
	return energy >= identity.transform_cost

func transform_to(identity: Resource) -> bool:
	if not can_transform(identity):
		return false
	energy -= identity.transform_cost
	current_identity = identity
	transformed.emit(identity)
	return true

func revert() -> void:
	if not is_transformed():
		return
	current_identity = null
	_cooldown_timer = revert_cooldown
	reverted.emit()

func _process(delta: float) -> void:
	if _cooldown_timer > 0.0:
		_cooldown_timer -= delta
	if is_transformed():
		energy -= current_identity.drain_per_second * delta
		if energy <= 0.0:
			energy = 0.0
			revert()
	else:
		energy = minf(max_energy, energy + regen_per_second * delta)
