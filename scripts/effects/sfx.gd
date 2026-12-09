extends Node
class_name SFX

# Stage 5 - procedural sound effects. No audio files needed: every
# sound is generated at startup as a short WAV (sine / square sweeps
# with a decay envelope). Put one of these in a level, in group "sfx".
# Anyone can call: play_swing(), play_hit(), play_heavy(), play_block(),
# play_parry(), play_hurt().
#
# swing:  800 -> 200 Hz sine sweep, 0.12s (whoosh)
# hit:    150 Hz thud + noise, 0.08s
# heavy:   80 Hz thud + noise, 0.15s (deeper, longer)
# block:  1200 + 800 Hz square clang, 0.10s
# parry:  2000 + 1500 Hz square ring, 0.25s (bright, distinct)
# hurt:   200 -> 80 Hz sine, 0.15s

const SAMPLE_RATE: int = 22050

var _players: Dictionary = {}

func _ready() -> void:
	_players["swing"] = _make_player(_make_tone(800.0, 200.0, 0.12, 0))
	_players["hit"] = _make_player(_make_tone(150.0, 90.0, 0.15, 1))
	_players["heavy"] = _make_player(_make_tone(90.0, 50.0, 0.25, 1))
	_players["block"] = _make_player(_make_tone(1200.0, 800.0, 0.15, 2))
	_players["parry"] = _make_player(_make_tone(2000.0, 1500.0, 0.35, 2))
	_players["hurt"] = _make_player(_make_tone(200.0, 80.0, 0.2, 0))
	_players["jump"] = _make_player(_make_tone(400.0, 900.0, 0.12, 0))
	_players["checkpoint"] = _make_player(_make_tone(1200.0, 1800.0, 0.4, 0))
	# Chapter 1 systems (added 2026-12-07).
	_players["fuse"] = _make_player(_make_tone(2000.0, 2000.0, 0.05, 2))
	_players["explosion"] = _make_player(_make_tone(100.0, 40.0, 0.5, 1))
	_players["bow_draw"] = _make_player(_make_tone(300.0, 600.0, 0.3, 0))
	_players["bow_twang"] = _make_player(_make_tone(900.0, 300.0, 0.15, 0))
	_players["screech"] = _make_player(_make_tone(1800.0, 900.0, 0.3, 2))
	_players["chime"] = _make_player(_make_tone(1200.0, 1800.0, 0.4, 0))
	_players["creak"] = _make_player(_make_tone(150.0, 80.0, 0.4, 0))
	_players["rumble"] = _make_player(_make_tone(80.0, 50.0, 0.5, 1))
	_players["click"] = _make_player(_make_tone(1500.0, 1500.0, 0.03, 2))
	_players["crack"] = _make_player(_make_tone(800.0, 200.0, 0.1, 1))
	_players["thud"] = _make_player(_make_tone(120.0, 60.0, 0.2, 1))
	# Phase 2 (2026-12-09): woody crunch for a boarded door smashing apart.
	_players["door_break"] = _make_player(_make_tone(400.0, 70.0, 0.3, 1))
	# Low rising roar for the Gatekeeper's phase changes.
	_players["roar"] = _make_player(_make_tone(90.0, 220.0, 0.6, 1))
	# The swing is a quiet whoosh. The hit sounds are the loud ones.
	_players["swing"].volume_db = -12.0
	_players["fuse"].volume_db = -6.0
	_players["click"].volume_db = -6.0

func _make_player(stream: AudioStreamWAV) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = 0.0
	add_child(player)
	return player

func _play(name: String) -> void:
	var player: AudioStreamPlayer = _players.get(name)
	if player != null:
		player.play()

func play_swing() -> void:
	_play("swing")

func play_hit() -> void:
	_play("hit")

func play_heavy() -> void:
	_play("heavy")

func play_block() -> void:
	_play("block")

func play_parry() -> void:
	_play("parry")

func play_hurt() -> void:
	_play("hurt")

func play_jump() -> void:
	_play("jump")

func play_checkpoint() -> void:
	_play("checkpoint")

func play_fuse() -> void:
	_play("fuse")

func play_explosion() -> void:
	_play("explosion")

func play_bow_draw() -> void:
	_play("bow_draw")

func play_bow_twang() -> void:
	_play("bow_twang")

func play_screech() -> void:
	_play("screech")

func play_chime() -> void:
	_play("chime")

func play_creak() -> void:
	_play("creak")

func play_rumble() -> void:
	_play("rumble")

func play_click() -> void:
	_play("click")

func play_crack() -> void:
	_play("crack")

func play_thud() -> void:
	_play("thud")

func play_door_break() -> void:
	_play("door_break")

func play_roar() -> void:
	_play("roar")

# wave: 0 = sine sweep, 1 = sine + noise (thud), 2 = square (clang)
func _make_tone(freq_start: float, freq_end: float, duration: float, wave: int) -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase: float = 0.0
	for i in range(count):
		var t: float = float(i) / float(count)
		var freq: float = lerpf(freq_start, freq_end, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var envelope: float = 1.0 - t
		envelope *= envelope
		var sample: float = 0.0
		if wave == 0:
			sample = sin(phase)
		elif wave == 1:
			sample = sin(phase) * 0.8 + (randf() * 2.0 - 1.0) * 0.4
		else:
			sample = 1.0 if sin(phase) > 0.0 else -1.0
			sample *= 0.6
		var value: int = int(clampf(sample * envelope, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, value)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.data = data
	return stream
