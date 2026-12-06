extends CharacterBody2D
class_name Enemy

# Phase 1 - One ordinary enemy: a training dummy that stands still.
# It has health, takes sword damage, flashes, falls over when defeated,
# and respawns after a short delay so the player can keep testing.
# No AI movement or attacks yet - those come after the hit feel is right.

@export var max_health: int = 3
@export var respawn_time: float = 2.0

var health: int = 3
var _dead: bool = false
var _respawn_timer: float = 0.0
var _spawn_position: Vector2 = Vector2.ZERO
var _flash_timer: float = 0.0

@onready var visual: ColorRect = $Visual
@onready var hp_label: Label = $HpLabel
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

func _ready() -> void:
	health = max_health
	_spawn_position = global_position
	_update_hp_label()

func _physics_process(delta: float) -> void:
	if _dead:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			_respawn()
		return
	if not is_on_floor():
		velocity.y += get_gravity().y * delta
	else:
		velocity.x = move_toward(velocity.x, 0.0, 800.0 * delta)
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			visual.color = Color(0.85, 0.3, 0.3, 1)
	move_and_slide()

func take_damage(amount: int, from_direction: float) -> void:
	if _dead:
		return
	health -= amount
	_update_hp_label()
	# Flash white, then back to red in _physics_process.
	visual.color = Color(1, 1, 1, 1)
	_flash_timer = 0.12
	# Small knockback away from the attacker.
	velocity.x = from_direction * 160.0
	if health <= 0:
		_die()

func _die() -> void:
	_dead = true
	_respawn_timer = respawn_time
	visual.visible = false
	collision_shape.set_deferred("disabled", true)
	hp_label.text = "Defeated!"

func _respawn() -> void:
	_dead = false
	health = max_health
	global_position = _spawn_position
	velocity = Vector2.ZERO
	visual.visible = true
	visual.color = Color(0.85, 0.3, 0.3, 1)
	collision_shape.set_deferred("disabled", false)
	_update_hp_label()

func _update_hp_label() -> void:
	hp_label.text = "HP: %d" % health
