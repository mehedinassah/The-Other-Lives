extends Node2D
class_name RunePuzzle

# The Rune Sequence puzzle (Chapter 1, Zone B — design doc §6, Puzzle 1).
# A stone door blocks the route. Four glowing runes flank it. Above the
# door, a faded mural shows the same four runes in the order they must
# be hit — except one slot is worn away. The player works the order out
# from the torches, then hits the runes with the sword, in order.
#
# THE MURAL + TORCH RULE (read this before placing the puzzle):
#   correct_order lists the four rune INDICES (0-3) in the order the
#   player must hit them. torch_count (1-4) is the 1-based POSITION in
#   that order whose mural slot is worn away. The mural shows the other
#   three runes in their slots and a "?" in the worn slot; the missing
#   rune is the one rune index not shown anywhere else, and it belongs
#   in the worn slot.
#   Example: correct_order = [2, 0, 3, 1], torch_count = 3
#     -> mural shows [rune 2, rune 0, ?, rune 1]
#     -> the room has 3 LIT torches (the clue that slot 3 is worn)
#     -> the missing rune is rune 3 (the only one not shown)
#     -> full order: hit rune 2, rune 0, rune 3, rune 1.
#   Level design rule: place exactly torch_count LIT torches in the
#   room and set torch_count to match them. Unlit torches do not count.
#
# Feedback: a correct hit lights the rune brighter and chimes. A wrong
# hit resets ALL four runes (dull sound) and the player tries again —
# no health loss, no lockout. When all four are hit in order, the door
# opens permanently (slides down into the floor and stays open).
#
# Reuse: instance this scene, set correct_order / torch_count /
# door_path, and place the matching number of lit torches nearby.
# Chapter 1 is sword-only (no Arash), so runes only react to the sword.

@export var correct_order: Array[int] = [2, 0, 3, 1]
@export var torch_count: int = 3
@export var door_path: NodePath = ^"Door"

# Rune index i (0-3) uses texture rune_{i+1}.png (files are 1-based).
const RUNE_TEXTURE_PATHS: Array[String] = [
	"res://assets/sprites/puzzles/rune_1.png",
	"res://assets/sprites/puzzles/rune_2.png",
	"res://assets/sprites/puzzles/rune_3.png",
	"res://assets/sprites/puzzles/rune_4.png",
]

var progress: int = 0
var solved: bool = false
var door_open: bool = false

var _runes: Array = []
var _door: StaticBody2D = null
var _door_shape: CollisionShape2D = null
var _door_visual: Sprite2D = null
var _door_visual_start_y: float = -64.0
var _door_tween: Tween = null
var _mural_slots: Array = []
var _mural_marks: Array = []

func _ready() -> void:
	add_to_group("resettable")
	_validate_exports()
	_collect_runes()
	_resolve_door()
	_build_mural()

func reset_to_initial() -> void:
	# Level reset (player respawn): the puzzle is unsolved again and
	# the door is CLOSED and solid — the player must re-solve it.
	# Idempotent (a never-solved puzzle just re-asserts its start
	# state) and safe mid-animation: a door still sliding down is
	# stopped and put back before it can finish opening.
	if _door_tween != null and _door_tween.is_valid():
		_door_tween.kill()
	_door_tween = null
	progress = 0
	solved = false
	door_open = false
	for rune in _runes:
		if rune != null and rune.has_method("reset_to_initial"):
			rune.reset_to_initial()
		elif rune != null and rune.has_method("set_lit"):
			rune.set_lit(false)
	if _door_shape != null:
		_door_shape.set_deferred("disabled", false)
	if _door_visual != null:
		_door_visual.visible = true
		_door_visual.position.y = _door_visual_start_y
		_door_visual.modulate = Color(1, 1, 1, 1)

func _validate_exports() -> void:
	# A bad order must never break the puzzle: fall back to 0,1,2,3.
	var ok: bool = correct_order.size() == 4
	if ok:
		var seen: Dictionary = {}
		for value in correct_order:
			if value < 0 or value > 3 or seen.has(value):
				ok = false
				break
			seen[value] = true
	if not ok:
		push_warning("RunePuzzle: correct_order %s is invalid (need 4 unique indices 0-3); using [0, 1, 2, 3]." % str(correct_order))
		correct_order = [0, 1, 2, 3]
	torch_count = clampi(torch_count, 1, 4)

func _collect_runes() -> void:
	for i in range(4):
		var rune: Node = get_node_or_null("Rune%d" % i)
		if rune == null:
			push_warning("RunePuzzle: missing child Rune%d." % i)
			continue
		if rune.has_signal("hit"):
			rune.hit.connect(_on_rune_hit)
		_runes.append(rune)

func _resolve_door() -> void:
	_door = get_node_or_null(door_path) as StaticBody2D
	if _door == null:
		push_warning("RunePuzzle: door not found at %s." % str(door_path))
		return
	_door_shape = _door.get_node_or_null("CollisionShape2D") as CollisionShape2D
	_door_visual = _door.get_node_or_null("Visual") as Sprite2D
	if _door_visual != null:
		_door_visual_start_y = _door_visual.position.y

