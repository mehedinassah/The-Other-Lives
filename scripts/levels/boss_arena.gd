extends Node2D
class_name BossArena

# Step 12 - Boss arena orchestration (threshold.tscn, x 45,000-51,200).
#
# Owns the fight lifecycle, not the boss's attacks (those live in
# gate_hound.gd):
#   - The trigger at x 45,600 starts the fight: the arena portcullis
#     drops shut behind the player and the Gate Hound wakes.
#   - Phase changes (boss calls notify_phase_change): the arena
#     darkens briefly and shows a one-line text.
#   - Victory (boss calls notify_defeated, and also emits defeated):
#     the portcullis opens permanently, the Gate's seal glows, and
#     the victory text shows. Walking into the Gate area afterwards
#     shows the text again. notify_defeated() is idempotent, so the
#     direct call and the defeated signal can both fire safely.
#   - Death + respawn: if the player is alive again outside the arena
#     (x < 45,400) while the fight was active, the fight resets - the
#     boss refills and re-arms, the portcullis rises, and crossing the
#     trigger starts the fight again. The boss never stays defeated
#     across a respawn unless the player actually defeated him.
#
# The arena polls the player's position for the reset: the player only
# respawns at Checkpoint 3 (x 44,500), outside the arena, and the
# portcullis + gatehouse wall make leaving alive impossible, so
# "alive and x < 45,400 during a fight" can only mean a respawn.

@export var portcullis_path: NodePath = NodePath("../PortcullisArena")
@export var gate_hound_path: NodePath = NodePath("GateHound")
@export var trigger_path: NodePath = NodePath("BossTrigger")
@export var gate_trigger_path: NodePath = NodePath("GateTrigger")
@export var gate_path: NodePath = NodePath("../Gate")
@export var boss_label_path: NodePath = NodePath("../HUD/BossLabel")
@export var dim_overlay_path: NodePath = NodePath("../HUD/DimOverlay")

const VICTORY_TEXT: String = "Chapter 1 complete — The Threshold is crossed."
const PHASE2_TEXT: String = "The Gate Hound rises in fury."
const PHASE3_TEXT: String = "The Gate Hound unleashes his full strength."

var fight_active: bool = false
var boss_defeated: bool = false

var _text_timer: float = 0.0
var _dim_timer: float = 0.0
var _dim_target: float = 0.0
var _gate_glow: Sprite2D = null
var _gate_glow_pulse: float = 0.0
var _player: Node2D = null

func _ready() -> void:
	add_to_group("boss_arena")
	var trigger: Area2D = get_node_or_null(trigger_path)
	if trigger != null:
		trigger.body_entered.connect(_on_trigger_body_entered)
	var gate_trigger: Area2D = get_node_or_null(gate_trigger_path)
	if gate_trigger != null:
		gate_trigger.body_entered.connect(_on_gate_body_entered)
	# The Gate Hound's defeated signal is a second route into the
	# victory path (it also calls notify_defeated() directly).
	# notify_defeated() is idempotent, so both firing is safe.
	var boss: Node = get_node_or_null(gate_hound_path)
	if boss != null and boss.has_signal("defeated"):
		if not boss.defeated.is_connected(_on_boss_defeated):
			boss.defeated.connect(_on_boss_defeated)
	# The Gate's seal glow: bright blue-white core, generated in code
	# (same pattern as the checkpoint portal). Hidden until victory.
	var gate: Node2D = get_node_or_null(gate_path)
	if gate != null:
		_gate_glow = Sprite2D.new()
		_gate_glow.texture = _make_gate_glow_texture()
		_gate_glow.position = gate.position
		_gate_glow.z_index = 1
		_gate_glow.modulate = Color(0.72, 0.78, 1.0, 0.0)
		add_child(_gate_glow)

func _process(delta: float) -> void:
	if _text_timer > 0.0:
		_text_timer -= delta
		if _text_timer <= 0.0:
			_set_label("")
	if _dim_timer > 0.0:
		_dim_timer -= delta
		if _dim_timer <= 0.0:
			_dim_target = 0.0
	var overlay: ColorRect = get_node_or_null(dim_overlay_path)
	if overlay != null:
		var target_a: float = 0.35 if _dim_target > 0.0 else 0.0
		var a: float = move_toward(overlay.color.a, target_a, delta * 1.5)
		overlay.color = Color(0, 0, 0, a)
	if _gate_glow != null and boss_defeated:
		_gate_glow_pulse += delta
		var ga: float = 0.75 + sin(_gate_glow_pulse * 1.6) * 0.2
		_gate_glow.modulate = Color(0.85, 0.9, 1.0, ga)
	# Death + respawn reset: alive again outside the arena mid-fight.
	if fight_active and not boss_defeated:
		if _player == null:
			_player = get_tree().get_first_node_in_group("player")
		if _player != null and not bool(_player.get("is_dead")) and _player.global_position.x < 45400.0:
			_reset_fight()

