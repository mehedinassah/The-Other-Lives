extends Area2D
class_name Climbable

# Stage 1 (2026-12-09) — reusable vertical-traversal component.
#
# A Climbable is an Area2D the player can climb: a rigid wooden ladder
# or a hanging chain. Both are instances of THIS script/scene with
# different type/config, never different scripts. The player
# (scripts/player/player.gd) registers itself on body_entered/exited
# and owns the climbing state; this node only defines the geometry,
# the climb speed, the dismount points and the visuals.
#
# Geometry: the node sits at the CENTRE of the climbable. climb_length
# is the full vertical span; top_y()/bottom_y() are world Y of the
# ends. The player snaps to global_position.x while climbing and is
# clamped between the ends. top_dismount_offset is added to the top
# point when the player climbs off the top — the level designer picks
# the side (toward the floor the player steps onto) and the Y so the
# feet land exactly on that floor. bottom_dismount_offset works the
# same way at the bottom (default (0, 0): feet on the floor below).
#
# Ladder vs chain: a ladder is rigid (two rails + rungs, no sway). A
# chain is a vertical stack of the existing haunted_chain.png links
# hung from a top anchor ring, and its visual container sways a few
# degrees around the top anchor — the collision area never moves, so
# the sway is visual only and can never push the player into a wall.
#
# Reset compatibility: a Climbable has no breakable state, so
# reset_to_initial() is a no-op — but it exists and the node is in
# group "resettable", so a future breakable chain (or a chain the
# player can cut) can reset through the same group the player respawn
# already iterates, exactly like SpikeTrap.

enum ClimbType { LADDER, CHAIN }

@export var climb_type: int = ClimbType.LADDER
@export var climb_length: float = 200.0
@export var climb_width: float = 24.0
@export var climb_speed: float = 120.0
@export var top_dismount_offset: Vector2 = Vector2(40, 24)
@export var bottom_dismount_offset: Vector2 = Vector2(0, 0)
# Chain only: gentle sway of the visual around the top anchor.
@export var sway_amount_deg: float = 3.0
@export var sway_speed: float = 1.2
@export var rail_color: Color = Color(0.42, 0.29, 0.16, 1)
@export var rung_color: Color = Color(0.55, 0.38, 0.2, 1)
@export var chain_tint: Color = Color(0.62, 0.62, 0.72, 1)

const CHAIN_TEX: Texture2D = preload("res://assets/environments/threshold/architecture/haunted_chain.png")

var _visuals: Node2D = null
var _sway_phase: float = 0.0

func top_y() -> float:
	return global_position.y - climb_length * 0.5

func bottom_y() -> float:
	return global_position.y + climb_length * 0.5

func dismount_top_position() -> Vector2:
	return Vector2(global_position.x + top_dismount_offset.x, top_y() + top_dismount_offset.y)

func dismount_bottom_position() -> Vector2:
	return Vector2(global_position.x + bottom_dismount_offset.x, bottom_y() + bottom_dismount_offset.y)

func _ready() -> void:
	add_to_group("resettable")
	# Collision: a plain Area2D rectangle, climb_width wide and
	# climb_length tall, centred on the node. Built here from the
	# exports so every instance only sets numbers in the .tscn.
	var shape := RectangleShape2D.new()
	shape.size = Vector2(climb_width, climb_length)
	var col := CollisionShape2D.new()
	col.name = "ClimbShape"
	col.shape = shape
	add_child(col)
	# Visuals live in a container whose origin is the TOP anchor, so a
	# chain can rotate around the point it hangs from. Children are
	# drawn downward from y = 0 to y = climb_length.
	_visuals = Node2D.new()
	_visuals.name = "Visuals"
	_visuals.position = Vector2(0, -climb_length * 0.5)
	add_child(_visuals)
	if climb_type == ClimbType.CHAIN:
		_build_chain_visuals()
	else:
		_build_ladder_visuals()
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	# Randomise the sway phase so two chains in one level do not swing
	# in lockstep.
	_sway_phase = randf() * TAU

func _build_ladder_visuals() -> void:
	# Two rails + a rung every 16px, code-drawn so no new texture is
	# needed. Colours are the muted browns of the Church Pack wood.
	var rail_w: float = 4.0
	var half_w: float = climb_width * 0.5
	for side in [-1.0, 1.0]:
		var rail := ColorRect.new()
		rail.color = rail_color
		rail.position = Vector2(-half_w if side < 0.0 else half_w - rail_w, 0)
		rail.size = Vector2(rail_w, climb_length)
		_visuals.add_child(rail)
	var rung_count: int = int(climb_length / 16.0)
	for i in range(rung_count + 1):
		var rung := ColorRect.new()
		rung.color = rung_color
		rung.position = Vector2(-half_w + rail_w, float(i) * 16.0)
		rung.size = Vector2(climb_width - rail_w * 2.0, 3.0)
		_visuals.add_child(rung)

func _build_chain_visuals() -> void:
	# One 16x16 chain link every 16px, tinted cold steel. The first
	# link is drawn at 1.5x as the anchor ring the chain hangs from.
	var link_count: int = int(climb_length / 16.0)
	for i in range(link_count + 1):
		var link := Sprite2D.new()
		link.texture = CHAIN_TEX
		link.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		link.modulate = chain_tint
		link.position = Vector2(0, float(i) * 16.0 + 8.0)
		# Links drawn at 1.5x overlap slightly, so the chain reads as
		# one continuous run instead of separate dots; the first link
		# is bigger still, as the anchor ring it hangs from.
		link.scale = Vector2(2.0, 1.5) if i == 0 else Vector2(1.5, 1.5)
		_visuals.add_child(link)

func _process(delta: float) -> void:
	if climb_type != ClimbType.CHAIN or _visuals == null:
		return
	# Gentle sway around the top anchor. Small on purpose (a few
	# degrees): the player snaps to the chain's X, so a wide swing
	# would read as the chain leaving the player behind.
	_sway_phase += delta * sway_speed
	_visuals.rotation = deg_to_rad(sway_amount_deg) * sin(_sway_phase)

func reset_to_initial() -> void:
	# No breakable state yet — the method exists so the respawn reset
	# group already covers this node if a breakable chain is added.
	pass

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("register_climbable"):
		body.register_climbable(self)

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("unregister_climbable"):
		body.unregister_climbable(self)
