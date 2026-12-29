extends SceneTree
## Plays the real game with simulated thumbs and takes pictures. Needs a screen (or xvfb-run).
##   godot --path . --resolution 1080x2340 --script res://tests/check_screens.gd -- /folder/for/pictures

var main: Node
var dir := ""


func _init() -> void:
	dir = OS.get_cmdline_user_args()[0]
	_run()


func shot(n: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [dir, n])


func touch(i: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = at * root.get_final_transform().get_scale()
	e.pressed = down
	Input.parse_input_event(e)


func slide(i: int, at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = at * root.get_final_transform().get_scale()
	Input.parse_input_event(e)


func wait(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	main.test_cutout = 30.0
	root.add_child(main)
	await wait(20)
	await shot("1-title")
	main.screens.play.emit()
	await wait(30)
	# Real touches, both thumbs at once
	var size: Vector2 = main.view.size
	var before: Vector2 = main.world.you.pos
	touch(0, Vector2(80, size.y - 90), true)
	touch(1, Vector2(size.x - 80, size.y - 90), true)
	await wait(2)
	slide(0, Vector2(80, size.y - 150))
	slide(1, Vector2(size.x - 30, size.y - 90))
	await wait(50)
	var you: World.Craft = main.world.you
	print("thumbs: moved ", you.pos - before, ", nose at ", roundi(rad_to_deg(you.aim)), " degrees")
	assert(you.pos.y < before.y - 60.0 and absf(rad_to_deg(you.aim) - 90.0) < 3.0)
	await shot("2-thumbs")
	touch(0, Vector2(80, size.y - 150), false)
	touch(1, Vector2(size.x - 30, size.y - 90), false)
	await wait(3)
	assert(you.move == Vector2.ZERO and you.turn == Vector2.ZERO)
	# A pilot plays the rest, and pictures are taken at good moments
	var pilot := Pilot.new(main.world)
	var got := {}
	main._fingers = [90, 91]
	for i in 60 * 200:
		var w: World = main.world
		if main.state != 1:
			break
		pilot.fly(w)
		main.view.thumbs = [[Vector2(78, size.y - 92), Vector2(78, size.y - 92) + w.you.move * 40.0], [Vector2(size.x - 78, size.y - 92), Vector2(size.x - 78, size.y - 92) + w.you.turn * 40.0]]
		await physics_frame
		for r in w.robots:
			var seen: bool = Rect2(40, 200, size.x - 80, size.y - 400).has_point(r.pos - main.view.cam)
			if r.hp > 0 and seen and r.aiming > 0.0 and r.aiming < 0.3 and not got.has("aim"):
				got.aim = true
				await shot("3-robot-aims")
			if r.hp > 0 and seen and r.volleys in [1, 2] and w.enemy_drones() > 0 and not got.has("fight"):
				got.fight = true
				await shot("4-fight")
		if w.wrecks.size() == 1 and w.repairs.size() == 1 and not got.has("wreck"):
			got.wreck = true
			await wait(20)
			await shot("5-wreck")
		if got.size() == 3 and i > 1500:
			break
	print("pictures: ", got.keys())
	main._show(2)
	await shot("6-pause")
	main.screens.fill_lost(2, 3)
	main._show(3)
	await shot("7-lost")
	main.screens.fill_won(154.0, 131.0, false, 14, 5)
	main._show(4)
	await shot("8-won")
	quit()
