extends Node
class_name GateHoundVisuals
## GateHoundVisuals — owns HOW the Gate Hound looks. Poses heads only;
## it NEVER decides attacks. The boss (gate_hound.gd) is the only
## decision-maker; it calls these pose functions and the visuals script
## tweens the heads through them.
##
## API (Step 4 will use the same calls for the new attacks):
##   update_idle(delta, phase, player_pos, facing, eye_energy)
##       Continuous idle: each head breathes/sways with a DIFFERENT
##       sine phase offset (out of sync); the central head slowly
##       tracks the player; the left head growls (small scale/rotation
##       wobble — the mouth is part of the head sprite, there is no
##       separate jaw). The body has a 1px breathing bob; the tail is
##       part of the Body sprite, so it gets its life from the bob.
##   telegraph_head(which) / strike_head(which) / recover_head(which)
##       Pose ONE head ("central" / "left" / "right"). Telegraph =
##       the head raises slightly + brightens + a red "!" appears
##       above it. Strike = the head lunges toward the player + a
##       quick scale pulse. Recover = the head tweens back to its
##       idle pose. Fire-and-forget (the boss keeps its own timing).
##       A head never moves more than ~30px from its rest position,
##       so it never detaches from its neck visually.
##   feint_head(which) — Phase II+ visual feint ONLY: the head
##       raises briefly (less far, dimmer, orange "!") and recovers
##       on its own after ~0.3s. The boss calls it on a DECOY head
##       at the same time as the real telegraph; the real head stays
##       raised, brighter and longer, so it is the one to watch.
##   claw_raise() / claw_slam() — the body lean for the Claw Slam:
##       lean back and rise slightly on the wind-up, snap forward
##       and down on the impact. (The claw arm itself is posed by
##       the boss, which owns the ClawArm node.)
##   roar() — all three heads rear back then snap forward, the body
##       expands slightly. Used for the intro / phase transition.
##   hit_flash() / flash(color, dur) — the shader flash (white on hit).
##   set_rage(phase) / set_rage_value(v) — the shader rage tint +
##       outline + embers/mane intensity for the phase.
##   reset_limbs() — all heads back to rest pose (after each attack
##       and on reset_fight).
##
## Safety: every public function guards with is_instance_valid /
## null checks, so it is safe to call even if a head node is missing.

const PHASE_RAGE := [0.0, 0.55, 1.0]  # must match gate_hound.gd PHASE_RAGE

# Idle personality: which head tracks the player, which one growls.
const TRACK_HEAD := "central"  # The Devourer watches.
const GROWL_HEAD := "left"     # The Howler growls.

# Per-head idle phase offsets (radians) — the heads sway out of sync.
const HEAD_PHASE := {"central": 0.0, "left": 2.1, "right": 4.2}

var size_mult := 1.0  # set by the boss in _apply_size; scales the bob

@onready var visual: Node2D = $"../Visual"
@onready var body: Sprite2D = $"../Visual/Body"
@onready var embers: CPUParticles2D = $"../Visual/Embers"
@onready var mane: CPUParticles2D = $"../Visual/Mane"

var _heads := {}        # "central"/"left"/"right" -> Node2D
var _head_sprites := {} # "central"/"left"/"right" -> Sprite2D
var _rest_pos := {}     # "central"/... -> Vector2 (Visual-local)
var _rest_rot := {}     # "central"/... -> float
var _busy := {}         # "central"/... -> bool (a pose tween owns the head)
var _pose_tweens := {}  # "central"/... -> Tween (killed when re-posed)
var _body_rest_pos := Vector2.ZERO
var _body_rest_rot := 0.0
var _body_tween: Tween = null
var _flash_tween: Tween = null
var _shader: ShaderMaterial = null
var _t := 0.0

