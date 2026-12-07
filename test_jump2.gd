extends SceneTree
func _init():
	var s = load("res://scenes/levels/threshold.tscn")
	var room = s.instantiate()
	root.add_child(room)
	await process_frame
	await process_frame
	var player = room.get_node("Player")
	# Let the player fully settle on the floor (60 frames).
	for i in range(60):
		await process_frame
	print("SETTLED y=", player.global_position.y, " on_floor=", player.is_on_floor())
	# Held jump: press and HOLD for 40 frames, measure the peak.
	Input.action_press("jump")
	var min_y = player.global_position.y
	for i in range(40):
		await process_frame
		min_y = min(min_y, player.global_position.y)
	Input.action_release("jump")
	for i in range(30):
		await process_frame
	print("HELD JUMP peak y=", min_y, " rise=", 656.0 - min_y, " landed=", player.is_on_floor(), " final y=", player.global_position.y)
	# Now jump from the floor at x=450 onto PlatformA (top 548, 108px above floor).
	player.global_position = Vector2(450, 600)
	player.velocity = Vector2.ZERO
	for i in range(40):
		await process_frame
	Input.action_press("jump")
	for i in range(40):
		await process_frame
		min_y = min(min_y, player.global_position.y)
	Input.action_release("jump")
	for i in range(30):
		await process_frame
	print("JUMP-TO-A peak y=", min_y, " final y=", player.global_position.y, " on_floor=", player.is_on_floor(), " on platform A (548)=", abs(player.global_position.y - 548.0) < 2.0)
	quit()
