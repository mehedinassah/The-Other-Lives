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
# To add a new identity: create its IdentityData resource and add
# it to the identities array in the player scene (or here).

signal transformed(identity: IdentityData)
signal reverted

@export var max_energy: float = 100.0
@export var regen_per_second: float = 5.0
@export var revert_cooldown: float = 1.0
# Register identities here (in the player scene). Adding a new one
# is one resource file + one entry in this list.
@export var identities: Array[IdentityData] = []

func get_identity(id: String) -> IdentityData:
	for identity in identities:
		if identity.id == id:
			return identity
	return null

var energy: float = 100.0
var current_identity: IdentityData = null
var _cooldown_timer: float = 0.0

func is_transformed() -> bool:
	return current_identity != null

func can_transform(identity: IdentityData) -> bool:
	if identity == null:
		return false
	if is_transformed():
		return false
	if _cooldown_timer > 0.0:
		return false
	return energy >= identity.transform_cost

func transform_to(identity: IdentityData) -> bool:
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
