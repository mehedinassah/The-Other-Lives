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
	for i in range(40):
		await process_frame
	print("start: player y=", player.global_position.y, " on_floor=", player.is_on_floor(), " enemy y=", enemy.global_position.y, " on_floor=", enemy.is_on_floor(), " camera x=", camera.position.x)
	var img = root.get_texture().get_image()
	img.save_png("/tmp/shot_level_start.png")
	player.global_position = Vector2(1400, 560)
	for i in range(40):
		await process_frame
	print("fight: player y=", player.global_position.y, " on_floor=", player.is_on_floor(), " enemy x=", enemy.global_position.x, " state=", enemy._state, " camera x=", camera.position.x)
	player._start_attack(player.AttackType.HORIZONTAL)
	for i in range(15):
		await process_frame
	img = root.get_texture().get_image()
	img.save_png("/tmp/shot_level_fight.png")
	print("after attack: enemy hp=", enemy.health, " player hp=", player.health, " camera x=", camera.position.x)
	player.global_position = Vector2(2400, 560)
	for i in range(60):
		await process_frame
	img = root.get_texture().get_image()
	img.save_png("/tmp/shot_level_gate.png")
	print("gate: player y=", player.global_position.y, " on_floor=", player.is_on_floor(), " camera x=", camera.position.x)
	quit()
