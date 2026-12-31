extends "res://tests/check_duel_screens.gd"
## Opens the comic pages with simulated touches and takes a picture of each. It also checks that every page has its
## pictures, that no words reach past their panel or cover each other, and that a page opens by itself only once.
##   godot --path . --resolution 720x1560 --script res://tests/check_comic_screens.gd --fixed-fps 60 -- /folder/for/pictures

func _run() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false
	main = load("res://scenes/main.tscn").instantiate()
	main.test_cutout = 30.0
	root.add_child(main)
	await wait(20)
	main.pages_read = {}
	var befores: Array = Comics.PAGES.map(func(p: Dictionary) -> String: return p.before)
	assert(befores == ["1-1", "6-1", "11-1", "16-1", "21-1", "21-6"])
	for id: String in befores:
		assert(id in Story.ids())
		main.open_level(id)
		assert(main.state == main.State.COMIC)
		await wait(70)
		if id == "1-1":
			await shot("comic-start")
			assert(find_button("comic", "Skip"))
		for i in 6:   # each tap brings one more panel
			await tap(Vector2(180, 300))
		await wait(30)
		assert(main.screens.comic.is_read())
		_check_words(id)
		await shot("comic-" + id)
		await tap(find_button("comic", "Continue").get_global_rect().get_center())
		assert(main.state == main.State.BRIEF and main.level_id == id)
		if id == "1-1":
			await shot("comic-brief")
		main.open_level(id)
		assert(main.state == main.State.BRIEF)
	await wait(5)
	await tap(find_button("brief", "Read the story page").get_global_rect().get_center())
	assert(main.state == main.State.COMIC)
	await wait(900)   # without a tap, the panels come by themselves
	assert(main.screens.comic.is_read())
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert(main.state == main.State.STORY)
	main.level_id = "5-5"   # and the button after a win leads to the page too
	main.pages_read = {}
	main.screens.next_level.emit()
	assert(main.state == main.State.COMIC and main.level_id == "6-1")
	main.open_level("1-2")
	assert(main.state == main.State.BRIEF)
	await _closing()
	print("The comic pages are fine.")
	quit()


## Win the last level, read the closing page, and leave it both ways
func _closing() -> void:
	main.set_difficulty(0)
	for way in 2:
		main.level_id = "21-6"
		main.start_level()
		await wait(200)
		main.world._win()
		await wait(150)
		assert(main.state == main.State.COMIC and find_button("comic", "Skip"))
		await tap(find_button("comic", "Skip").get_global_rect().get_center())
		await wait(30)
		assert(main.screens.comic.is_read() and main.state == main.State.COMIC)
		_check_words("closing")
		if way == 0:
			await shot("comic-closing")
			await tap(find_button("comic", "See your result").get_global_rect().get_center())
			assert(main.state == main.State.CLEARED)
			await shot("comic-result")
		else:
			await tap(find_button("comic", main.harder_label()).get_global_rect().get_center())
			assert(main.state == main.State.STORY and main.difficulty == 1, "It opens the next difficulty")
			await shot("comic-harder")
	main.set_difficulty(2)
	assert(main.harder_label() == "Play Impossible again")
	main.play_harder()
	assert(main.state == main.State.STORY and main.difficulty == 2, "Nothing is harder than Impossible")
	main.set_difficulty(0)
	main.open_brief("21-6")
	await wait(5)
	await tap(find_button("brief", "Read the closing page").get_global_rect().get_center())
	assert(main.state == main.State.COMIC)
	await wait(900)
	await tap(find_button("comic", "Back").get_global_rect().get_center())
	assert(main.state == main.State.BRIEF)


func _check_words(id: String) -> void:
	var comic: ComicPage = main.screens.comic
	for p: Dictionary in comic.page.panels:
		var box := ComicPage.around(comic.outline(p))
		var others: Array[Rect2] = []
		for w: Array in p.words:
			if w[0] == "sfx":
				continue
			var r := comic.room_for(w, box)
			if not box.grow(1.0).encloses(r):
				push_error("%s, panel %s: these words don't fit: %s" % [id, p.pic, w[1]])
			for o in others:
				if o.intersects(r):
					push_error("%s, panel %s: words cover each other: %s" % [id, p.pic, w[1]])
			others.append(r)
