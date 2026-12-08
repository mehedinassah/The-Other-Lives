extends StaticBody2D
class_name Portcullis

# Timed portcullis (Chapter 1, small hazard).
#
# A barred iron gate. When closed it is a real barrier (solid
# collision on layer 1, so the player cannot pass). When the linked
# switch is hit, the gate raises for open_time (3s) - collision off,
# the player can walk through - then it lowers again. Hitting the
# switch while it is open resets the timer. If the player is still
# standing under the gate when it would close, closing waits until
# they are clear, so the gate never traps them inside the wall.
#
# open() is called by the switch (or anything else that should open
# the gate). All helper calls are guarded.

@export var open_time: float = 3.0
@export var raise_height: float = 88.0
# Step 12 - arena use (additive; the timed Switch behaviour is
# unchanged). The boss arena's portcullis starts OPEN (raised), drops
# shut when the fight starts, and stays open permanently after victory.
# start_open: begin raised, collision off, never auto-closing.
@export var start_open: bool = false

var is_open: bool = false
var state: String = "closed"
var stay_open: bool = false

var _open_timer: float = 0.0
var _raise_amount: float = 0.0
# Issue 3 (2026-12-08): tall gates. The sprite's closed position is no
# longer assumed to be -48: instances may override Visual's position
# (taller gate = sprite centre further up). _ready records the actual
# closed position and every move is relative to it, so the stock
# 96px gate (base -48) behaves exactly as before.
var _sprite_base_y: float = -48.0

@onready var sprite: Sprite2D = $Visual
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var clear_area: Area2D = $ClearArea

func _ready() -> void:
	add_to_group("resettable")
	if sprite != null:
		_sprite_base_y = sprite.position.y
	# Fallback texture if the scene was built without one.
	if sprite != null and sprite.texture == null:
		var tex: Texture2D = load("res://assets/sprites/hazards/portcullis.png")
		if tex != null:
			sprite.texture = tex
	if start_open:
		# Begin raised and out of the way; the arena drops it shut.
		state = "open"
		is_open = true
		stay_open = true
		_raise_amount = 1.0
		collision_shape.set_deferred("disabled", true)

func reset_to_initial() -> void:
	# Level reset (player respawn): back to the state the instance
	# started in. A timed gate returns to CLOSED and solid; the boss
	# arena's gate (start_open) returns to RAISED and open — exactly
	# the state boss_arena expects after a fight reset (open) and
	# after victory (open permanently), so resetting it can never
	# re-lock a won fight or trap the player behind a shut arena gate.
	# Idempotent and safe mid-raise / mid-lower: the motion state is
	# replaced outright, never left half-way.
	_open_timer = 0.0
	if start_open:
		state = "open"
		is_open = true
		stay_open = true
		_raise_amount = 1.0
		if collision_shape != null:
			collision_shape.set_deferred("disabled", true)
	else:
		state = "closed"
		is_open = false
		stay_open = false
		_raise_amount = 0.0
		if collision_shape != null:
			collision_shape.set_deferred("disabled", false)
	if sprite != null:
		sprite.position.y = _sprite_base_y - raise_height * _raise_amount

func _sfx() -> Node:
	return get_tree().get_first_node_in_group("sfx")

func open() -> void:
	# Re-hittable: opening an already-open gate just resets the timer.
	_open_timer = open_time
	if state == "closed" or state == "closing":
		state = "opening"
		is_open = true
		# Collision changes always go through set_deferred.
		collision_shape.set_deferred("disabled", true)
		var sfx: Node = _sfx()
		if sfx != null and sfx.has_method("play_rumble"):
			sfx.play_rumble()

func open_permanently() -> void:
	# Victory (or a fight reset): raise the gate and keep it raised.
	# Unlike open(), this never auto-closes.
	stay_open = true
	open()

func close() -> void:
	# Drop the gate shut (arena lock). Goes through _try_close on the
	# next frame, so a player standing under it still delays the drop.
	stay_open = false
	if state == "open" or state == "opening":
		state = "open"
		_open_timer = 0.01

func _physics_process(delta: float) -> void:
	match state:
		"opening":
			_raise_amount = move_toward(_raise_amount, 1.0, delta * 4.0)
			if _raise_amount >= 1.0:
				state = "open"
		"open":
			if not stay_open:
				_open_timer -= delta
				if _open_timer <= 0.0:
					_try_close()
		"closing":
			_raise_amount = move_toward(_raise_amount, 0.0, delta * 4.0)
			if _raise_amount <= 0.0:
				state = "closed"
				is_open = false
				collision_shape.set_deferred("disabled", false)
	if sprite != null:
		sprite.position.y = _sprite_base_y - raise_height * _raise_amount

func _try_close() -> void:
	# Never lower the gate onto the player: if they are still under
	# it, wait half a second and check again.
	if clear_area != null:
		for body in clear_area.get_overlapping_bodies():
			if body.is_in_group("player"):
				_open_timer = 0.5
				return
	state = "closing"
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_thud"):
		sfx.play_thud()
