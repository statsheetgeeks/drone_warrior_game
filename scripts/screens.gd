extends CanvasLayer
## The title, the lists of opponents and arenas, the pause, win and lose pages, and the pause button.

signal play
signal again
signal resume
signal pause
signal home
signal sound_toggled
signal over                    ## start this run or battle again from the beginning
signal pick_rival              ## show the list of opponents
signal rival_picked(id: String)
signal arena_picked(id: String)
signal rematch
signal pick_arena
signal buzz_toggled
signal settings                ## the page with the switches and the credits
signal licenses
signal revive                  ## watch an ad to go on with the level
signal privacy                 ## change what you allow the ads to use
signal story                   ## show the areas and their levels
signal level_picked(id: String)
signal difficulty_picked(d: int)
signal fight                   ## start the level in the briefing
signal next_level
signal comic_done               ## leave the comic page for the level behind it
signal harder                  ## the button on the closing page
signal closing_again           ## read the closing page again
signal comic_again             ## read the page of the level in the briefing again

const INK := Color("151d24")
const ORANGE := Color("ff8a1f")
const CYAN := Color("35d3d6")
const BOLD := preload("res://fonts/ChakraPetch-Bold.ttf")
const PLAIN := preload("res://fonts/ChakraPetch-SemiBold.ttf")

var _pages := {}
var _pause: Button
var _switches := {"sound": [], "buzz": []}   ## the buttons that show each switch: on the pause page and in the settings
var _licenses: VBoxContainer
var _won: Label
var _won_title: Label
var _lost: Label
var _again: Button
var _logo: Control
var _heads: Array[MarginContainer] = []   ## the tops of the lists, which stay clear of the camera cutout
var _records := {}
var _result_title: Label
var _result_score: Label
var _result: Label
var _story_levels := {}        ## the button of each level
var _story_done: Label
var _tabs: Array[Button] = []  ## one for each difficulty
var _brief: VBoxContainer
var _brief_title: Label
var _cleared: VBoxContainer
var _cleared_title: Label
var _cleared_text: Label
var _next: Button
var _failed_title: Label
var comic := ComicPage.new()
var _comic_room: MarginContainer
var _comic_on: Button
var _comic_off: Button         ## only on the closing page: leave without playing again
var _harder := ""              ## what the button on the closing page says, or nothing on the other pages
var _failed_text: Label
var _revive: Button
var _ad_title: Label
var _ad_text: Label
var _privacy: Button


func build(sound_on: bool, buzz_on: bool) -> void:
	_pause = _button("II", func() -> void: pause.emit(), false)
	_pause.custom_minimum_size = Vector2(48, 48)
	_pause.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	add_child(_pause)
	_title()
	var box := _page("paused")
	box.add_child(_label("Paused", 34))
	box.add_child(_button("Resume", func() -> void: resume.emit()))
	_add_switches(box)
	box.add_child(_button("Start over", func() -> void: over.emit(), false))
	box.add_child(_button("Quit to title", func() -> void: home.emit(), false))
	box = _page("lost")
	box.add_child(_label("Drone down", 34))
	_lost = _label("", 17, PLAIN)
	box.add_child(_lost)
	_again = _button("Try again", func() -> void: again.emit())
	box.add_child(_again)
	box.add_child(_button("Quit to title", func() -> void: home.emit(), false))
	box = _page("won")
	_won_title = _label("Proving Ground cleared", 28)
	box.add_child(_won_title)
	_won = _label("", 17, PLAIN)
	box.add_child(_won)
	box.add_child(_button("Play again", func() -> void: play.emit()))
	box.add_child(_button("Quit to title", func() -> void: home.emit(), false))
	box = _page("result")
	_result_title = _label("", 34)
	box.add_child(_result_title)
	_result_score = _label("", 52)
	_result_score.add_theme_color_override("font_color", ORANGE)
	box.add_child(_result_score)
	_result = _label("", 17, PLAIN)
	box.add_child(_result)
	box.add_child(_button("Rematch", func() -> void: rematch.emit()))
	box.add_child(_button("Change arena", func() -> void: pick_arena.emit(), false))
	box.add_child(_button("Change opponent", func() -> void: pick_rival.emit(), false))
	box.add_child(_button("Quit to title", func() -> void: home.emit(), false))
	_story()
	_comic()
	_rivals()
	_arenas()
	_settings()
	show_switches(sound_on, buzz_on)


