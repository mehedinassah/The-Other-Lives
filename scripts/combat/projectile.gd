extends Area2D
class_name Projectile

# Phase 2 - a piercing projectile (Arash's Piercing Strike).
# Travels in a straight line, hits every enemy it passes through
# once, then keeps going until it runs out of range. It does not
# stop on the first hit - that is what makes it piercing.
#
# Archer arrows reuse this script with gravity_strength > 0: the arrow arcs,
# tilts along its flight path, stops on the first body it hits
# (terrain or player) instead of piercing. With gravity_strength == 0 and
# velocity_y == 0 the behaviour is exactly the original bolt.

@export var speed: float = 520.0
@export var damage: int = 1
@export var range: float = 600.0
@export var gravity_strength: float = 0.0

# Initial vertical velocity (px/s, + is down). The archer sets this
# when firing so the arc lands on the player. Stays 0 for the bolt.
var velocity_y: float = 0.0

# Body the projectile passes straight through (e.g. the ledge the
# archer stands on, which its own arc dips through on the way down).
# Null for the bolt.
var ignore_body: Node2D = null

var direction: float = 1.0
var _travelled: float = 0.0
var _hit_bodies: Array = []

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	var step: float = speed * delta
	position.x += direction * step
	if gravity_strength > 0.0:
		velocity_y += gravity_strength * delta
		position.y += velocity_y * delta
		rotation = atan2(velocity_y, direction * speed)
	_travelled += step
	if _travelled >= range:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if body == ignore_body:
		return
	if body in _hit_bodies:
		return
	if not body.has_method("take_damage"):
		# Terrain (floor / ledge): only an arcing arrow stops here.
		# The straight bolt never meets terrain (its mask is enemies).
		if gravity_strength > 0.0:
			queue_free()
		return
	_hit_bodies.append(body)
	body.take_damage(damage, direction)
	# An arcing arrow stops on the first thing it hits; the bolt
	# (gravity_strength == 0) keeps piercing.
	if gravity_strength > 0.0:
		queue_free()
