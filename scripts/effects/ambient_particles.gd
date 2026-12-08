extends Node2D
class_name AmbientParticles

# Low-count drifting dust, ash and pale blue-violet motes, each kind with
# its own distinct movement so they never read as one uniform system:
#  - Dust: tiny, irregular, slow mostly-horizontal drift, occasionally
#    rising gently.
#  - Ash: falls slowly with a wide, lazy sideways wander.
#  - Motes: rise gently in small lazy loops, pulsing and fading naturally.
# Particles are tiny code-generated pixels (no file dependency, so a broken
# import can never kill this script). On respawn a particle picks a NEW
# random zone, a new lifetime, a new speed and a new irregular shape, so
# there is no obvious looping pattern. This node sits before the
# Player/Enemy in the scene tree, so particles always draw behind the
# player, enemies and combat effects and can never obscure them.

const DUST_COLOR := Color(0.78, 0.75, 0.69) # warm grey dust
const ASH_COLOR := Color(0.42, 0.42, 0.45)  # dark ash
const MOTE_COLOR := Color(0.72, 0.78, 1.0)  # pale blue-violet mote

@export var dust_count: int = 20
@export var ash_count: int = 18
@export var mote_count: int = 14

# Concentration zones (world-space rects) around the ruined architecture.
# Zone A first (original set), then the Batch 2 Zone B/C dressing props
# (statues + candelabras) so the new dressing feels alive too. Counts
# were raised with the zones so per-zone density stays about the same.
var _zones: Array = [
	Rect2(240, 380, 220, 240),  # gothic window (320, 464)
	Rect2(960, 380, 220, 240),  # altar (1050, 464)
	Rect2(1660, 380, 220, 240), # statue (1750, 464)
	Rect2(2160, 380, 220, 240), # skull column (2250, 464)
	Rect2(520, 420, 200, 200),  # far pillar 1 (600, 561)
	Rect2(1270, 420, 200, 200), # far pillar 2 (1350, 561)
	Rect2(1970, 420, 200, 200), # far pillar 3 (2050, 561)
	Rect2(17670, 380, 220, 240),  # StatueZB1 (17750, 464)
	Rect2(18820, 548, 220, 240),  # CandelabraZB1 (18900, 632)
	Rect2(23620, 548, 220, 240),  # CandelabraZB2 (23700, 632)
	Rect2(24220, 548, 220, 240),  # CandelabraZB3 (24300, 632)
	Rect2(25520, 548, 220, 240),  # CandelabraZB4 (25600, 632)
	Rect2(29720, 380, 220, 240),  # StatueZB2 (29800, 464)
	Rect2(30120, 380, 220, 240),  # StatueZC1 (30200, 464)
	Rect2(36020, -220, 220, 240), # StatueZC2 (36100, -136)
	Rect2(44620, -146, 220, 240), # StatueZC3 (44700, -62)
]

var _particles: Array = []
var _tex_dot: Texture2D   # 2x2 solid (small dust)
var _tex_cross: Texture2D # 3x3 plus shape (motes)
var _tex_chunk: Texture2D # 3x3 with a corner missing (irregular ash/dust)

func _ready() -> void:
	_tex_dot = _make_tex([[1, 1], [1, 1]])
	_tex_cross = _make_tex([[0, 1, 0], [1, 1, 1], [0, 1, 0]])
	_tex_chunk = _make_tex([[1, 1, 0], [1, 1, 1], [1, 1, 1]])
	for i in range(dust_count):
		_spawn("dust")
	for i in range(ash_count):
		_spawn("ash")
	for i in range(mote_count):
		_spawn("mote")

func _make_tex(rows: Array) -> Texture2D:
	var h: int = rows.size()
	var w: int = rows[0].size()
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			if rows[y][x] == 1:
				img.set_pixel(x, y, Color(1, 1, 1, 1))
			else:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(img)

func _random_zone() -> Rect2:
	return _zones[randi() % _zones.size()]