func _ready() -> void:
	if visual != null:
		_shader = visual.material as ShaderMaterial
	if body != null and is_instance_valid(body):
		_body_rest_pos = body.position
		_body_rest_rot = body.rotation
	for which in ["central", "left", "right"]:
		var node_name: String = {"central": "CentralHead", "left": "LeftHead", "right": "RightHead"}[which]
		var head: Node2D = visual.get_node_or_null(node_name) if visual != null else null
		if head == null:
			push_warning("GateHoundVisuals: missing head node " + node_name)
			continue
		_heads[which] = head
		var spr: Sprite2D = head.get_node_or_null("HeadSprite") as Sprite2D
		if spr != null:
			_head_sprites[which] = spr
		_rest_pos[which] = head.position
		_rest_rot[which] = head.rotation
		_busy[which] = false

# ======================= Idle =======================
func update_idle(delta: float, phase: int, player_pos: Vector2, facing: int, eye_energy: float) -> void:
	_t += delta
	if visual == null:
		return
	# Breathing: 1px bob on the whole Visual (same feel as the Guardian).
	visual.position.y = round(sin(_t * 1.6) * 1.5 * size_mult)
	var speed := 1.6 * (1.0 + 0.15 * float(clampi(phase, 0, 2)))
	for which in _heads:
		if bool(_busy.get(which, false)):
			continue  # a pose tween owns this head right now
		var head: Node2D = _heads[which]
		if not is_instance_valid(head):
			continue
		var off: float = float(HEAD_PHASE.get(which, 0.0))
		var rest: Vector2 = _rest_pos[which]
		var rot := float(_rest_rot[which]) + sin(_t * speed + off) * 0.05
		var pos := rest + Vector2(0.0, sin(_t * speed * 0.9 + off) * 2.0)
		if which == TRACK_HEAD and player_pos != Vector2.INF:
			# Slowly tilt toward the player's height; the Visual flip
			# already turns the heads to face the player.
			var tilt := clampf((player_pos.y - head.global_position.y) * 0.0006, -0.10, 0.10)
			rot += tilt * float(facing if facing != 0 else 1)
		head.rotation = rot
		head.position = pos
		var spr: Sprite2D = _head_sprites.get(which)
		if spr != null and is_instance_valid(spr):
			if which == GROWL_HEAD:
				# Growl: a small scale pulse + wobble on the head sprite.
				var s := 1.0 + 0.025 * sin(_t * 7.0)
				spr.scale = Vector2(s, s)
				head.rotation += 0.04 * sin(_t * 7.0)
			# The left head brightens while the Howler charges a Howl wave.
			if which == "left":
				var b := 1.0 + eye_energy * 0.4
				spr.modulate = Color(b, b, b)

# ======================= Per-head poses =======================
func telegraph_head(which: String) -> void:
	var head: Node2D = _heads.get(which)
	if head == null or not is_instance_valid(head):
		return
	_busy[which] = true
	_kill_pose_tween(which)
	var spr: Sprite2D = _head_sprites.get(which)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pose_tweens[which] = tw
	tw.tween_property(head, "position", _rest_pos[which] + Vector2(0, -12), 0.25)
	tw.tween_property(head, "rotation", float(_rest_rot[which]) - 0.06, 0.25)
	if spr != null and is_instance_valid(spr):
		tw.tween_property(spr, "modulate", Color(1.6, 1.6, 1.6), 0.25)
	_warn_head(which, "!", Color(1.0, 0.3, 0.2))

func strike_head(which: String) -> void:
	var head: Node2D = _heads.get(which)
	if head == null or not is_instance_valid(head):
		return
	_busy[which] = true
	_kill_pose_tween(which)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_pose_tweens[which] = tw
	# Local +x is always toward the player: Visual.scale.x carries
	# the facing flip, so a +x lunge reads correctly on both facings.
	tw.tween_property(head, "position", _rest_pos[which] + Vector2(24, 8), 0.09)
	tw.tween_property(head, "rotation", float(_rest_rot[which]) + 0.10, 0.09)
	tw.tween_property(head, "scale", Vector2(1.12, 1.12), 0.09)