func _title() -> void:
	var page := Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(page)
	_pages.title = page
	var shade := TextureRect.new()
	var ramp := Gradient.new()
	ramp.offsets = [0.0, 0.42, 0.68, 1.0]
	ramp.colors = [Color(INK, 0.95), Color(INK, 0.35), Color(INK, 0.45), Color(INK, 0.97)]
	var fill := GradientTexture2D.new()
	fill.gradient = ramp
	fill.fill_to = Vector2(0, 1)
	shade.texture = fill
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_child(shade)
	var hero := TextureRect.new()
	hero.texture = preload("res://art/hero.png")
	hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero.set_anchors_preset(Control.PRESET_FULL_RECT)
	hero.anchor_top = 0.2
	hero.anchor_bottom = 0.83
	page.add_child(hero)
	_logo = VBoxContainer.new()
	_logo.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_logo.add_theme_constant_override("separation", -22)
	var one := _label("DRONE", 62)
	var two := _label("WARRIOR", 62)
	two.add_theme_color_override("font_color", ORANGE)
	_logo.add_child(one)
	_logo.add_child(two)
	page.add_child(_logo)
	var low := VBoxContainer.new()
	low.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	low.grow_vertical = Control.GROW_DIRECTION_BEGIN
	low.offset_bottom = -30
	low.offset_left = 40
	low.offset_right = -40
	low.add_theme_constant_override("separation", 10)
	low.add_child(_button("Story", func() -> void: story.emit()))
	low.add_child(_button("Head-to-head", func() -> void: pick_rival.emit(), false))
	low.add_child(_button("Settings", func() -> void: settings.emit(), false))
	page.add_child(low)


# ---- The story

func _story() -> void:
	var cards := _list("story", "Story", func() -> void: home.emit())
	var head_row := _heads[-1].get_child(0)
	head_row.add_theme_constant_override("separation", 8)
	head_row.get_child(1).size_flags_stretch_ratio = 0.01     # the tabs get all the room that the title leaves
	head_row.get_child(1).autowrap_mode = TextServer.AUTOWRAP_OFF
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 3)
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_row.add_child(tabs)
	for d in Story.DIFFICULTIES.size():
		var tab := _button(Story.DIFFICULTIES[d].name, func() -> void: difficulty_picked.emit(d), false)
		tab.add_theme_font_size_override("font_size", 13)
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(tab)
		_tabs.append(tab)
	_story_done = _line(cards, "", 14, Color(1, 1, 1, 0.8))
	for a in Story.AREAS.size():
		var area := Story.AREAS[a]
		var panel := PanelContainer.new()
		panel.mouse_filter = Control.MOUSE_FILTER_PASS
		var back := StyleBoxFlat.new()
		back.bg_color = Color("22303a")
		back.set_corner_radius_all(6)
		back.set_content_margin_all(10)
		panel.add_theme_stylebox_override("panel", back)
		cards.add_child(panel)
		var all := VBoxContainer.new()
		all.mouse_filter = Control.MOUSE_FILTER_IGNORE
		all.add_theme_constant_override("separation", 8)
		panel.add_child(all)
		var head := HBoxContainer.new()
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_theme_constant_override("separation", 10)
		all.add_child(head)
		for id in Story.bosses(area):
			head.add_child(Pictures.Portrait.new(id, 52.0 if area.has("boss2") else 58.0))
		var words := VBoxContainer.new()
		words.mouse_filter = Control.MOUSE_FILTER_IGNORE
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_theme_constant_override("separation", 0)
		head.add_child(words)
		_line(words, "Area %d: %s" % [a + 1, area.kind.to_lower()], 14, ORANGE, BOLD)
		_line(words, area.name, 20, Color.WHITE, BOLD)
		_line(words, area.note if area.has("note") else "Bosses: " + Story.boss_names(area) if area.has("boss2") else "Boss: %s, %s" % [Story.boss_names(area), Troops.about(area.boss).title.to_lower()], 14, Color(1, 1, 1, 0.8))
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 6)
		all.add_child(row)
		for n in Story.count(a):
			var id := "%d-%d" % [a + 1, n + 1]
			var b := _button(Story.label(id), func() -> void: level_picked.emit(id), false)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.mouse_filter = Control.MOUSE_FILTER_PASS   # so that a finger can scroll the list from here
			row.add_child(b)
			_story_levels[id] = b
	cards.add_child(_button("Training: Proving Ground", func() -> void: play.emit(), false))

	_brief = _list("brief", "", func() -> void: story.emit())
	_brief_title = _heads[-1].find_children("*", "Label", true, false)[0]

	var box := _page("cleared")
	_cleared_title = _label("", 32)
	box.add_child(_cleared_title)
	_cleared_text = _label("", 17, PLAIN)
	box.add_child(_cleared_text)
	_next = _button("", func() -> void: next_level.emit())
	box.add_child(_next)
	box.add_child(_button("Play again", func() -> void: fight.emit(), false))
	box.add_child(_button("All levels", func() -> void: story.emit(), false))
	box = _page("failed")
	_failed_title = _label("Drone down", 34)
	box.add_child(_failed_title)
	_failed_text = _label("", 17, PLAIN)
	box.add_child(_failed_text)
	_revive = _button("Watch an ad to revive", func() -> void: revive.emit())
	_revive.add_theme_font_size_override("font_size", 20)
	box.add_child(_revive)
	box.add_child(_button("Try again", func() -> void: fight.emit()))
	box.add_child(_button("All levels", func() -> void: story.emit(), false))
	box = _page("ad")
	_ad_title = _label("", 32)
	box.add_child(_ad_title)
	_ad_text = _label("", 17, PLAIN)
	box.add_child(_ad_text)


