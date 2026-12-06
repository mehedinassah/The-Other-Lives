extends Area2D
class_name Projectile

# Phase 2 - a piercing projectile (Arash's Piercing Strike).
# Travels in a straight line, hits every enemy it passes through
# once, then keeps going until it runs out of range. It does not
# stop on the first hit - that is what makes it piercing.

@export var speed: float = 520.0
@export var damage: int = 1
@export var range: float = 600.0

var direction: float = 1.0
var _travelled: float = 0.0
var _hit_bodies: Array = []

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	var step: float = speed * delta
	position.x += direction * step
	_travelled += step
	if _travelled >= range:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if body in _hit_bodies:
		return
	if not body.has_method("take_damage"):
		return
	_hit_bodies.append(body)
	body.take_damage(damage, direction)
