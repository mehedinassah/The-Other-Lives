extends Area2D
class_name SpikeTrap

# Spike trap (Chapter 1, small hazard).
#
# A floor plate that is clearly MARKED (rusty, discoloured tile with a
# red stripe) so the trap is fair. When the player steps on it, a click
# sounds and the spikes pop up after trigger_delay (0.4s) - the player
# must keep moving or jump over the plate. The spikes deal damage 1 to
# anyone standing on the plate when they fire, and to anyone who walks
# onto them while they are up. After ~1s the spikes retract and the
# trap re-arms (repeating trap, not one-shot). If the player is still
# standing on the plate when it re-arms, it fires again.
#
# Damage goes through the player's own take_damage, so dodge / block /
# i-frames still apply. All helper calls (ImpactFX, SFX) are guarded.

@export var trigger_delay: float = 0.4
@export var damage: int = 1
@export var up_time: float = 1.0
@export var rearm_delay: float = 0.5

var state: String = "armed"
var spikes_up: bool = false
var fire_count: int = 0

var _timer: float = 0.0
var _rise_t: float = 0.0
var _hit_bodies: Array = []
var _spikes_initial_pos: Vector2 = Vector2(0, -16)

@onready var plate_visual: Sprite2D = $PlateVisual
@onready var spikes_visual: Sprite2D = $SpikesVisual

func _ready() -> void:
	add_to_group("resettable")
	# Fallback textures if the scene was built without them: a missing
	# import must never break the script at load.
	if plate_visual != null and plate_visual.texture == null:
		var plate_tex: Texture2D = load("res://assets/sprites/hazards/spike_plate.png")
		if plate_tex != null:
			plate_visual.texture = plate_tex
	if spikes_visual != null and spikes_visual.texture == null:
		var spikes_tex: Texture2D = load("res://assets/sprites/hazards/spikes.png")
		if spikes_tex != null:
			spikes_visual.texture = spikes_tex
	if spikes_visual != null:
		spikes_visual.visible = false
		_spikes_initial_pos = spikes_visual.position
	body_entered.connect(_on_body_entered)


## Level-reset entry point (called when the player respawns at a
## checkpoint). Back to armed and retracted, ready to pop up again.
## Idempotent: an armed trap is unchanged. If the player is still
## standing on the plate, it starts arming at once, as usual.
func reset_to_initial() -> void:
	state = "armed"
	spikes_up = false
	_timer = 0.0
	_rise_t = 0.0
	_hit_bodies.clear()
	if spikes_visual != null:
		spikes_visual.visible = false
		spikes_visual.position = _spikes_initial_pos
	for body in get_overlapping_bodies():
		if body.is_in_group("player"):
			_start_arming()
			break

func _fx() -> Node:
	return get_tree().get_first_node_in_group("impact_fx")

func _sfx() -> Node:
	return get_tree().get_first_node_in_group("sfx")

func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	if state == "armed":
		_start_arming()
	elif state == "up":
		_damage_body(body)

func _start_arming() -> void:
	state = "arming"
	_timer = trigger_delay
	# The click that warns the player: spikes are coming.
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_click"):
		sfx.play_click()

func _physics_process(delta: float) -> void:
	match state:
		"arming":
			_timer -= delta
			if _timer <= 0.0:
				_fire()
		"up":
			_timer -= delta
			# Spikes rise fast out of the plate over the first 0.08s.
			if _rise_t < 0.08:
				_rise_t += delta
				var f: float = clampf(_rise_t / 0.08, 0.0, 1.0)
				if spikes_visual != null:
					spikes_visual.position.y = -16.0 + (1.0 - f) * 12.0
			if _timer <= 0.0:
				_retract()
		"cooling":
			_timer -= delta
			if _timer <= 0.0:
				state = "armed"
				# Still standing on the plate? The trap fires again.
				for body in get_overlapping_bodies():
					if body.is_in_group("player"):
						_start_arming()
						break

func _fire() -> void:
	state = "up"
	_timer = up_time
	_rise_t = 0.0
	spikes_up = true
	fire_count += 1
	_hit_bodies.clear()
	if spikes_visual != null:
		spikes_visual.visible = true
		spikes_visual.position.y = -4.0
	# Damage anyone already standing on the plate.
	for body in get_overlapping_bodies():
		_damage_body(body)

func _retract() -> void:
	state = "cooling"
	_timer = rearm_delay
	spikes_up = false
	_hit_bodies.clear()
	if spikes_visual != null:
		spikes_visual.visible = false

func _damage_body(body: Node2D) -> void:
	if body in _hit_bodies:
		return
	if not body.has_method("take_damage"):
		return
	_hit_bodies.append(body)
	var from_direction: float = 1.0
	if body.global_position.x < global_position.x:
		from_direction = -1.0
	body.take_damage(damage, from_direction)
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst"):
		fx.burst(body.global_position + Vector2(0, -24), Color(1, 0.3, 0.3, 1), 10, 180.0)
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_hit"):
		sfx.play_hit()