func _comic() -> void:
	var page := ColorRect.new()
	page.color = INK
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	_pages.comic = page
	_comic_room = MarginContainer.new()
	_comic_room.set_anchors_preset(Control.PRESET_FULL_RECT)
	_comic_room.add_theme_constant_override("margin_bottom", 14)
	page.add_child(_comic_room)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 8)
	_comic_room.add_child(all)
	comic.size_flags_vertical = Control.SIZE_EXPAND_FILL
	comic.clip_contents = true
	all.add_child(comic)
	_comic_on = _button("", func() -> void:
		if _harder == "":
			comic_done.emit()
		elif comic.is_read():
			harder.emit()
		else:   # nobody should miss the end by accident
			comic.finish(), true)
	_comic_on.custom_minimum_size.y = 48
	all.add_child(_comic_on)
	_comic_off = _button("", func() -> void: comic_done.emit(), false)
	_comic_off.custom_minimum_size.y = 40
	all.add_child(_comic_off)
	comic.read.connect(func() -> void: _light_comic(true))


## The button says Skip until every panel is out.
func _light_comic(lit: bool) -> void:
	_comic_on.text = "Skip" if not lit else "Continue" if _harder == "" else _harder
	_comic_on.add_theme_font_size_override("font_size", 24 if _harder == "" or not lit else 18)
	_comic_off.disabled = not lit
	_comic_off.modulate.a = float(lit)
	_comic_on.add_theme_stylebox_override("normal", _face(ORANGE if lit else Color("2b3842")))
	_comic_on.add_theme_stylebox_override("hover", _face(ORANGE if lit else Color("2b3842")))
	_comic_on.add_theme_stylebox_override("pressed", _face((ORANGE if lit else Color("2b3842")).darkened(0.2)))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		_comic_on.add_theme_color_override(state, INK if lit else Color.WHITE)


## Only the closing page has a second button. again is what the first one says there, and leave the second.
func fill_comic(page: Dictionary, again := "", leave := "") -> void:
	_harder = again
	_comic_off.visible = again != ""
	_comic_off.text = leave
	_light_comic(false)
	comic.open(page)


