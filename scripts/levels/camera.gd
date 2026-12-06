extends Camera2D
class_name FightCamera

# Stage 5 - camera: subtle follow + shake.
# Follows the midpoint between player and enemy, but only a little -
# the test room is 1280 wide, same as the viewport, so the camera
# stays near the centre and drifts a few pixels toward the action.
# shake(strength, duration): heavy hits and parries shake more.
# Put this on the Camera2D in a level, in group "camera".

var _shake_strength: float = 0.0
var _shake_timer: float = 0.0
var _base_position: Vector2 = Vector2(640, 360)

func _ready() -> void:
	_base_position = position
	make_current()

func shake(strength: float, duration: float) -> void:
	_shake_strength = maxf(_shake_strength, strength)
	_shake_timer = maxf(_shake_timer, duration)

func _process(delta: float) -> void:
	# Drift toward the midpoint of the fight.
	var player: Node2D = get_tree().get_first_node_in_group("player")
	var enemy: Node2D = get_tree().get_first_node_in_group("enemy")
	var target: Vector2 = Vector2(640, 360)
	if player != null and enemy != null:
		target = (player.global_position + enemy.global_position) * 0.5
		target.x = clampf(target.x, 560.0, 720.0)
		target.y = clampf(target.y, 330.0, 390.0)
	_base_position = _base_position.lerp(target, clampf(delta * 3.0, 0.0, 1.0))
	position = _base_position
	# Shake: random offset that decays.
	if _shake_timer > 0.0:
		_shake_timer -= delta
		var strength: float = _shake_strength * clampf(_shake_timer / 0.2, 0.0, 1.0)
		position += Vector2(randf_range(-strength, strength), randf_range(-strength, strength))
		if _shake_timer <= 0.0:
			_shake_strength = 0.0
