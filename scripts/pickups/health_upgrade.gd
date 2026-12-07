extends Area2D
class_name HealthUpgrade

# Permanent max-HP pickup (Chapter 1 high-route reward, secret room).
#
# Walking into it raises the player's max_health from 5 to 6 and refills
# health to 6. It can only ever trigger once: `collected` stays true for
# the life of the scene, and the scene is never reloaded on player death
# (respawn just moves the player), so dying and respawning can never
# re-grant it. If the player somehow already has max_health >= 6, it
# does nothing. All feedback calls are guarded.

var collected: bool = false

var _label_timer: float = 0.0

@onready var sprite: Sprite2D = $Visual
@onready var label: Label = $Label


func _ready() -> void:
	# Fallback texture if the scene was built without one.
	if sprite != null and sprite.texture == null:
		var tex: Texture2D = load("res://assets/sprites/pickups/health_heart.png")
		if tex != null:
			sprite.texture = tex
	if label != null:
		label.visible = false
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _label_timer > 0.0:
		_label_timer -= delta
		if label != null:
			label.modulate.a = clampf(_label_timer / 2.0, 0.0, 1.0)
			if _label_timer <= 0.0:
				label.visible = false
	elif not collected and sprite != null:
		# Gentle bob so it reads as a pickup, not decoration.
		sprite.position.y = sin(Time.get_ticks_msec() / 1000.0 * 2.0) * 3.0


func _on_body_entered(body: Node2D) -> void:
	if collected:
		return
	if not body.is_in_group("player"):
		return
	if int(body.get("max_health")) >= 6:
		return
	collected = true
	body.set("max_health", 6)
	body.set("health", 6)
	if body.has_method("_update_hp_label"):
		body._update_hp_label()
	# Feedback: hide the heart, show the message, chime + gold sparks.
	if sprite != null:
		sprite.visible = false
	# Deferred: setting monitoring inside body_entered is blocked during
	# the in/out signal ("Function blocked during in/out signal").
	set_deferred("monitoring", false)
	if label != null:
		label.text = "Max HP up! 5 -> 6"
		label.modulate.a = 1.0
		label.visible = true
	_label_timer = 2.5
	var sfx: Node = get_tree().get_first_node_in_group("sfx")
	if sfx != null and sfx.has_method("play_chime"):
		sfx.play_chime()
	var fx: Node = get_tree().get_first_node_in_group("impact_fx")
	if fx != null and fx.has_method("burst"):
		fx.burst(global_position, Color(1.0, 0.85, 0.3), 18, 260)
