extends StaticBody2D
class_name BridgePuzzle

# Stage 4 (2026-12-09) — reset path for the TNT+Switch puzzle bridge.
#
# BridgePuzzle (38,500, 142) was a plain StaticBody2D with no script
# and no group: SwitchPuzzle's `hit` signal reveals it (show + enable
# collision) but nothing ever re-hid it on respawn, so once revealed it
# stayed revealed forever — the only resettable-adjacent object with
# no reset path (level-topology-audit.md §11). This script gives it
# the reset path the redesign's persistence rule requires ("puzzles
# reset, permanent progress stays"): on respawn it re-hides and
# disables its collision, so the player must re-hit SwitchPuzzle to
# re-reveal the bridge. The reveal wiring is unchanged (the two
# `hit` connections in threshold.tscn still call show + set_deferred).

func _ready() -> void:
	add_to_group("resettable")

func reset_to_initial() -> void:
	# Idempotent: a never-revealed bridge just re-asserts its start
	# state. Deferred disable: _respawn() can run inside the physics
	# step, and toggling a shape directly there would warn.
	visible = false
	var cs: CollisionShape2D = get_node_or_null("CollisionShape2D")
	if cs != null:
		cs.set_deferred("disabled", true)
