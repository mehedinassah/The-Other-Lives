extends Enemy
class_name Shambler

# Gravewalker - slow, lurching shambler (Phase 3, Publishable Feel).
# A variant of the swordsman's state machine (extends Enemy), tuned
# through the inherited exports in shambler.tscn:
#   HP 6 (highest of any ordinary enemy), patrol 25 / chase 55 px/s,
#   detect 280, sword range 70. Attack mix: slash 0.2 / overhead 0.7 /
#   thrust 0.1, windup x1.4, overhead windup x1.6 - the heavy overhead
#   swing (damage 2, the same rule as the swordsman's overhead) has a
#   ~1.6s telegraph, so the 2 damage is always readable. The thrust is
#   a slow shambling lurch (lunge 220, damage 1).
#
# The one AI difference from the swordsman: a shambler NEVER retreats.
# At 1 HP it keeps coming - it is already dead, it does not know fear.
# That is the whole override below: _decide_next without the low-HP
# retreat branch. Everything else (take_damage, stagger, stun on a
# blocked overhead, death, gold, reset_to_spawn) is the base Enemy.

func _decide_next(distance: float, vertical: float) -> void:
	if _player == null:
		_set_state(State.IDLE, 0.0)
		return
	# No retreat branch: a shambler at 1 HP presses the attack.
	# Too far: close the distance. Far enough for a lurch: use it.
	if distance > sword_range + 15.0:
		if distance < 140.0 and vertical < 80.0 and _player_is_grounded() and randf() < thrust_chance:
			_prepare_attack(AttackKind.THRUST)
		else:
			_set_state(State.APPROACH, 0.0)
		return
	# In range: pick an attack from the variant's weights - but only
	# if the player is grounded and on the same level (same gate as
	# the base class: a jumping player is out of melee reach).
	if vertical > 80.0 or not _player_is_grounded():
		_set_state(State.APPROACH, 0.0)
		return
	_prepare_attack(_pick_in_range_attack())
