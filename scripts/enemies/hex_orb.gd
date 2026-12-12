extends Area2D
class_name HexOrb

# The hexer's orb. A slow (220 px/s) magenta projectile on a FIXED
# trajectory: it is fired at the player's position at cast time, with
# slight gravity, and never homes. Moving away after the cast makes it
# miss. Damage 1 on hitting the player, bursts on any floor contact.
#
# It is an Area2D with its own velocity in this script (same pattern
# as the gloomwing's egg). Damage goes through the player's own
# take_damage, so dodge / block / i-frames still apply. It joins
# "hazard_leftover" so a player respawn clears live orbs.

@export var damage: int = 1
@export var gravity_strength: float = 150.0
@export var range: float = 600.0

var velocity: Vector2 = Vector2.ZERO
var ignore_body: Node2D = null

var _travelled: float = 0.0
var _burst: bool = false

@onready var visual: Sprite2D = $Visual

func _ready() -> void:
	add_to_group("hex_orb")
	add_to_group("hazard_leftover")
	visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	body_entered.connect(_on_body_entered)

func _physics_process(delta: float) -> void:
	if _burst:
		return
	velocity.y += gravity_strength * delta
	var step: Vector2 = velocity * delta
	global_position += step
	_travelled += step.length()
	if _travelled >= range or global_position.y > 900.0:
		_burst_at(global_position, null)

func _on_body_entered(body: Node2D) -> void:
	if _burst:
		return
	if body == ignore_body:
		return
	# Anything solid on layer 1 (floor, player) sets it off. Only the
	# player takes damage, and only when the orb touches them directly
	# (the burst itself is not an area attack, unlike the egg).
	_burst_at(global_position, body)

func _burst_at(pos: Vector2, body: Node2D) -> void:
	_burst = true
	var player: Node = get_tree().get_first_node_in_group("player")
	if body == player and player.has_method("take_damage"):
		var direction: float = 1.0 if player.global_position.x >= pos.x else -1.0
		# Ranged hit: parrying the orb must not stun the hexer.
		player.take_damage(damage, direction, true)
	var fx: Node = get_tree().get_first_node_in_group("impact_fx")
	if fx != null and fx.has_method("burst"):
		fx.burst(pos, Color(0.9, 0.5, 1.0, 1), 10, 200.0)
	queue_free()