## times: your best time for each level that you have beaten on this difficulty
func show_story(times: Dictionary, difficulty: int) -> void:
	for d in _tabs.size():
		var on := d == difficulty
		for look: String in ["normal", "hover", "pressed"]:
			var s := _face(ORANGE if on else Color("2b3842"))
			s.content_margin_left = 3
			s.content_margin_right = 3
			_tabs[d].add_theme_stylebox_override(look, s)
			_tabs[d].add_theme_color_override("font_color" if look == "normal" else "font_%s_color" % look, INK if on else Color.WHITE)
	for id: String in _story_levels:
		var b: Button = _story_levels[id]
		b.add_theme_color_override("font_color", Color("6ff0a0") if times.has(id) else Color.WHITE)
		b.add_theme_stylebox_override("normal", _face(Color("1f5a4a") if times.has(id) else Color("a5442c") if id.ends_with("5") or id.begins_with("21") else Color("3a4b58")))
	var more := roundi((float(Story.DIFFICULTIES[difficulty].harder) - 1.0) * 100.0)
	_story_done.text = "%d of %d levels beaten. Every level is open, so start anywhere." % [times.size(), Story.ids().size()] if more == 0 \
		else "%d%% more enemies and health, %d%% faster fire.\n%d of %d levels beaten on %s." % [more, more, times.size(), Story.ids().size(), Story.DIFFICULTIES[difficulty].name]


func story_top() -> void:
	(_pages.story.find_children("*", "ScrollContainer", true, false)[0] as ScrollContainer).scroll_vertical = 0


func _face(col: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(6)
	return s


## What waits in this level, and what to do about it
func fill_brief(id: String, level: Dictionary, best: float, difficulty := 0) -> void:
	_brief_title.text = "%s  %s" % [Story.label(id), level.name]
	for old in _brief.get_children():
		_brief.remove_child(old)
		old.queue_free()
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 14)
	_brief.add_child(top)
	top.add_child(Pictures.ArenaMap.new(level, 118.0))
	var words := VBoxContainer.new()
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(words)
	_line(words, Story.area_of(id).name + (", " + Story.DIFFICULTIES[difficulty].name if difficulty > 0 else ""), 14, ORANGE, BOLD)
	_line(words, level.about, 15, Color(1, 1, 1, 0.9))
	_line(words, level.tip, 14, Color("ffd257"))
	if best > 0.0:
		_line(words, "Your best: " + clock(best), 14, Color("6ff0a0"))
	_brief.add_child(_button("Fight", func() -> void: fight.emit()))
	if Comics.before(id) >= 0:
		_brief.add_child(_button("Read the story page", func() -> void: comic_again.emit(), false))
	if Story.after(id) == "" and best > 0.0:
		_brief.add_child(_button("Read the closing page", func() -> void: closing_again.emit(), false))
	_line(_brief, "You'll meet", 18, Color.WHITE, BOLD)
	for enemy in Story.enemies(level):
		var is_boss: bool = enemy in Story.bosses(level)
		var info := Troops.about(enemy)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 12)
		_brief.add_child(row)
		row.add_child(Pictures.Portrait.new(enemy, 58.0))
		var side := VBoxContainer.new()
		side.mouse_filter = Control.MOUSE_FILTER_IGNORE
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		side.add_theme_constant_override("separation", 0)
		row.add_child(side)
		var name_: String = info.name
		if is_boss:
			name_ = "Boss: " + name_
		elif Story.is_new(enemy, id):
			name_ += "  (new)"
		_line(side, name_, 17, Color("ff8f70") if is_boss else Color.WHITE, BOLD)
		_line(side, info.about, 14, Color(1, 1, 1, 0.85))


func fill_cleared(id: String, level: Dictionary, time: float, best: float, downed: int) -> void:
	var after := Story.after(id)
	_cleared_title.text = Story.boss_names(level) + (" are down!" if level.has("boss2") else " is down!") if level.has("boss") else "%s cleared" % level.name
	_cleared_text.text = "Time %s%s\nEnemies beaten: %d" % [clock(time), "  (your best)" if time <= best else "\nYour best %s" % clock(best), downed]
	if after == "":
		_cleared_text.text += "\n\nThe base has fallen, and the robots are beaten. You did it!"
	elif level.has("boss") and Story.area_of(id) != Story.area_of(after):
		_cleared_text.text += "\n\n%s is free. Next: %s." % [Story.area_of(id).name, Story.area_of(after).name]
	_next.visible = after != ""
	_next.text = "Next: " + Story.label(after)


