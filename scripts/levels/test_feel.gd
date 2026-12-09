extends Node2D

# Test-feel scene ambience only: torch flicker, flame animation, fog drift,
# banner sway, magic-light pulse. No gameplay logic lives here.
# Also: flame screen-sync (Overlay flames track the Camera2D, so the
# close-up framing keeps flames on their torches) and two proof screenshots:
# wide at frame 35, then a closer framing, then quit.

const FLAMES := [
	preload("res://assets/environments/threshold/effects/flame_1.png"),
	preload("res://assets/environments/threshold/effects/flame_2.png"),
	preload("res://assets/environments/threshold/effects/flame_3.png"),
	preload("res://assets/environments/threshold/effects/flame_4.png"),
	preload("res://assets/environments/threshold/effects/flame_5.png"),
	preload("res://assets/environments/threshold/effects/flame_6.png"),
]

const SHOT_WIDE := "/home/hatch/workspace/goals/build-the-other-lives-mvp/files/verification-test-feel/05_test_feel_wide.png"
const SHOT_CLOSE := "/home/hatch/workspace/goals/build-the-other-lives-mvp/files/verification-test-feel/06_test_feel_close.png"

# World-space anchor of each Overlay flame (the Overlay layer is
# screen-fixed, so flames are re-projected from these anchors every frame).
const FLAME_ANCHORS := {
	"Torch1Flame": Vector2(270, 276),
	"CandleFlame": Vector2(520, 374),
	"Torch2Flame": Vector2(620, 500),
	"Torch3Flame": Vector2(1010, 466),
}

var _t: float = 0.0
var _flame_frame: int = 0
var _flame_timer: float = 0.0
var _frame: int = 0
var _shot: int = 0
var _flame_base_scale := {}

func _ready() -> void:
	for light in get_tree().get_nodes_in_group("torch_light"):
		light.set_meta("base_energy", light.energy)
		light.set_meta("base_scale", light.texture_scale)
		light.set_meta("phase", randf() * TAU)
	for light in get_tree().get_nodes_in_group("magic_light"):
		light.set_meta("base_energy", light.energy)
		light.set_meta("phase", randf() * TAU)
	for fog in get_tree().get_nodes_in_group("fog"):
		fog.set_meta("base_x", fog.position.x)
		fog.set_meta("drift", randf_range(6.0, 14.0))
	for flame in get_tree().get_nodes_in_group("flame"):
		_flame_base_scale[flame.name] = flame.scale

func _sync_flames() -> void:
	var cam := $Camera2D as Camera2D
	var vp := get_viewport().get_visible_rect().size
	var z: float = cam.zoom.x / 1.5
	for flame in get_tree().get_nodes_in_group("flame"):
		if not FLAME_ANCHORS.has(flame.name):
			continue
		var anchor: Vector2 = FLAME_ANCHORS[flame.name]
		flame.position = (anchor - cam.position) * cam.zoom + vp * 0.5
		flame.scale = _flame_base_scale[flame.name] * z

func _capture(path: String) -> void:
	var img := get_viewport().get_texture().get_image()
	var err := img.save_png(path)
	print("TEST_FEEL shot: ", path, " size=", img.get_size(), " err=", err)

func _process(delta: float) -> void:
	_t += delta
	# Torch flicker: fast irregular-ish wobble around the base energy.
	for light in get_tree().get_nodes_in_group("torch_light"):
		var ph: float = light.get_meta("phase")
		var base_e: float = light.get_meta("base_energy")
		var base_s: float = light.get_meta("base_scale")
		var wobble: float = sin(_t * 7.3 + ph) * 0.5 + sin(_t * 13.7 + ph * 2.0) * 0.3 + sin(_t * 3.1 + ph) * 0.2
		light.energy = base_e * (0.90 + 0.10 * wobble)
		light.texture_scale = base_s * (1.0 + 0.03 * wobble)
	# Magic light: slow breathing pulse.
	for light in get_tree().get_nodes_in_group("magic_light"):
		var ph2: float = light.get_meta("phase")
		var base_e2: float = light.get_meta("base_energy")
		light.energy = base_e2 * (0.85 + 0.15 * sin(_t * 1.7 + ph2))
	# Flames: cycle the 6 frames, ~12 fps, all in sync.
	_flame_timer += delta
	if _flame_timer >= 0.08:
		_flame_timer = 0.0
		_flame_frame = (_flame_frame + 1) % FLAMES.size()
		for flame in get_tree().get_nodes_in_group("flame"):
			flame.texture = FLAMES[_flame_frame]
	# Fog: slow drift to the right, wrap around.
	for fog in get_tree().get_nodes_in_group("fog"):
		var base_x: float = fog.get_meta("base_x")
		var drift: float = fog.get_meta("drift")
		fog.position.x += drift * delta
		if fog.position.x > base_x + 420.0:
			fog.position.x = base_x - 420.0
	# Banner: gentle sway around its top pivot.
	for banner in get_tree().get_nodes_in_group("banner"):
		banner.rotation = 0.035 * sin(_t * 0.9 + 1.0)
	# Overlay flames follow the camera so they stay on their torches.
	_sync_flames()
	# Proof screenshots: wide, then a closer framing, then quit.
	_frame += 1
	if _shot == 0 and _frame >= 35:
		_capture(SHOT_WIDE)
		_shot = 1
		_frame = 0
		var cam := $Camera2D as Camera2D
		cam.position = Vector2(380, 440)
		cam.zoom = Vector2(1.9, 1.9)
	elif _shot == 1 and _frame >= 18:
		_capture(SHOT_CLOSE)
		_shot = 2
		get_tree().quit()
