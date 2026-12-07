class_name BossDamage
extends RefCounted
## Single place that hurts the player. Adapted to the real player API.
## Returns "hit" | "blocked" | "parried" | "dodged".
##
## The player owns block / parry / i-frames inside take_hit(), which
## returns a String (see player.gd). This adapter prefers take_hit so
## the result survives; the other branches are fallbacks for targets
## that only expose take_damage() / hurt().

static func hurt_player(player: Node, amount: int, from_pos: Vector2, _parryable := false) -> String:
	if player == null or not is_instance_valid(player):
		return "dodged"
	var dir := int(sign(player.global_position.x - from_pos.x))
	if dir == 0:
		dir = 1
	var result: Variant = null
	if player.has_method("take_hit"):
		result = player.take_hit(amount, dir)
	elif player.has_method("take_damage"):
		player.take_damage(amount, dir)
	elif player.has_method("hurt"):
		player.hurt(amount)
	if result is String:
		return result
	return "hit"