func _rune_texture(index: int) -> Texture2D:
	# Loaded at runtime and guarded: a missing import leaves the mural
	# slot with whatever texture the scene gave it, never a load error.
	if index < 0 or index >= RUNE_TEXTURE_PATHS.size():
		return null
	var path: String = RUNE_TEXTURE_PATHS[index]
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D

func _build_mural() -> void:
	# The mural shows the order with the torch_count-th slot worn away.
	# Slot i shows correct_order[i], except slot torch_count - 1, which
	# shows "?" and no rune.
	var worn: int = torch_count - 1
	for i in range(4):
		var slot: Sprite2D = get_node_or_null("Mural/Slot%d" % i) as Sprite2D
		var mark: Label = get_node_or_null("Mural/Slot%d/Worn" % i) as Label
		_mural_slots.append(slot)
		_mural_marks.append(mark)
		if slot == null:
			continue
		if i == worn:
			slot.texture = null
			if mark != null:
				mark.visible = true
		else:
			var tex: Texture2D = _rune_texture(correct_order[i])
			if tex != null:
				slot.texture = tex
			if mark != null:
				mark.visible = false

func _on_rune_hit(index: int) -> void:
	if solved:
		return
	if index < 0 or index > 3:
		return
	if index == correct_order[progress]:
		_set_rune_lit(index, true)
		progress += 1
		_play_chime()
		_fx_burst(_rune_position(index), Color(0.72, 0.78, 1.0))
		if progress >= 4:
			_solve()
	else:
		_reset_all()

func _set_rune_lit(index: int, value: bool) -> void:
	for rune in _runes:
		if rune != null and rune.get("rune_index") == index and rune.has_method("set_lit"):
			rune.set_lit(value)

func _rune_position(index: int) -> Vector2:
	for rune in _runes:
		if rune != null and rune.get("rune_index") == index:
			return (rune as Node2D).global_position + Vector2(0, -24)
	return global_position

func _reset_all() -> void:
	# Wrong hit: every rune goes dark again, dull sound, try again.
	# No health loss, no lockout — the puzzle is about observation.
	progress = 0
	for rune in _runes:
		if rune != null and rune.has_method("set_lit"):
			rune.set_lit(false)
	_play_dull()

func _solve() -> void:
	solved = true
	_open_door()

func _open_door() -> void:
	# Permanent: the collision is disabled at once, the stone slides
	# down into the floor and fades, and nothing ever re-enables it.
	door_open = true
	if _door_shape != null:
		_door_shape.set_deferred("disabled", true)
	if _door_visual != null:
		var start_y: float = _door_visual.position.y
		_door_tween = create_tween()
		_door_tween.set_parallel(true)
		_door_tween.tween_property(_door_visual, "position:y", start_y + 128.0, 0.8)
		_door_tween.tween_property(_door_visual, "modulate:a", 0.0, 0.8)
		_door_tween.chain().tween_callback(_door_visual.hide)
	_play_door_sound()
	_fx_burst(global_position + Vector2(0, -64), Color(0.72, 0.78, 1.0))

# --- Test / level helpers ---

func is_solved() -> bool:
	return solved

func is_door_open() -> bool:
	return door_open

func lit_count() -> int:
	var count: int = 0
	for rune in _runes:
		if rune != null and bool(rune.get("is_lit")):
			count += 1
	return count

func is_rune_lit(index: int) -> bool:
	for rune in _runes:
		if rune != null and rune.get("rune_index") == index:
			return bool(rune.get("is_lit"))
	return false

func worn_slot() -> int:
	# 0-based mural slot that is worn away (torch_count - 1).
	return torch_count - 1

func is_mural_slot_worn(index: int) -> bool:
	# True when the mural slot at index shows "?" instead of a rune.
	if index < 0 or index >= _mural_marks.size():
		return false
	var mark: Label = _mural_marks[index]
	return mark != null and mark.visible

# --- Guarded helper calls (a missing SFX / ImpactFX never aborts us) ---

func _sfx() -> Node:
	return get_tree().get_first_node_in_group("sfx")

func _fx() -> Node:
	return get_tree().get_first_node_in_group("impact_fx")

func _play_chime() -> void:
	# Bright ring for a correct hit. A dedicated chime is wanted later;
	# play_parry is the closest existing sound (see report).
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_chime"):
		sfx.play_chime()

func _play_dull() -> void:
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_block"):
		sfx.play_block()

func _play_door_sound() -> void:
	var sfx: Node = _sfx()
	if sfx != null and sfx.has_method("play_rumble"):
		sfx.play_rumble()

func _fx_burst(pos: Vector2, color: Color) -> void:
	var fx: Node = _fx()
	if fx != null and fx.has_method("burst"):
		fx.burst(pos, color, 14, 220.0)
