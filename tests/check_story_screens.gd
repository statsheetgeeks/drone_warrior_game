extends "res://tests/check_duel_screens.gd"
## Goes through the story's menus with simulated touches, then plays levels with a stand-in player and takes
## pictures of them. Without level numbers it plays the last level of each area.
##   godot --path . --resolution 720x1560 --script res://tests/check_story_screens.gd --fixed-fps 60 -- /folder/for/pictures 1-1 2-3

func _run() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false
	main = load("res://scenes/main.tscn").instantiate()
	main.test_cutout = 30.0
	root.add_child(main)
	await wait(20)
	var levels := OS.get_cmdline_user_args().slice(1)
	if levels.is_empty():
		levels = PackedStringArray(["1-5", "5-5", "10-5", "11-5", "12-5", "13-5", "14-5", "15-5", "16-5", "17-5", "18-5", "19-5", "20-5", "21-1", "21-6"])
		await _menus()
		await _last_brief()
	for id in levels:
		await _watch(id)
	quit()


func _menus() -> void:
	await shot("1-title")
	await tap(find_button("title", "Story").get_global_rect().get_center())
	assert(main.state == main.State.STORY)
	main.set_difficulty(0)
	main.all_times = [{}, {}, {}] as Array[Dictionary]
	main.open_story()
	await shot("2-story")
	await _tabs()
	await drag(Vector2(180, 650), Vector2(180, 100))
	assert(main.state == main.State.STORY)
	await shot("3-story-below")
	for i in 3:
		await drag(Vector2(180, 650), Vector2(180, 60))
	await shot("3-story-end")
	await reveal(find_button("story", "1.3"))
	await tap(find_button("story", "1.3").get_global_rect().get_center())
	assert(main.state == main.State.BRIEF and main.level_id == "1-3")
	await shot("4-briefing")
	await tap(find_button("brief", "Fight").get_global_rect().get_center())
	assert(main.state == main.State.PLAY and main.level.id == "1-3")
	await wait(30)
	await shot("5-level-name")
	await wait(200)
	main.world.you.safe = 0.0
	main.world._hurt(main.world.you, 9999, main.world.you.pos)
	await wait(200)
	assert(main.state == main.State.FAILED)
	await shot("6-failed")
	await tap(find_button("failed", "Try again").get_global_rect().get_center())
	assert(main.state == main.State.PLAY and main.world.you.hp == 100)
	main.world._win()
	await wait(400)
	assert(main.state == main.State.CLEARED and main.times.has("1-3"))
	await shot("7-cleared")
	await tap(find_button("cleared", "Next: 1.4").get_global_rect().get_center())
	assert(main.state == main.State.BRIEF and main.level_id == "1-4")
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert(main.state == main.State.STORY)
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert(main.state == main.State.TITLE and main.level.is_empty())


## Each difficulty has its own tab, its own enemies and its own record of beaten levels.
func _tabs() -> void:
	for d in [1, 2]:
		var name_: String = Story.DIFFICULTIES[d].name
		await tap(find_button("story", name_).get_global_rect().get_center())
		assert(main.difficulty == d and main.state == main.State.STORY and main.times.is_empty())
		await tap(find_button("story", "1.1").get_global_rect().get_center())
		if main.state == main.State.COMIC:
			main.open_brief("1-1")
		assert(main.state == main.State.BRIEF)
		await shot("2-brief-" + name_.to_lower())
		await tap(find_button("brief", "Fight").get_global_rect().get_center())
		assert(main.world.harder == Story.DIFFICULTIES[d].harder)
		await wait(40)
		await shot("2-name-" + name_.to_lower())
		await wait(200)
		main.world._win()
		await wait(400)
		assert(main.state == main.State.CLEARED and main.times.has("1-1") and not main.all_times[0].has("1-1"))
		await tap(find_button("cleared", "All levels").get_global_rect().get_center())
		await shot("2-story-" + name_.to_lower())
	var saved := ConfigFile.new()
	saved.load(main.SAVE)
	assert(saved.has_section_key("story_difficult", "1-1") and saved.has_section_key("story_impossible", "1-1") and not saved.has_section_key("story", "1-1"))
	assert(saved.get_value("settings", "difficulty") == 2)
	await tap(find_button("story", "Normal").get_global_rect().get_center())
	assert(main.difficulty == 0)


