extends "res://tests/check_duel_screens.gd"
## Plays Lockdown through the menus, with simulated touches, and takes pictures.
##   godot --path . --resolution 720x1560 --fixed-fps 60 --script res://tests/check_lockdown_screens.gd -- /folder/for/pictures

const Pilot := preload("res://tests/lockdown_pilot.gd")


func _run() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false
	main = load("res://scenes/main.tscn").instantiate()
	main.test_cutout = 30.0
	root.add_child(main)
	var mode: Node = main.lockdown
	await wait(20)
	assert(not mode._pause.visible)
	await shot("1-title")
	await tap(find_button("title", "Lockdown").get_global_rect().get_center())
	assert(main.state == main.State.LOCKDOWN and mode.page == mode.Page.INTRO)
	await shot("2-intro")
	await tap(find_button("lockdown_intro", "Start").get_global_rect().get_center())
	assert(mode.page == mode.Page.PLAY)
	mode.start(7)
	# Real touches: fly up and a little to the right, and fire down to the right on the way
	var size: Vector2 = main.view.size
	var from: Vector2 = mode.rules.pos
	touch(0, Vector2(80, size.y - 70), true)
	await wait(1)
	slide(0, Vector2(85, size.y - 105))
	await wait(20)
	assert(mode.rules.pos.y < from.y - 30.0 and mode.rules.pos.x > from.x + 1.0 and mode.rules.pos.x < from.x + 15.0)
	touch(1, Vector2(size.x - 80, size.y - 70), true)
	await wait(1)
	slide(1, Vector2(size.x - 46, size.y - 55))
	from = mode.rules.pos
	await wait(18)
	assert(absf(mode.rules.fire.angle() - Vector2(34, 15).angle()) < 0.01 and mode.rules.shots.size() > 0)
	assert(absf(angle_difference(mode.rules.aim - PI / 2.0, mode.rules.fire.angle())) < 0.05 and mode.rules.pos.y < from.y)
	await shot("3-thumbs")
	touch(0, Vector2.ZERO, false)
	touch(1, Vector2.ZERO, false)
	await wait(2)
	assert(mode.rules.move == Vector2.ZERO and mode.rules.fire == Vector2.ZERO)
	await tap(mode._pause.get_global_rect().get_center())
	assert(mode.page == mode.Page.PAUSED)
	await shot("4-pause")
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait(2)
	assert(mode.page == mode.Page.PLAY)
	# A stand-in player goes on from here
	var pilot := Pilot.new()
	pilot.wits = 0.3
	var room := 1
	var took := {}
	mode._fingers = [90, 91]   # so that the keys don't let go of its thumbs
	for t in 60 * 240:
		if mode.page != mode.Page.PLAY:
			break
		if mode._slide <= 0.0:
			pilot.think(mode.rules, 1.0 / 60.0)
		await physics_frame
		var r: RefCounted = mode.rules
		pilot.stay = 30.0 if r.room.number == 5 else 7.0   # long enough to meet the Warden
		if r.room.number > room:
			room = r.room.number
			if room == 2:
				await wait(9)
				await shot("5-next-room")
		if r.time > 3.0 and r.shots.size() >= 2 and room in [2, 4, 8] and not took.has(room):
			took[room] = true
			await shot("6-room-%d" % room)
		if r.warden_out and r.warden.distance_to(r.pos) < 170.0 and not took.has("warden"):
			took.warden = true
			await shot("7-warden")
	while mode.page == mode.Page.PLAY:
		if mode.rules.down <= 0.0:
			mode.rules._lose()
		await physics_frame
	assert(mode.page == mode.Page.OVER)
	await shot("8-over")
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await wait(4)
	assert(main.state == main.State.TITLE and main.view.visible)
	await shot("9-title-again")
	print("SCREENS GOOD")
	quit()
