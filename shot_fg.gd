extends SceneTree
func _init():
	var s = load("res://scenes/levels/threshold.tscn")
	var room = s.instantiate()
	root.add_child(room)
	await process_frame
	await process_frame
	var player = room.get_node("Player")
	var enemy = room.get_node("Enemy")
	var camera = room.get_node("Camera2D")
	# Fight view: player next to the swordsman, mid-swing.
	player.global_position = Vector2(1400, 560)
	for i in range(25):
		await process_frame
	player._start_attack()
	for i in range(8):
		await process_frame
	var img = root.get_texture().get_image()
	img.save_png("/tmp/shot_level_fight.png")
	print("FIGHT saved cam x=", camera.position.x, " enemy hp=", enemy.health, " player hp=", player.health, " enemy state=", enemy.state)
	# Gate view: player at the right edge.
	player.global_position = Vector2(2400, 560)
	for i in range(40):
		await process_frame
	img = root.get_texture().get_image()
	img.save_png("/tmp/shot_level_gate.png")
	print("GATE saved cam x=", camera.position.x, " player y=", player.global_position.y, " on_floor=", player.is_on_floor())
	quit()
