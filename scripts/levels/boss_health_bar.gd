extends CanvasLayer
class_name BossHealthBar
## Long boss health bar for THE GATE HOUND (top-center of the screen).
##
## Layout (1280x720 HUD): ~55% of the viewport width, centred, top
## margin 56px. That puts it clear of "THE GATE / Gold" (top-right,
## x >= 1120) and the controls hint (bottom-left, y >= 648).
##
## Features: boss name above the bar, 3 phase pips (I, II, III) that
## light up as phases advance, notches at 66% and 33%, a red/orange
## fill that shifts colour per phase, a delayed pale-yellow "ghost"
## damage bar that drains ~0.5s after a hit, a small shake on damage,
## a flash on phase change, a fill-up intro, and a fade-out on death.
##
## Wiring: the Gate Hound instantiates this scene (health_bar_scene
## export), calls setup(self), then play_intro() once the roar starts.
## On death the Gate Hound calls fade_out() before queue_free()ing the
## bar (guarded: calling fade_out() twice is safe).

@export var boss_name: String = "THE GATE HOUND"
@export var bar_width_ratio: float = 0.55
@export var bar_height: float = 26.0
@export var top_margin: float = 56.0

# Ghost bar: how long after a hit before it starts draining, and how
# fast it drains (fraction of max HP per second).
@export var ghost_delay: float = 0.5
@export var ghost_drain_rate: float = 0.25

const PHASE_COLORS: Array[Color] = [
	Color(0.85, 0.15, 0.35),  # Phase 1: pink-red
	Color(1.0, 0.45, 0.1),   # Phase 2: orange
	Color(1.0, 0.85, 0.7),   # Phase 3: white-hot
]
# Pixel font for the boss name + phase pips (Batch 2 HUD pass).
# Press Start 2P, SIL OFL 1.1 — see assets/fonts/OFL.txt.
const PIXEL_FONT: Font = preload("res://assets/fonts/PressStart2P-Regular.ttf")
const PIP_LABELS: Array[String] = ["I", "II", "III"]
const NOTCH_RATIOS: Array[float] = [0.66, 0.33]

var _max: int = 1
var _cur: float = 1.0          # real HP, snaps down on damage
var _shown: float = 0.0        # animated fill (intro fill / snap on damage)
var _ghost: float = 0.0        # delayed damage bar, always >= _shown
var _ghost_timer: float = 0.0  # counts down after a hit before ghost drains
var _phase: int = 0            # 0-based (phase 1 = 0)
var _flash: float = 0.0        # 1.0 on phase change, decays to 0
var _shake: float = 0.0        # px amplitude, decays fast
var _alpha: float = 0.0        # overall fade (intro in / death out)
var _intro_playing: bool = false
var _fading_out: bool = false
var _canvas: Control = null

func _ready() -> void:
	layer = 20
	_canvas = Control.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.draw.connect(_draw_bar)
	add_child(_canvas)

## Connect to the boss's signals and snapshot its max HP.
## Takes a Node (duck-typed) so this script parses even before
## gate_hound.gd exists; the Gate Hound exposes max_health,
## health_changed(current, maximum) and phase_changed(new_phase).
func setup(boss: Node) -> void:
	_max = int(maxi(1, boss.get("max_health")))
	_cur = float(_max)
	_shown = 0.0
	_ghost = 0.0
	if boss.has_signal("health_changed"):
		if not boss.health_changed.is_connected(_on_health):
			boss.health_changed.connect(_on_health)
	if boss.has_signal("phase_changed"):
		if not boss.phase_changed.is_connected(_on_phase):
			boss.phase_changed.connect(_on_phase)

## Fade in and fill the bar from 0 to full over ~1.5s.
func play_intro() -> void:
	_intro_playing = true
	_fading_out = false
	var tw := create_tween()
	tw.tween_property(self, "_alpha", 1.0, 0.4)
	var fill := create_tween().set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	fill.tween_property(self, "_shown", float(_max), 1.5)
	fill.tween_callback(func() -> void: _intro_playing = false)

## Fade out over ~0.6s, then remove the bar. Safe to call twice, and
## safe to call before play_intro() (nothing visible yet anyway).
## NOTE: the free happens in _process once _alpha hits 0, NOT in a
## tween callback — freeing this node from its own tween callback
## segfaults the headless editor/runtime (Godot 4.4.1, reproduced
## 2026-12-07), so the tween only animates _alpha.
func fade_out() -> void:
	if _fading_out:
		return
	_fading_out = true
	var tw := create_tween()
	tw.tween_property(self, "_alpha", 0.0, 0.6)

