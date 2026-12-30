extends "res://tests/check_screens.gd"
## Plays real head-to-head battles through the menus, with simulated touches, and takes pictures.
##   godot --path . --resolution 720x1560 --script res://tests/check_duel_screens.gd --fixed-fps 60 -- /folder/for/pictures

## Frames are only drawn when a picture is taken, which is much faster. This needs --fixed-fps 60, so that one
## frame is still 1/60 s of the game.
func shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await process_frame
	await super(n)
	RenderingServer.render_loop_enabled = false


func tap(at: Vector2) -> void:
	touch(0, at, true)
	await wait(3)
	touch(0, at, false)
	await wait(6)


func drag(from: Vector2, to: Vector2) -> void:
	touch(0, from, true)
	var at := from
	for i in 20:
		var e := InputEventScreenDrag.new()
		var next := from.lerp(to, (i + 1) / 20.0)
		e.position = next * root.get_final_transform().get_scale()
		e.relative = (next - at) * root.get_final_transform().get_scale()
		at = next
		Input.parse_input_event(e)
		await wait(1)
	touch(0, to, false)
	await wait(60)


## Scroll a list until this card is in it
func reveal(card: Control) -> void:
	var list := card.get_parent()
	while not list is ScrollContainer:
		list = list.get_parent()
	list.ensure_control_visible(card)
	await wait(5)
	assert(root.get_visible_rect().encloses(card.get_global_rect()))


func find_button(page: String, text: String) -> Button:
	for b: Button in main.screens._pages[page].find_children("*", "Button", true, false):
		if b.text == text:
			return b
	return null


func cards(page: String) -> Array:
	return main.screens._pages[page].find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "")


func _run() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false
	main = load("res://scenes/main.tscn").instantiate()
	main.test_cutout = 30.0
	root.add_child(main)
	await wait(20)
	await shot("1-title")
	await tap(find_button("title", "Head-to-head").get_global_rect().get_center())
	assert(main.state == main.State.RIVALS)
	await shot("2-opponents")
	# Dragging the list scrolls it and doesn't pick anyone
	var last_card: Control = cards("rivals")[4]
	var was := last_card.global_position.y
	await drag(Vector2(180, 650), Vector2(180, 100))
	assert(last_card.global_position.y < was - 300.0)
	assert(main.state == main.State.RIVALS)
	await reveal(last_card)
	await shot("3-opponents-below")
	assert(root.get_visible_rect().encloses(last_card.get_global_rect()))
	await tap(last_card.get_global_rect().get_center())
	assert(main.state == main.State.ARENAS and main.rival == "viper")
	await shot("4-arenas")
	# The robots and their arenas are at the end of both lists
	for page: String in ["rivals", "arenas"]:
		main._show(main.State[page.to_upper()])
		var all := cards(page)
		var last: Control = all[-1]
		for i: int in ([5, 7, 10] if page == "rivals" else [6, 9]):
			await reveal(all[i])
			await shot("4-%s-%d" % [page, i])
		await tap(last.get_global_rect().get_center())
	assert(main.state == main.State.PLAY and main.rival == "warlord" and main.arena == "citadel")
	main._show(main.State.ARENAS)
	await reveal(cards("arenas")[0])
	await tap(cards("arenas")[0].get_global_rect().get_center())
	assert(main.state == main.State.PLAY and main.arena == "urban")
	await wait(20)
	await shot("5-countdown")
	main._show(main.State.PAUSED)
	await shot("6-pause")
	main._show(main.State.PLAY)
	var rivals := ["viper", "mantis", "longbow", "bulwark", "gnat", "dozer", "broadside", "hailstorm", "assembler", "warlord", "overseer"]
	for i in rivals.size():
		main.rival = rivals[i]
		main.arena = Duel.ARENAS[i % 10] if rivals[i] != "overseer" else "suburb"
		main.start_duel()
		main._fingers = [90, 91]
		var took := 0
		var last := -99
		var covered := false
		for t in 60 * 25:
			var w: World = main.world
			if main.state != main.State.PLAY:
				break
			if w.you.brain == null and w.time > 0.0:   # a stand-in player with the same thumbs
				w.you.brain = LevelPilot.new(w.rng, {"range": 190.0, "weave": 0.8, "wits": 0.3, "miss": 0.12, "lead": 0.6, "dodge": 0.4, "flinch": 30})
			await physics_frame
			var near: bool = w.you.pos.distance_to(main.duel.foe.pos) < 330.0 and w.shots.size() + w.lobs.size() * 2 > 3
			if not covered and w.hidden(w.you) and w.time > 1.0:
				covered = true
				await shot("%s-hidden" % main.arena)
			if near and took < 2 and t - last > 150:
				took += 1
				last = t
				await shot("%s-%s-%d" % [main.arena, main.rival, took])
		print(main.arena, ": ", main.duel.yours, " to ", main.duel.theirs, ", state ", main.State.keys()[main.state])
	for t in 60 * 120:
		if main.state == main.State.RESULT:
			break
		if main.world.you.brain == null:
			main.world.you.brain = LevelPilot.new(main.world.rng, Rivals.find("viper"))
		await physics_frame
	assert(main.state == main.State.RESULT)
	await shot("7-result")
	main._go_home()
	assert(main.duel == null and main.state == main.State.TITLE)
	await wait(5)
	await shot("8-title-again")
	quit()
