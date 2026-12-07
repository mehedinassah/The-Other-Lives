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
	var hud = room.get_node("HUD")
	for i in range(30):
		await process_frame
	print("T1 start: player y=", player.global_position.y, " on_floor=", player.is_on_floor(), " enemy y=", enemy.global_position.y, " on_floor=", enemy.is_on_floor(), " cam x=", camera.position.x)
	# Platforms A-E: teleport above each, fall and land.
	var plats = {"A": Vector2(450, 500), "B": Vector2(850, 410), "C": Vector2(1450, 500), "D": Vector2(1900, 410), "E": Vector2(2250, 500)}
	for key in plats:
		player.global_position = plats[key]
		player.velocity = Vector2.ZERO
		for i in range(20):
			await process_frame
		print("T2 platform ", key, ": y=", player.global_position.y, " on_floor=", player.is_on_floor())
	# Pit: fall into the gap, verify respawn.
	player.global_position = Vector2(1240, 600)
	player.velocity = Vector2.ZERO
	for i in range(60):
		await process_frame
	print("T4 pit: pos=", player.global_position, " hp=", player.health)
	# Enemy patrol + combat.
	var ex0 = enemy.global_position.x
	for i in range(60):
		await process_frame
	print("T5 enemy patrol: x ", ex0, " -> ", enemy.global_position.x, " moved=", abs(enemy.global_position.x - ex0) > 5, " state=", enemy._state)
	player.global_position = Vector2(1500, 560)
	player.velocity = Vector2.ZERO
	for i in range(20):
		await process_frame
	var hp_before = enemy.health
	player._start_attack()
	for i in range(15):
		await process_frame
	print("T6 combat: enemy hp ", hp_before, " -> ", enemy.health, " player hp=", player.health, " cam x=", camera.position.x)
	# Camera to gate + HUD.
	player.global_position = Vector2(2400, 560)
	player.velocity = Vector2.ZERO
	for i in range(45):
		await process_frame
	print("T7 gate: cam x=", camera.position.x, " player y=", player.global_position.y, " on_floor=", player.is_on_floor())
	var hp_bar = hud.get_node("HPBar")
	var hp_label = hud.get_node("HPLabel")
	var controls = hud.get_node("ControlsLabel")
	print("T8 HUD: HPBar w=", hp_bar.size.x, " label='", hp_label.text, "' controls lines=", controls.text.count("\n") + 1)
	quit()