func _on_health(cur: int, mx: int) -> void:
	_max = int(maxi(1, mx))
	var prev: float = _cur
	_cur = float(clampf(cur, 0, _max))
	if _cur < prev:
		# Damage: real fill snaps down, ghost holds then drains.
		_shake = 4.0
		_ghost_timer = ghost_delay
		if not _intro_playing:
			_shown = _cur
		else:
			_shown = minf(_shown, _cur)
	elif _cur > prev:
		# Heal / reset: fill rises with the real value, ghost follows.
		_shown = maxf(_shown, _cur)
		_ghost = maxf(_ghost, _cur)

func _on_phase(new_phase: int) -> void:
	_phase = int(clampi(new_phase - 1, 0, 2))
	_flash = 1.0

func _process(delta: float) -> void:
	# During the intro the ghost rides on the rising fill (no damage
	# has happened yet, so there is nothing to lag behind).
	if _intro_playing:
		_ghost = _shown
	elif _ghost_timer > 0.0:
		_ghost_timer -= delta
	else:
		_ghost = move_toward(_ghost, _shown, _max * ghost_drain_rate * delta)
	_ghost = clampf(_ghost, _shown, float(_max))
	_flash = maxf(0.0, _flash - delta * 1.5)
	_shake = maxf(0.0, _shake - delta * 20.0)
	if _fading_out and _alpha <= 0.01:
		queue_free()
		return
	if _canvas != null:
		_canvas.queue_redraw()

func _draw_bar() -> void:
	if _canvas == null or _alpha <= 0.01:
		return
	var vp: Vector2 = _canvas.get_viewport_rect().size
	var w: float = vp.x * bar_width_ratio
	var x: float = (vp.x - w) * 0.5 + randf_range(-_shake, _shake)
	var y: float = top_margin + randf_range(-_shake, _shake) * 0.5
	var a: float = _alpha
	var font: Font = PIXEL_FONT
	# Name, left-aligned above the bar.
	_canvas.draw_string(font, Vector2(x, y - 10), boss_name,
		HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color(1, 0.9, 0.8, a))
	# Phase pips (I, II, III), right-aligned at the same height as the name.
	for i in 3:
		var lit: bool = i <= _phase
		var pip_col: Color = Color(1.0, 0.3, 0.2, a) if lit else Color(0.3, 0.3, 0.35, a)
		var pip_x: float = x + w - 96.0 + float(i) * 32.0
		_canvas.draw_rect(Rect2(pip_x, y - 28, 22, 10), pip_col)
		_canvas.draw_string(font, Vector2(pip_x + 5, y - 32), PIP_LABELS[i],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1, 0.9, 0.8, a))
	# Frame + dark backing.
	_canvas.draw_rect(Rect2(x - 4, y - 4, w + 8, bar_height + 8), Color(0.05, 0.02, 0.08, 0.9 * a))
	_canvas.draw_rect(Rect2(x, y, w, bar_height), Color(0.15, 0.05, 0.1, a))
	# Ghost (delayed damage) bar, then the real fill on top.
	var gw: float = w * clampf(_ghost / float(_max), 0.0, 1.0)
	var fw: float = w * clampf(_shown / float(_max), 0.0, 1.0)
	_canvas.draw_rect(Rect2(x, y, gw, bar_height), Color(1.0, 0.9, 0.5, 0.8 * a))
	var fill_col: Color = PHASE_COLORS[_phase].lerp(Color.WHITE, _flash * 0.8)
	fill_col.a = a
	_canvas.draw_rect(Rect2(x, y, fw, bar_height), fill_col)
	_canvas.draw_rect(Rect2(x, y, fw, bar_height * 0.35), Color(1, 1, 1, 0.18 * a))
	# Notches at 66% and 33% (the phase thresholds).
	for r in NOTCH_RATIOS:
		_canvas.draw_rect(Rect2(x + w * r - 2, y - 6, 4, bar_height + 12),
			Color(0.9, 0.8, 0.8, a))

# ---------- Test helpers (read-only state, no gameplay effect) ----------
func get_fill_ratio() -> float:
	return clampf(_shown / float(_max), 0.0, 1.0)

func get_ghost_ratio() -> float:
	return clampf(_ghost / float(_max), 0.0, 1.0)

func get_phase() -> int:
	return _phase + 1

func get_alpha() -> float:
	return _alpha

func get_bar_rect() -> Rect2:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var w: float = vp.x * bar_width_ratio
	return Rect2((vp.x - w) * 0.5, top_margin, w, bar_height)