func recover_head(which: String) -> void:
	var head: Node2D = _heads.get(which)
	if head == null or not is_instance_valid(head):
		_busy[which] = false
		return
	_kill_pose_tween(which)
	var spr: Sprite2D = _head_sprites.get(which)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pose_tweens[which] = tw
	tw.tween_property(head, "position", _rest_pos[which], 0.25)
	tw.tween_property(head, "rotation", _rest_rot[which], 0.25)
	tw.tween_property(head, "scale", Vector2.ONE, 0.25)
	if spr != null and is_instance_valid(spr):
		tw.tween_property(spr, "modulate", Color.WHITE, 0.25)
		tw.tween_property(spr, "scale", Vector2.ONE, 0.25)
	tw.chain().tween_callback(func() -> void: _busy[which] = false)

# Phase II+ visual feint ONLY — never a combat decision. The head
# raises briefly (less far and dimmer than a real telegraph, orange
# "!" instead of red) and recovers on its own after ~0.3s. The boss
# fires it on a decoy head at the same moment as the real telegraph;
# the real head stays raised, brighter and longer, so the player can
# tell which head is actually attacking. If the head is already busy
# (e.g. still recovering from the previous attack) the feint is
# skipped silently rather than fighting the pose tween.
func feint_head(which: String) -> void:
	var head: Node2D = _heads.get(which)
	if head == null or not is_instance_valid(head):
		return
	if bool(_busy.get(which, false)):
		return
	_busy[which] = true
	_kill_pose_tween(which)
	var spr: Sprite2D = _head_sprites.get(which)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pose_tweens[which] = tw
	tw.tween_property(head, "position", _rest_pos[which] + Vector2(0, -8), 0.15)
	tw.tween_property(head, "rotation", float(_rest_rot[which]) - 0.04, 0.15)
	if spr != null and is_instance_valid(spr):
		tw.tween_property(spr, "modulate", Color(1.25, 1.25, 1.25), 0.15)
	_warn_head(which, "!", Color(1.0, 0.55, 0.2))
	# Hold the raised pose briefly, then recover on our own.
	tw.chain().tween_interval(0.2)
	tw.tween_callback(func() -> void: recover_head(which))

# Claw Slam body lean: wind up leaning back and rising slightly
# (weight onto the back legs), then snap forward and down onto the
# foreleg at the impact. The claw arm itself is posed by the boss.
func claw_raise() -> void:
	if body == null or not is_instance_valid(body):
		return
	_kill_body_tween()
	_body_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_body_tween.tween_property(body, "rotation", _body_rest_rot - 0.05, 0.25)
	_body_tween.tween_property(body, "position", _body_rest_pos + Vector2(0, -4), 0.25)

func claw_slam() -> void:
	if body == null or not is_instance_valid(body):
		return
	_kill_body_tween()
	_body_tween = create_tween().set_parallel().set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	_body_tween.tween_property(body, "rotation", _body_rest_rot + 0.06, 0.10)
	_body_tween.tween_property(body, "position", _body_rest_pos + Vector2(0, 2), 0.10)

func reset_limbs() -> void:
	for which in _heads:
		var head: Node2D = _heads[which]
		_kill_pose_tween(which)
		if head == null or not is_instance_valid(head):
			_busy[which] = false
			continue
		# Stay busy until the rest tween finishes, or update_idle
		# would overwrite the tween every frame.
		_busy[which] = true
		var spr: Sprite2D = _head_sprites.get(which)
		var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_pose_tweens[which] = tw
		tw.tween_property(head, "position", _rest_pos[which], 0.2)
		tw.tween_property(head, "rotation", _rest_rot[which], 0.2)
		tw.tween_property(head, "scale", Vector2.ONE, 0.2)
		if spr != null and is_instance_valid(spr):
			tw.tween_property(spr, "modulate", Color.WHITE, 0.2)
			tw.tween_property(spr, "scale", Vector2.ONE, 0.2)
		tw.chain().tween_callback(func() -> void: _busy[which] = false)
	if body != null and is_instance_valid(body):
		_kill_body_tween()
		_body_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_body_tween.tween_property(body, "scale", Vector2.ONE, 0.2)
		_body_tween.tween_property(body, "rotation", _body_rest_rot, 0.2)
		_body_tween.tween_property(body, "position", _body_rest_pos, 0.2)

