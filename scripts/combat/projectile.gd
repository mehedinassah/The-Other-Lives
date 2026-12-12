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
# Tint for the $Visual sprite. Default white = uncoloured. An archer's
# arrow (gravity_strength > 0, tint left default) gets the warm
# gold/amber arrow tint instead; an explicitly set non-white tint is
# always respected as-is (e.g. boss projectiles set it before add_child).
@export var tint: Color = Color(1, 1, 1, 1)

# Warm gold/amber for archer arrows, so they read as distinct from
# Arash's cyan bolt and from the violet egg burst.
const ARROW_TINT: Color = Color(1, 0.8, 0.25, 1)
# Cyan for a reflected arrow, so it reads as Arash's — same family as
# the piercing bolt — and the player can tell it is coming back.
const REFLECT_TINT: Color = Color(0.5, 0.9, 1, 1)

# Initial vertical velocity (px/s, + is down). The archer sets this
# when firing so the arc lands on the player. Stays 0 for the bolt.
var velocity_y: float = 0.0

# Body the projectile passes straight through (e.g. the ledge the
# archer stands on, which its own arc dips through on the way down).
# Null for the bolt.
var ignore_body: Node2D = null

var direction: float = 1.0
# True once this arrow has been parried back. A reflected arrow
# targets enemies (collision_mask 2) instead of the player, and
# deals a flat 1 damage — see reflect() and take_damage(..., reflected).
var is_reflected: bool = false
var _travelled: float = 0.0
var _hit_bodies: Array = []
# Tint actually applied to $Visual (set by _apply_tint). White until then.
var _applied_tint: Color = Color(1, 1, 1, 1)

func _ready() -> void:
	# Level reset (player respawn) frees every live leftover in this
	# group — arrows, boss lasers/fireballs and Arash's bolt are all
	# Projectile instances, so one group covers them all. See the
	# central reset, which queue_frees "hazard_leftover".
	add_to_group("hazard_leftover")
	body_entered.connect(_on_body_entered)
	# Deferred: spawners set gravity_strength / tint right after
	# add_child (the archer sets gravity_strength after the add), so
	# the tint decision must wait until those assignments have landed.
	call_deferred("_apply_tint")

func _apply_tint() -> void:
	var visual: Sprite2D = get_node_or_null("Visual") as Sprite2D
	if visual == null:
		return
	var colour: Color = tint
	if colour == Color(1, 1, 1, 1) and gravity_strength > 0.0:
		# Default-white tint + gravity = an archer's arrow: gold/amber.
		# A bolt (gravity 0) stays white; an explicit tint is respected.
		colour = ARROW_TINT
	_applied_tint = colour
	visual.modulate = colour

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

# Arrow reflect: a perfect parry sends an arcing arrow back at its
# shooter. Reverse the horizontal direction and the vertical velocity
# (the arc is symmetric, so it lands back at the archer's height),
# reset the range, clear the hit list, retarget the mask from the
# player (layer 1) to enemies (layer 2), and re-tint it cyan.
# The archer's ledge (ignore_body) stays ignored so the return arc
# can pass back through it, as the incoming arc did.
func reflect() -> void:
	is_reflected = true
	direction = -direction
	velocity_y = -velocity_y
	_travelled = 0.0
	_hit_bodies.clear()
	collision_mask = 2
	tint = REFLECT_TINT
	_apply_tint()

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
	var result: String = ""
	if body.has_method("take_hit"):
		# Player: take_hit reports the outcome, so a perfect parry
		# can reflect an arcing arrow instead of deleting it.
		# Ranged hit: parrying the arrow reflects it, no caster stun.
		result = body.take_hit(damage, direction, true)
	elif _accepts_reflected(body):
		# Swordsman / archer (and subclasses like the shambler): pass
		# the reflected flag so a reflected arrow deals a flat 1
		# damage (no stun doubling).
		body.take_damage(damage, direction, false, false, is_reflected)
	else:
		body.take_damage(damage, direction)
	if result == "parried" and gravity_strength > 0.0 and not is_reflected:
		reflect()
		return
	# An arcing projectile's hit reads gold: a burst in its own tint
	# (gold/amber for arrows) at the hit point, so an arrow landing
	# looks different from a light sword hit (white) and from the
	# violet egg burst. The straight bolt (gravity 0) keeps the
	# target's own hit sparks and gets no extra burst here.
	if gravity_strength > 0.0:
		_apply_tint()
		if _applied_tint != Color(1, 1, 1, 1):
			var fx: Node = get_tree().get_first_node_in_group("impact_fx")
			if fx != null and fx.has_method("burst"):
				fx.burst(body.global_position + Vector2(0, -24), _applied_tint, 12, 240.0)
	# An arcing arrow stops on the first thing it hits; the bolt
	# (gravity_strength == 0) keeps piercing.
	if gravity_strength > 0.0:
		queue_free()

# True for the swordsman/archer scripts (and subclasses), whose
# take_damage accepts the reflected flag. Checked by script path,
# NOT with `body is Enemy or body is Archer`: naming those classes
# here creates a cyclic load — archer.gd preloads arrow.tscn, which
# attaches this script, which would need archer.gd compiled first —
# and Godot fails the scene with "Parse Error: Busy".
func _accepts_reflected(body: Node2D) -> bool:
	var script: Script = body.get_script() as Script
	while script != null:
		var path: String = script.resource_path
		if path.ends_with("enemies/enemy.gd") or path.ends_with("enemies/archer.gd"):
			return true
		script = script.get_base_script()
	return false
