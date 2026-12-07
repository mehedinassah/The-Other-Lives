extends Node2D
class_name CollapsingBridge

## A bridge of individual planks over a gap. The player must keep moving.
##
## Each plank is its own StaticBody2D with collision + a sprite. When the
## player stands on a plank it starts breaking:
##   1. CRACKING (crack_time, default 0.3s): the cracked sprite appears and
##      a creak sounds (warning).
##   2. SHAKING (shake_time, default 0.5s): the plank rattles side to side.
##   3. FALLING: collision is disabled (deferred, so physics stays clean)
##      and the plank visibly drops and fades out.
## Fallen planks stay fallen until reset() is called — the level / a
## checkpoint calls reset() when the player respawns, so a failed crossing
## has a cost but can be retried.
##
## Placement: put this node so its origin Y sits at the floor-top level
## the player walks on (plank tops are flush with the node's origin).
## Planks are centred on the node's X; export plank_count / plank_spacing
## to make different bridges different lengths.
##
## Sounds use only existing SFX methods, guarded with has_method, so a
## missing SFX node never breaks the bridge. If sfx.gd later gains a real
## wood-creak sound, swap play_block() for it in _play_creak().

signal plank_fell(index: int)

const STATE_IDLE := 0
const STATE_CRACKING := 1
const STATE_SHAKING := 2
const STATE_FALLING := 3
const STATE_FALLEN := 4

const PLANK_TEX_PATH := "res://assets/sprites/hazards/plank.png"
const PLANK_CRACKED_TEX_PATH := "res://assets/sprites/hazards/plank_cracked.png"

@export var plank_count: int = 8
@export var plank_width: float = 48.0
@export var plank_spacing: float = 55.0
@export var plank_height: float = 12.0
## Warning time: crack shows + creak sounds.
@export var crack_time: float = 0.3
## Shake time after the crack, before the plank falls.
@export var shake_time: float = 0.5
@export var fall_gravity: float = 900.0
## How far (relative Y) a plank falls before it is hidden as FALLEN.
@export var fall_hide_distance: float = 320.0

var _planks: Array = []
var _player: CharacterBody2D = null
var _plank_tex: Texture2D = null
var _plank_cracked_tex: Texture2D = null


func _ready() -> void:
	add_to_group("resettable")
	_plank_tex = _load_plank_texture(PLANK_TEX_PATH, false)
	_plank_cracked_tex = _load_plank_texture(PLANK_CRACKED_TEX_PATH, true)
	_build_planks()


## Level-reset entry point (called when the player respawns at a
## checkpoint). Same as reset(); kept under this name so the central
## reset can find every hazard by one method name.
func reset_to_initial() -> void:
	reset()


## Restore every plank to its intact state (called by the level /
## checkpoint when the player respawns). Fallen planks never come back
## on their own — only this method brings them back.
func reset() -> void:
	for p in _planks:
		p["state"] = STATE_IDLE
		p["timer"] = 0.0
		p["fall_vel"] = 0.0
		p["fall_timer"] = 0.0
		var body: StaticBody2D = p["body"]
		body.position = p["base_pos"]
		body.rotation = 0.0
		body.visible = true
		var sprite: Sprite2D = p["sprite"]
		sprite.texture = _plank_tex
		sprite.modulate = Color(1, 1, 1, 1)
		var shape: CollisionShape2D = p["shape"]
		shape.set_deferred("disabled", false)


func fallen_plank_count() -> int:
	var n: int = 0
	for p in _planks:
		if p["state"] == STATE_FALLEN:
			n += 1
	return n


func intact_plank_count() -> int:
	var n: int = 0
	for p in _planks:
		if p["state"] == STATE_IDLE:
			n += 1
	return n


func get_plank_state(index: int) -> int:
	if index < 0 or index >= _planks.size():
		return -1
	return _planks[index]["state"]


func is_plank_fallen(index: int) -> bool:
	return get_plank_state(index) == STATE_FALLEN


## True while the plank can still hold the player (collision on).
func is_plank_solid(index: int) -> bool:
	if index < 0 or index >= _planks.size():
		return false
	var shape: CollisionShape2D = _planks[index]["shape"]
	return not shape.disabled


## World position of a plank's top centre (handy for tests / the level).
func plank_top_position(index: int) -> Vector2:
	if index < 0 or index >= _planks.size():
		return global_position
	var body: StaticBody2D = _planks[index]["body"]
	# The plank hangs below the bridge origin: its top is at the origin.
	return body.global_position


func _physics_process(delta: float) -> void:
	# Find the player lazily (the bridge may load before the player).
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	if _player == null:
		return
	# Only a player standing on a plank starts it breaking. is_on_floor()
	# is false while the player jumps/falls through, so leaping over the
	# bridge without landing never triggers a plank.
	if _player.is_on_floor():
		var feet: Vector2 = _player.global_position
		for i in _planks.size():
			var p: Dictionary = _planks[i]
			if p["state"] != STATE_IDLE:
				continue
			var body: StaticBody2D = p["body"]
			var top: Vector2 = body.global_position
			if absf(feet.y - top.y) <= 4.0 and absf(feet.x - top.x) <= plank_width * 0.5 + 10.0:
				_start_breaking(i)