func fill_failed(level: Dictionary, wave: int, waves: int, siege: Siege = null, can_revive := false, note := "") -> void:
	_failed_title.text = "Drone down"
	_failed_text.text = siege.how_far() + "\n" if siege else "You reached the boss%s.\n" % ("es" if level.has("together") else "") if level.has("boss") and wave == waves else "You reached wave %d of %d.\n" % [maxi(1, wave), waves]
	_failed_text.text += level.tip if note == "" else note
	if can_revive:
		_failed_text.text += "\n\nWatch an ad to the end, and you go on from here with full health. Once per try."
	_revive.visible = can_revive


## What the screen says while an ad opens, and behind it
func fill_ad(title: String, text: String) -> void:
	_ad_title.text = title
	_ad_text.text = text


func show_privacy(on: bool) -> void:
	_privacy.visible = on


# ---- Picking an opponent and an arena

func _list(key: String, title: String, back: Callable) -> VBoxContainer:
	var page := ColorRect.new()
	page.color = Color(INK, 0.93)
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	_pages[key] = page
	var all := VBoxContainer.new()
	all.set_anchors_preset(Control.PRESET_FULL_RECT)
	all.add_theme_constant_override("separation", 0)
	page.add_child(all)
	var head := MarginContainer.new()
	for side: String in ["left", "right", "bottom"]:
		head.add_theme_constant_override("margin_" + side, 12)
	all.add_child(head)
	_heads.append(head)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	head.add_child(row)
	var b := _button("<", back, false)
	b.custom_minimum_size.x = 48
	row.add_child(b)
	var name_ := _label(title, 24)
	name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(name_)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.scroll_deadzone = 12
	all.add_child(scroll)
	var room := MarginContainer.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.mouse_filter = Control.MOUSE_FILTER_PASS
	for side: String in ["left", "right"]:
		room.add_theme_constant_override("margin_" + side, 12)
	room.add_theme_constant_override("margin_bottom", 28)
	scroll.add_child(room)
	var cards := VBoxContainer.new()
	cards.add_theme_constant_override("separation", 10)
	cards.mouse_filter = Control.MOUSE_FILTER_PASS
	room.add_child(cards)
	return cards


## A card is a button with a picture on the left and words on the right. It returns both places to fill.
func _card(cards: VBoxContainer, pressed: Callable) -> Array[VBoxContainer]:
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	cards.add_child(card)
	var b := _button("", pressed, false)
	b.mouse_filter = Control.MOUSE_FILTER_PASS   # so that a finger can scroll the list from here
	card.add_child(b)
	var room := MarginContainer.new()
	room.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		room.add_theme_constant_override("margin_" + side, 10)
	card.add_child(room)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 12)
	room.add_child(row)
	var out: Array[VBoxContainer] = []
	for i in 2:
		var side := VBoxContainer.new()
		side.mouse_filter = Control.MOUSE_FILTER_IGNORE
		side.add_theme_constant_override("separation", 3)
		side.alignment = BoxContainer.ALIGNMENT_CENTER
		if i == 0:
			side.custom_minimum_size.x = 90
		else:
			side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(side)
		out.append(side)
	return out


func _line(box: Control, text: String, size: int, col := Color.WHITE, font: Font = PLAIN) -> Label:
	var l := _label(text, size, font)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("line_spacing", 0)
	box.add_child(l)
	return l