func _on_trigger_body_entered(body: Node2D) -> void:
	if fight_active or boss_defeated:
		return
	if not body.is_in_group("player"):
		return
	_start_fight()

func _on_gate_body_entered(body: Node2D) -> void:
	if not boss_defeated:
		return
	if not body.is_in_group("player"):
		return
	_set_label(VICTORY_TEXT)
	_text_timer = 5.0
	var sfx: Node = get_tree().get_first_node_in_group("sfx")
	if sfx != null and sfx.has_method("play_chime"):
		sfx.play_chime()

func _start_fight() -> void:
	fight_active = true
	var gate: Node = get_node_or_null(portcullis_path)
	if gate != null and gate.has_method("close"):
		gate.close()
	var boss: Node = get_node_or_null(gate_hound_path)
	if boss != null and boss.has_method("activate"):
		boss.activate()
	var sfx: Node = get_tree().get_first_node_in_group("sfx")
	if sfx != null and sfx.has_method("play_rumble"):
		sfx.play_rumble()

func _reset_fight() -> void:
	fight_active = false
	var boss: Node = get_node_or_null(gate_hound_path)
	if boss != null and boss.has_method("reset_fight"):
		boss.reset_fight()
	var gate: Node = get_node_or_null(portcullis_path)
	if gate != null and gate.has_method("open_permanently"):
		gate.open_permanently()

func notify_phase_change(phase: int) -> void:
	# The boss roars for 1.5s; darken the arena for the same window.
	_dim_target = 1.0
	_dim_timer = 1.5
	if phase == 2:
		_set_label(PHASE2_TEXT)
	elif phase == 3:
		_set_label(PHASE3_TEXT)
	_text_timer = 2.5
	var sfx: Node = get_tree().get_first_node_in_group("sfx")
	if sfx != null and sfx.has_method("play_chime"):
		sfx.play_chime()

func _on_boss_defeated(_gold_reward: int) -> void:
	# Second route into the victory path (the Gate Hound also calls
	# notify_defeated() directly). Idempotent: a second call is a no-op.
	notify_defeated()

func notify_defeated() -> void:
	if boss_defeated:
		return
	boss_defeated = true
	fight_active = false
	var gate: Node = get_node_or_null(portcullis_path)
	if gate != null and gate.has_method("open_permanently"):
		gate.open_permanently()
	# The Gate's seal activates: bright glow + the Gate brightens.
	if _gate_glow != null:
		_gate_glow.modulate = Color(0.85, 0.9, 1.0, 0.9)
	var gate_sprite: Sprite2D = get_node_or_null(gate_path)
	if gate_sprite != null:
		gate_sprite.modulate = Color(1.5, 1.5, 1.8, 1)
	_set_label(VICTORY_TEXT)
	_text_timer = 5.0
	var sfx: Node = get_tree().get_first_node_in_group("sfx")
	if sfx != null and sfx.has_method("play_checkpoint"):
		sfx.play_checkpoint()

func _set_label(text: String) -> void:
	var label: Label = get_node_or_null(boss_label_path)
	if label != null:
		label.text = text

func _make_gate_glow_texture() -> Texture2D:
	# 96x128 glow sized to the Gate sprite: hot bright core fading to
	# transparent at the edges, blue-white like the checkpoint portal.
	var w: int = 96
	var h: int = 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var dx: float = absf(float(x) - float(w) * 0.5) / (float(w) * 0.5)
			var dy: float = absf(float(y) - float(h) * 0.5) / (float(h) * 0.5)
			var core: float = clampf(1.0 - dx * dx * 2.0, 0.0, 1.0)
			var vert: float = clampf(1.0 - dy * dy * 1.2, 0.0, 1.0)
			var a: float = clampf(core * 0.85 + vert * 0.25, 0.0, 1.0)
			var col: Color = Color(0.72, 0.78, 1.0, a)
			if dx < 0.4 and dy < 0.6:
				col = Color(0.9, 0.93, 1.0, 0.95)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)
