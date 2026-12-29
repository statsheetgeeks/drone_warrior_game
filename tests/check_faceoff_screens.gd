extends "res://tests/check_duel_screens.gd"
## Plays Face-off through the menus, with simulated touches, and takes pictures.
##   godot --path . --resolution 720x1560 --fixed-fps 60 --script res://tests/check_faceoff_screens.gd -- /folder/for/pictures

const Rules := preload("res://scripts/faceoff/rules.gd")
const Flyer := preload("res://scripts/faceoff/pilot.gd")


func press(page: String, text: String, which := 0) -> void:
	var list: Array = main.screens._pages[page].find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == text)
	await tap(list[which].get_global_rect().get_center())


func _run() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false
	main = load("res://scenes/main.tscn").instantiate()
	main.test_cutout = 30.0
	root.add_child(main)
	var mode: Node = main.faceoff
	mode.game = 0
	mode.field = "Blocks"
	mode.skies = "Clouds"
	mode.level = "Regular"
	await wait(20)
	await shot("1-title")
	await press("title", "Arena: Face-off")
	assert(main.state == main.State.FACEOFF and mode.page == mode.Page.SETUP)
	await shot("2-setup")
	# The arrows go through the choices, and around at the end
	await press("faceoff_setup", "<")
	assert(mode._in_sky() and mode._picks.game.text == "Wingmen" and mode._picks.field.text == "Sky: Clouds")
	await shot("2-setup-sky")
	await press("faceoff_setup", ">")
	await press("faceoff_setup", ">", 1)
	assert(mode.field == "Maze")
	await press("faceoff_setup", "<", 1)
	await press("faceoff_setup", ">", 2)
	assert(mode.game == 0 and mode.field == "Blocks" and mode.level == "Ace")
	await press("faceoff_setup", "Start")
	assert(mode.page == mode.Page.PLAY)
	await wait(20)
	await shot("3-ready")
	# Real touches: turn on the spot, fly, and tap to fire
	mode.pilot.level = Flyer.LEVELS.Rookie
	while mode.rules.ready > 0.0:
		await physics_frame
	var size: Vector2 = main.view.size
	var from: Vector2 = mode.rules.you.pos
	touch(0, Vector2(80, size.y - 70), true)
	await wait(1)
	slide(0, Vector2(96, size.y - 70))
	await wait(12)
	assert(mode.rules.you.pos == from and mode.rules.you.ang > -1.2)
	slide(0, Vector2(130, size.y - 74))
	await wait(30)
	assert(mode.rules.you.pos.x > from.x + 15.0)
	touch(1, Vector2(size.x - 80, size.y - 70), true)
	touch(1, Vector2(size.x - 80, size.y - 70), false)
	await wait(2)
	assert(mode.rules.you.shells.size() == 1)
	await wait(4)
	await shot("4-thumbs")
	touch(0, Vector2.ZERO, false)
	await wait(2)
	assert(mode.rules.you.want == Vector2.ZERO)
	await tap(mode._pause.get_global_rect().get_center())
	assert(mode.page == mode.Page.PAUSED)
	await shot("5-pause")
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait(2)
	assert(mode.page == mode.Page.PLAY)
	# A stand-in player tries every game for a while
	for g in Rules.GAMES.size():
		mode.game = g
		mode.field = ["Blocks", "Maze", "Maze", "Blocks", "Open"][g % 5]
		mode.level = "Regular"
		mode.start(11 + g)
		var you := Flyer.new("Regular")
		var took := {}
		for t in 60 * 35:
			you.think(mode.rules, mode.rules.you, 1.0 / 60.0)
			mode._want = mode.rules.you.want
			mode._held = mode.rules.you.trigger
			await physics_frame
			var r: Rules = mode.rules
			var flying: bool = not r.you.shells.is_empty() and not r.foe.shells.is_empty() and r.you.shells[0].life < r.game.life - 0.35
			if t > 200 and flying and not took.has("shells"):
				took.shells = true
				await shot("6-%s" % r.game.id)
			if t > 400 and g in [2, 5] and (r.foe.stir > 0.8 and r.foe.stir < 1.0) and not took.has("hit"):
				took.hit = true
				await shot("7-%s-hit" % r.game.id)
			if took.has("shells") and (took.has("hit") or not g in [2, 5]):
				break
		print(mode.rules.game.id, " ", mode.rules.you.score, " to ", mode.rules.foe.score)
	mode.rules.left = 0.5
	while mode.page == mode.Page.PLAY:
		await physics_frame
	assert(mode.page == mode.Page.OVER)
	await shot("8-over")
	await press("faceoff_over", "Change game")
	assert(mode.page == mode.Page.SETUP)
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait(4)
	assert(main.state == main.State.TITLE and main.view.visible)
	print("SCREENS GOOD")
	quit()