# ======================= Roar =======================
func roar() -> void:
	for which in _heads:
		var head: Node2D = _heads[which]
		if head == null or not is_instance_valid(head):
			continue
		_busy[which] = true
		_kill_pose_tween(which)
		var spr: Sprite2D = _head_sprites.get(which)
		var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_pose_tweens[which] = tw
		# Rear back, then snap forward, then tween back to rest.
		# (Inline the recover here instead of calling recover_head():
		# that would kill this tween from inside its own callback.)
		tw.tween_property(head, "rotation", float(_rest_rot[which]) - 0.22, 0.3)
		tw.parallel().tween_property(head, "position", _rest_pos[which] + Vector2(0, -16), 0.3)
		if spr != null and is_instance_valid(spr):
			tw.parallel().tween_property(spr, "modulate", Color(1.4, 1.4, 1.4), 0.3)
		tw.tween_property(head, "rotation", float(_rest_rot[which]) + 0.12, 0.12)
		tw.parallel().tween_property(head, "position", _rest_pos[which] + Vector2(14, 4), 0.12)
		tw.tween_property(head, "rotation", float(_rest_rot[which]), 0.3)
		tw.parallel().tween_property(head, "position", _rest_pos[which], 0.3)
		tw.parallel().tween_property(head, "scale", Vector2.ONE, 0.3)
		if spr != null and is_instance_valid(spr):
			tw.parallel().tween_property(spr, "modulate", Color.WHITE, 0.3)
			tw.parallel().tween_property(spr, "scale", Vector2.ONE, 0.3)
		tw.tween_callback(func() -> void: _busy[which] = false)
	# The body expands slightly with the roar.
	if body != null and is_instance_valid(body):
		var btw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		btw.tween_property(body, "scale", Vector2(1.08, 1.08), 0.3)
		btw.tween_property(body, "scale", Vector2.ONE, 0.4)

# ======================= Flash / rage =======================
func hit_flash() -> void:
	flash(Color.WHITE, 0.08)

func flash(c: Color, t: float) -> void:
	if _shader == null:
		return
	_shader.set_shader_parameter("flash_color", c)
	_shader.set_shader_parameter("flash", 0.8)
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_method(func(v: float) -> void: _shader.set_shader_parameter("flash", v), 0.8, 0.0, t)

func set_rage(phase: int) -> void:
	set_rage_value(float(PHASE_RAGE[clampi(phase, 0, 2)]))

func set_rage_value(v: float) -> void:
	if _shader != null:
		_shader.set_shader_parameter("rage", v)
		_shader.set_shader_parameter("outline_color", Color(1.0, 0.45, 0.1).lerp(Color(0.9, 0.05, 0.15), v))
	if embers != null and is_instance_valid(embers):
		embers.amount = int(lerpf(8.0, 70.0, v))
	if mane != null and is_instance_valid(mane):
		mane.emitting = v > 0.3
		mane.amount = maxi(1, int(lerpf(0.0, 40.0, v)))

# ======================= Helpers =======================
func _kill_pose_tween(which: String) -> void:
	var tw: Tween = _pose_tweens.get(which)
	if tw != null and tw.is_valid():
		tw.kill()
	_pose_tweens[which] = null

func _kill_body_tween() -> void:
	if _body_tween != null and _body_tween.is_valid():
		_body_tween.kill()
	_body_tween = null

func _warn_head(which: String, txt: String, color: Color) -> void:
	var head: Node2D = _heads.get(which)
	if head == null or not is_instance_valid(head):
		return
	var scene := get_tree().current_scene
	if scene == null:
		return
	var spr: Sprite2D = _head_sprites.get(which)
	var half_h := 30.0
	if spr != null and is_instance_valid(spr) and spr.texture != null and visual != null:
		half_h = spr.texture.get_height() * 0.5 * absf(visual.scale.y)
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 40)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.z_index = 100
	scene.add_child(l)
	l.global_position = head.global_position + Vector2(-10, -half_h - 30)
	var tw := l.create_tween().set_parallel()
	tw.tween_property(l, "global_position:y", l.global_position.y - 24, 0.5)
	tw.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)