func _spawn(kind: String) -> void:
	var zone: Rect2 = _random_zone()
	var s := Sprite2D.new()
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.position = Vector2(
		randf_range(zone.position.x, zone.position.x + zone.size.x),
		randf_range(zone.position.y, zone.position.y + zone.size.y)
	)
	var p := {
		"node": s, "kind": kind, "zone": zone,
		"life": 0.0, "max_life": 0.0, "vel": Vector2.ZERO,
		"base_alpha": 0.5, "phase": randf() * TAU,
		"sway_amp": 0.0, "sway_speed": 1.0,
	}
	_configure(p, true)
	add_child(s)
	_particles.append(p)

func _configure(p: Dictionary, first: bool) -> void:
	var s: Sprite2D = p["node"]
	var kind: String = String(p["kind"])
	if kind == "dust":
		# Mostly horizontal drift, occasionally rising gently.
		p["vel"] = Vector2(randf_range(-14.0, 14.0), randf_range(-3.0, 2.0))
		p["max_life"] = randf_range(12.0, 20.0)
		p["base_alpha"] = randf_range(0.45, 0.65)
		s.texture = _tex_dot if randf() < 0.5 else _tex_chunk
		s.scale = Vector2.ONE
		s.modulate = Color(DUST_COLOR, float(p["base_alpha"]))
	elif kind == "ash":
		# Falls slowly with a wide lazy sideways wander.
		p["vel"] = Vector2(randf_range(-6.0, 6.0), randf_range(6.0, 12.0))
		p["max_life"] = randf_range(10.0, 18.0)
		p["base_alpha"] = randf_range(0.4, 0.6)
		p["sway_amp"] = randf_range(10.0, 18.0)
		p["sway_speed"] = randf_range(0.6, 1.2)
		s.texture = _tex_chunk
		s.scale = Vector2.ONE
		s.modulate = Color(ASH_COLOR, float(p["base_alpha"]))
	else: # mote: rises gently in lazy loops, pulsing
		p["vel"] = Vector2(randf_range(-3.0, 3.0), randf_range(-6.0, -3.0))
		p["max_life"] = randf_range(14.0, 22.0)
		p["base_alpha"] = randf_range(0.55, 0.8)
		p["sway_amp"] = randf_range(4.0, 8.0)
		p["sway_speed"] = randf_range(0.8, 1.6)
		s.texture = _tex_cross
		s.scale = Vector2(1.5, 1.5)
		s.modulate = Color(MOTE_COLOR, float(p["base_alpha"]))
	if not first:
		p["life"] = 0.0

func _respawn(p: Dictionary) -> void:
	# New zone, new position, new lifetime/speed/shape: no obvious loop.
	p["zone"] = _random_zone()
	var zone: Rect2 = p["zone"]
	var s: Sprite2D = p["node"]
	s.position = Vector2(
		randf_range(zone.position.x, zone.position.x + zone.size.x),
		randf_range(zone.position.y, zone.position.y + zone.size.y)
	)
	p["phase"] = randf() * TAU
	_configure(p, false)

func _process(delta: float) -> void:
	for p in _particles:
		var s: Sprite2D = p["node"]
		p["life"] = float(p["life"]) + delta
		var life: float = float(p["life"])
		var max_life: float = float(p["max_life"])
		if life >= max_life:
			_respawn(p)
			continue
		var vel: Vector2 = p["vel"]
		var kind: String = String(p["kind"])
		var phase: float = float(p["phase"])
		s.position += vel * delta
		if kind == "ash":
			# Wide lazy sideways wander as it falls.
			s.position.x += sin(life * float(p["sway_speed"]) + phase) * float(p["sway_amp"]) * delta
		elif kind == "mote":
			# Lazy looping drift as it rises (small circles, not a straight line).
			s.position.x += sin(life * float(p["sway_speed"]) + phase) * float(p["sway_amp"]) * delta
			s.position.y += cos(life * float(p["sway_speed"]) * 0.7 + phase) * float(p["sway_amp"]) * 0.5 * delta
		# Fade in at spawn, fade out at end of life; motes also pulse.
		var fade: float = minf(life / 1.5, (max_life - life) / 1.5)
		fade = clampf(fade, 0.0, 1.0)
		var alpha: float = float(p["base_alpha"]) * fade
		if kind == "mote":
			alpha *= 0.7 + 0.3 * sin(life * 1.5 + phase)
		var c: Color = s.modulate
		s.modulate = Color(c.r, c.g, c.b, alpha)