func _rivals() -> void:
	var cards := _list("rivals", "Pick your opponent", func() -> void: home.emit())
	var robots := false
	for r in Rivals.LIST:
		if r.id == Rivals.LIST[0].id:
			_line(cards, "Drones", 20, ORANGE, BOLD)
		elif r.has("robot") and not robots:
			robots = true
			_line(cards, "Robots", 20, ORANGE, BOLD)
		var sides := _card(cards, func() -> void: rival_picked.emit(r.id))
		sides[0].add_child(Pictures.Portrait.new(r.id, 90.0))
		var level := _line(sides[0], r.level, 15, {"Easy": Color("6ff0a0"), "Medium": Color("ffd257"), "Hard": Color("ff6a4d")}[r.level], BOLD)
		level.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_records[r.id] = _line(sides[0], "", 13, Color(1, 1, 1, 0.75))
		_records[r.id].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_line(sides[1], "%s, %s" % [Troops.about(r.id).name, r.title.to_lower()], 19, Color.WHITE, BOLD)
		_line(sides[1], r.about, 14, Color(1, 1, 1, 0.85))
		_line(sides[1], "+ " + r.strong, 14, Color("6ff0a0"))
		_line(sides[1], "– " + r.weak, 14, Color("ff9a80"))
		var bars := GridContainer.new()
		bars.columns = 4
		bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bars.add_theme_constant_override("h_separation", 8)
		bars.add_theme_constant_override("v_separation", 0)
		sides[1].add_child(bars)
		for key: String in r.bars:
			var l := _line(bars, key, 14, Color(1, 1, 1, 0.85))
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
			bars.add_child(Pictures.Dots.new(r.bars[key]))


func _arenas() -> void:
	var cards := _list("arenas", "Pick the arena", func() -> void: pick_rival.emit())
	for id: String in Duel.ARENAS:
		var map := Duel.load_arena(id)
		var sides := _card(cards, func() -> void: arena_picked.emit(id))
		sides[0].add_child(Pictures.ArenaMap.new(map))
		_line(sides[1], map.kind, 14, ORANGE, BOLD)
		_line(sides[1], map.name, 20, Color.WHITE, BOLD)
		_line(sides[1], map.about, 14, Color(1, 1, 1, 0.85))
		_line(sides[1], map.tip, 14, Color("ffd257"))


## How often you beat each opponent: {id: [wins, losses]}
func show_records(records: Dictionary) -> void:
	for id: String in _records:
		var r: Array = records.get(id, [0, 0])
		_records[id].text = "Won %d, lost %d" % [r[0], r[1]] if r[0] + r[1] > 0 else "Not fought yet"


func fill_result(duel: Duel) -> void:
	var name_: String = Troops.about(duel.rival.id).name
	_result_title.text = "You beat %s!" % name_ if duel.yours > duel.theirs else "%s wins" % name_
	_result_score.text = "%d – %d" % [duel.yours, duel.theirs]
	_result.text = "%s\nTime in the air: %s" % [duel.arena.name, clock(duel.time)]
	if duel.yours < duel.theirs:
		_result.text += "\nIts weakness: " + String(duel.rival.weak).to_lower()


func _page(key: String) -> VBoxContainer:
	var page := ColorRect.new()
	page.color = Color(INK, 0.72)
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(page)
	_pages[key] = page
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.add_child(middle)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 280
	box.add_theme_constant_override("separation", 14)
	middle.add_child(box)
	return box


