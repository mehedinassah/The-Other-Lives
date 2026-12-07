extends CharacterBody2D
# Training dummy for scenes/levels/test_level.tscn.
# Stands still and takes hits forever so the new player mechanics
# (attack chains, heavy finisher, launch, spin) can be tested safely.
# - In group "enemy", on collision layer 2, so the player's SwordArea
#   (collision_mask 2) detects it exactly like a real enemy.
# - HP 999: when a hit would drop it to 0 it refreshes to 999 instead
#   of dying. Never moves, attacks, or dies.
# - Each hit flashes white briefly and pops a floating damage number.
# - Never calls the player, so it cannot break if the player is freed
#   or the scene reloads; all node lookups are guarded.

const MAX_HP: int = 999

var hp: int = MAX_HP

var _flash_timer: float = 0.0
var _flashables: Array[CanvasItem] = []
var _hp_label: Label = null


func _ready() -> void:
	_hp_label = get_node_or_null("HpLabel") as Label
	for child_name in ["Post", "Head"]:
		var part: CanvasItem = get_node_or_null(child_name) as CanvasItem
		if part != null:
			_flashables.append(part)
	_update_hp_label()


func _process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			for part in _flashables:
				if is_instance_valid(part):
					part.modulate = Color.WHITE


# Same signature the real enemy uses: the player calls
# take_damage(amount, from_direction, heavy, launch).
# from_direction / heavy / launch are intentionally ignored:
# the dummy never moves, staggers, or gets launched.
func take_damage(amount: int, from_direction: float, heavy: bool = false, launch: bool = false) -> void:
	hp -= maxi(amount, 0)
	if hp <= 0:
		hp = MAX_HP  # Endless dummy: refreshes instead of dying.
	_update_hp_label()
	_flash()
	_spawn_damage_number(amount)


func reset() -> void:
	hp = MAX_HP
	_update_hp_label()


func _update_hp_label() -> void:
	if _hp_label != null and is_instance_valid(_hp_label):
		_hp_label.text = "HP: %d" % hp


func _flash() -> void:
	for part in _flashables:
		if is_instance_valid(part):
			part.modulate = Color(2.5, 2.5, 2.5)
	_flash_timer = 0.1


func _spawn_damage_number(amount: int) -> void:
	if not is_inside_tree():
		return
	var number := Label.new()
	number.text = str(amount)
	number.add_theme_font_size_override("font_size", 22)
	number.add_theme_color_override("font_color", Color(1, 0.9, 0.3))
	number.position = Vector2(randf_range(-18.0, 18.0), -150.0)
	add_child(number)
	var tween: Tween = number.create_tween()
	tween.set_parallel(true)
	tween.tween_property(number, "position:y", -195.0, 0.7)
	tween.tween_property(number, "modulate:a", 0.0, 0.7)
	tween.chain().tween_callback(number.queue_free)
