extends "res://tests/check_duel_screens.gd"
## Goes through the settings and the credits with simulated touches, and checks that the switches are remembered.
##   godot --path . --resolution 720x1560 --fixed-fps 60 --script res://tests/check_settings.gd -- /folder/for/pictures

func _run() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://drone_warrior.cfg"))
	await _open()
	assert(main.sound_on and main.buzz_on)   # a phone without a save file, or with an older one
	await shot("1-title")
	await press("title", "Settings")
	assert(main.state == main.State.SETTINGS)
	await shot("2-settings")
	await press("settings", "Vibration: on")
	await press("settings", "Sound: on")
	assert(not main.sound_on and not main.buzz_on and not main.sound.buzz_on and AudioServer.is_bus_mute(0))
	await shot("3-off")
	await press("settings", "Licenses")
	assert(main.state == main.State.LICENSES)
	await shot("4-licenses")
	var words := ""
	for l: Label in main.screens._licenses.find_children("*", "Label", true, false):
		words += l.text
	for must: String in ["Permission is hereby granted", "Chakra Petch", "Bangers", "Comic Neue", "FreeType"]:
		assert(must in words, must)
	main._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert(main.state == main.State.SETTINGS)
	main._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert(main.state == main.State.TITLE)
	# After a restart both are still off, and the pause page shows the same switches
	main.free()
	await _open()
	assert(not main.sound_on and not main.buzz_on and not main.sound.buzz_on)
	main.start()
	await wait(5)
	main._toggle_pause()
	await shot("5-pause")
	await press("paused", "Vibration: off")
	await press("paused", "Sound: off")
	assert(main.sound_on and main.buzz_on and find_button("settings", "Vibration: on") != null)
	print("SETTINGS GOOD")
	quit()


func _open() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.test_cutout = 30.0
	root.add_child(main)
	await wait(20)


func press(page: String, text: String) -> void:
	await tap(find_button(page, text).get_global_rect().get_center())