func _label(text: String, size: int, font: Font = BOLD) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _button(text: String, pressed: Callable, main := true) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size.y = 58 if main else 48
	b.add_theme_font_override("font", BOLD)
	b.add_theme_font_size_override("font_size", 24 if main else 18)
	for look: String in ["normal", "hover", "pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = ORANGE if main else Color("2b3842e6")
		if look == "pressed":
			s.bg_color = s.bg_color.darkened(0.2)
		s.set_corner_radius_all(6)
		b.add_theme_stylebox_override(look, s)
		b.add_theme_color_override("font_color" if look == "normal" else "font_%s_color" % look, INK if main else Color.WHITE)
	b.pressed.connect(pressed)
	return b


func open(key: String) -> void:
	for k: String in _pages:
		_pages[k].visible = k == key
	if key != "comic":
		comic.close()
	_pause.visible = key == "play"


func fit(top: float) -> void:
	# On a screen wider than a phone's, the comic stays as narrow as a page.
	var whole := get_viewport().get_visible_rect().size
	var side := int(maxf(8.0, (whole.x - whole.y * 0.62) / 2.0))
	_comic_room.add_theme_constant_override("margin_left", side)
	_comic_room.add_theme_constant_override("margin_right", side)
	_comic_room.add_theme_constant_override("margin_top", int(top) + 8)
	_pause.offset_left = -60
	_pause.offset_right = -12
	_pause.offset_top = top + 12
	_pause.offset_bottom = top + 60
	_logo.offset_top = top + 34
	for h in _heads:
		h.add_theme_constant_override("margin_top", int(top) + 12)


func show_switches(sound_on: bool, buzz_on: bool) -> void:
	for b: Button in _switches.sound:
		b.text = "Sound: on" if sound_on else "Sound: off"
	for b: Button in _switches.buzz:
		b.text = "Vibration: on" if buzz_on else "Vibration: off"


func _add_switches(box: VBoxContainer) -> void:
	_switches.sound.append(_button("", func() -> void: sound_toggled.emit(), false))
	_switches.buzz.append(_button("", func() -> void: buzz_toggled.emit(), false))
	box.add_child(_switches.sound[-1])
	box.add_child(_switches.buzz[-1])


# ---- Settings and credits

func _settings() -> void:
	var cards := _list("settings", "Settings", func() -> void: home.emit())
	_add_switches(cards)
	_privacy = _button("Ad privacy choices", func() -> void: privacy.emit(), false)
	_privacy.visible = false
	cards.add_child(_privacy)
	_line(cards, "Credits", 18, ORANGE, BOLD)
	_line(cards, "Drone Warrior %s" % ProjectSettings.get_setting("application/config/version"), 15)
	_line(cards, "Made with Godot Engine, which is free under the MIT license (godotengine.org/license).", 15, Color(1, 1, 1, 0.85))
	_line(cards, "Fonts: Chakra Petch, Bangers and Comic Neue, under the SIL Open Font License.", 15, Color(1, 1, 1, 0.85))
	cards.add_child(_button("Licenses", func() -> void: licenses.emit(), false))
	_licenses = _list("licenses", "Licenses", func() -> void: settings.emit())


## The notices that Godot, the parts it is made of, and the fonts ask every game to pass on. They are long, so they
## are only put on the page when somebody opens it.
func fill_licenses() -> void:
	if _licenses.get_child_count() > 0:
		return
	_notice("Godot Engine", Engine.get_license_text())
	for font: String in ["ChakraPetch", "Bangers", "ComicNeue"]:
		_notice("Font: " + font.capitalize(), FileAccess.get_file_as_string("res://fonts/%s-OFL.txt" % font))
	_notice("Poing Studios AdMob plugin", FileAccess.get_file_as_string("res://addons/admob_export/LICENSE.txt"))
	_notice("Google Mobile Ads, on Android", "With AndroidX and Kotlin, under the Apache License 2.0, which is further down.")
	var parts := PackedStringArray()
	for part: Dictionary in Engine.get_copyright_info():
		for p: Dictionary in part.parts:
			parts.append("%s\n© %s\nLicense: %s" % [part.name, "\n© ".join(p.copyright), p.license])
	_notice("Parts of Godot Engine", "\n\n".join(parts))
	var texts := Engine.get_license_info()
	for id: String in texts:
		_notice(id, texts[id])


func _notice(title: String, text: String) -> void:
	_line(_licenses, title, 16, ORANGE, BOLD)
	_line(_licenses, text.strip_edges(), 11, Color(1, 1, 1, 0.8))


func fill_lost(left: int, all: int) -> void:
	if left == all:
		_lost.text = "Buildings stop bullets. Hide while a robot fires, then slide out and shoot."
		_again.text = "Try again"
	else:
		_lost.text = "%s left. The ones you destroyed stay destroyed." % ("1 war robot is" if left == 1 else "%d war robots are" % left)
		_again.text = "Keep going"


func fill_won(time: float, best: float, record: bool, downed: int, hits: int) -> void:
	_won.text = "Time %s%s\nEnemy drones shot down: %d\nHits taken: %d" % [clock(time), "  (your best)" if record else "\nYour best %s" % clock(best), downed, hits]


static func clock(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]