## The briefing of the last level, with both bosses
func _last_brief() -> void:
	main.open_brief("10-5")
	await wait(10)
	await shot("8-briefing-pair")
	await drag(Vector2(180, 650), Vector2(180, 100))
	await shot("9-briefing-below")


func _watch(id: String) -> void:
	main.level_id = id
	main.start_level()
	main._fingers = [90, 91]
	main.world.you.brain = LevelPilot.new(main.world.rng)
	var took := 0
	var last := 0
	var boss := false
	var lobbed := false
	var hugged := false
	var second := 0
	var walks := 0
	var walked := 0
	var acts := {}
	for t in 60 * 150:
		var w: World = main.world
		if main.state != main.State.PLAY:
			break
		await physics_frame
		if w.siege and not acts.has(w.siege.stage) and w.wave > 1:      # each stage of the base
			acts[w.siege.stage] = true
			await wait(70)
			await shot("%s-stage-%d" % [id, w.siege.stage + 1])
		if w.siege and w.siege.stage == Siege.Stage.WALLS and not acts.has("wall") and w.siege._sections(w).any(func(b): return b.hp < b.full / 2):
			acts["wall"] = true
			await shot("%s-wall" % id)
		if w.siege and w.siege.builder and w.siege.builder.done > 0.6 and not acts.has("rebuild") and w.siege.builder.pos.distance_to(w.you.pos) < 230.0:
			acts["rebuild"] = true
			await shot("%s-rebuild" % id)
		if w.boss and not boss:
			boss = true
			await wait(30)
			await shot("%s-boss" % id)
		if w.bosses.size() == 2 and w.bosses[1] is Walker and w.bosses[1].hp > 0 and w.bosses[1].pos.distance_to(w.you.pos) < 230.0 and t - walked > 100 and walks < 4:
			walked = t
			walks += 1
			await shot("%s-walker-%d" % [id, walks])
		for r in w.robots:           # each thing a new robot does, once
			if r is Machine and r.hp > 0 and r.pos.distance_to(w.you.pos) < 260.0:
				var act: String = "dazed" if r.dazed > 0.5 else "burn" if r.beam > 0.0 else r.act if r.time > 0.5 else ""
				var key: String = "%s-%s" % [r.kind.art, act]
				if act != "" and not acts.has(key):
					acts[key] = true
					await shot("%s-%s" % [id, key])
		if w.bosses.size() == 2:
			second += 1
			if second in [30, 300, 600, 900]:
				await shot("%s-pair-%d" % [id, second])
		if not lobbed and w.lobs.any(func(l): return l.to.distance_to(w.you.pos) < 200.0):
			lobbed = true
			await wait(40)
			await shot("%s-lob" % id)
		if not hugged and w.crafts.any(func(c): return c.shield > 0.0 and c.pos.distance_to(w.you.pos) < 300.0):
			hugged = true
			await wait(10)
			await shot("%s-shield" % id)
		var foes := 0
		for c in w.crafts:
			foes += int(c != w.you and w.spots(w.you, c) and c.pos.distance_to(w.you.pos) < 330.0)
		for r in w.robots:
			foes += int(r.hp > 0 and w.spots_robot(w.you, r) and r.pos.distance_to(w.you.pos) < 330.0)
		if foes >= mini(2, w.foes_left() + w.robots_left()) and foes > 0 and took < 3 and t - last > 400:
			took += 1
			last = t
			await shot("%s-%d" % [id, took])
	print(id, ": ", main.State.keys()[main.state], ", wave ", main.world.wave, ", health ", main.world.you.hp)