func _process(delta: float) -> void:
	for i in _planks.size():
		var p: Dictionary = _planks[i]
		match p["state"]:
			STATE_CRACKING:
				p["timer"] = float(p["timer"]) - delta
				if float(p["timer"]) <= 0.0:
					p["state"] = STATE_SHAKING
					p["timer"] = shake_time
					_play_crack()
			STATE_SHAKING:
				p["timer"] = float(p["timer"]) - delta
				var body: StaticBody2D = p["body"]
				body.position.x = float(p["base_pos"].x) + randf_range(-2.0, 2.0)
				body.position.y = float(p["base_pos"].y) + randf_range(-1.0, 1.0)
				if float(p["timer"]) <= 0.0:
					_start_falling(i)
			STATE_FALLING:
				p["fall_vel"] = float(p["fall_vel"]) + fall_gravity * delta
				p["fall_timer"] = float(p["fall_timer"]) + delta
				var fbody: StaticBody2D = p["body"]
				fbody.position.y += float(p["fall_vel"]) * delta
				fbody.rotation += 0.9 * delta
				var sprite: Sprite2D = p["sprite"]
				if float(p["fall_timer"]) > 0.5:
					var a: float = clampf(1.0 - (float(p["fall_timer"]) - 0.5) / 0.7, 0.0, 1.0)
					sprite.modulate = Color(1, 1, 1, a)
				if fbody.position.y - float(p["base_pos"].y) >= fall_hide_distance:
					fbody.visible = false
					p["state"] = STATE_FALLEN
					plank_fell.emit(i)


func _build_planks() -> void:
	_planks.clear()
	for i in plank_count:
		var x: float = (float(i) - float(plank_count - 1) / 2.0) * plank_spacing
		var base_pos := Vector2(x, 0.0)
		var body := StaticBody2D.new()
		body.name = "Plank%d" % i
		body.position = base_pos
		body.collision_layer = 1
		body.collision_mask = 0
		add_child(body)

		var rect := RectangleShape2D.new()
		rect.size = Vector2(plank_width, plank_height)
		var shape := CollisionShape2D.new()
		shape.name = "CollisionShape2D"
		# The plank hangs BELOW the bridge origin: its top surface is
		# flush with the origin, so it lines up with the floor the
		# player walks in on (a plank sitting above floor level would
		# be a wall the player walks into).
		shape.position = Vector2(0, plank_height * 0.5)
		shape.shape = rect
		body.add_child(shape)

		var sprite := Sprite2D.new()
		sprite.name = "Visual"
		sprite.texture = _plank_tex
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.position = Vector2(0, plank_height * 0.5)
		# Scale the 48x12 texture to the exported plank size.
		if _plank_tex != null:
			var tex_size: Vector2 = _plank_tex.get_size()
			sprite.scale = Vector2(plank_width / tex_size.x, plank_height / tex_size.y)
		body.add_child(sprite)

		_planks.append({
			"body": body,
			"shape": shape,
			"sprite": sprite,
			"state": STATE_IDLE,
			"timer": 0.0,
			"fall_vel": 0.0,
			"fall_timer": 0.0,
			"base_pos": base_pos,
		})


func _start_breaking(index: int) -> void:
	var p: Dictionary = _planks[index]
	if p["state"] != STATE_IDLE:
		return
	p["state"] = STATE_CRACKING
	p["timer"] = crack_time
	var sprite: Sprite2D = p["sprite"]
	sprite.texture = _plank_cracked_tex
	_play_creak()


func _start_falling(index: int) -> void:
	var p: Dictionary = _planks[index]
	var body: StaticBody2D = p["body"]
	# Snap back to the un-shaken position, then drop. Collision is
	# disabled deferred so the change never lands mid-physics-step.
	body.position = p["base_pos"]
	body.rotation = 0.0
	var shape: CollisionShape2D = p["shape"]
	shape.set_deferred("disabled", true)
	p["state"] = STATE_FALLING
	p["fall_vel"] = 0.0
	p["fall_timer"] = 0.0
	_play_fall_thud()
	_spawn_fall_fx(body.global_position)


func _sfx() -> Node:
	return get_tree().get_first_node_in_group("sfx")


func _play_creak() -> void:
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_creak"):
		sfx.play_creak()


func _play_crack() -> void:
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_crack"):
		sfx.play_crack()


func _play_fall_thud() -> void:
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_thud"):
		sfx.play_thud()


func _spawn_fall_fx(pos: Vector2) -> void:
	var fx: Node = get_tree().get_first_node_in_group("impact_fx")
	if fx != null and fx.has_method("burst"):
		fx.burst(pos, Color(0.57, 0.4, 0.2), 8, 140)


## Load a plank texture, with a code-drawn fallback so a missing import
## can never break the bridge at load time.
func _load_plank_texture(path: String, cracked: bool) -> Texture2D:
	var tex: Texture2D = load(path)
	if tex != null:
		return tex
	var img := Image.create(48, 12, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.57, 0.4, 0.2, 1))
	for x in 48:
		img.set_pixel(x, 0, Color(0.23, 0.15, 0.07, 1))
		img.set_pixel(x, 11, Color(0.41, 0.27, 0.13, 1))
	if cracked:
		for y in range(1, 11):
			img.set_pixel(16 + (y % 3) - 1, y, Color(0.11, 0.07, 0.04, 1))
	return ImageTexture.create_from_image(img)
