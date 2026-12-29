extends CanvasLayer
## The title, pause, win and lose pages, and the pause button.

signal play
signal again
signal resume
signal pause
signal home
signal sound_toggled

const INK := Color("151d24")
const ORANGE := Color("ff8a1f")
const CYAN := Color("35d3d6")
const BOLD := preload("res://fonts/ChakraPetch-Bold.ttf")
const PLAIN := preload("res://fonts/ChakraPetch-SemiBold.ttf")

var _pages := {}
var _pause: Button
var _sound: Button
var _won: Label
var _won_title: Label
var _lost: Label
var _again: Button
var _logo: Control


func build(sound_on: bool) -> void:
	_pause = _button("II", func() -> void: pause.emit(), false)
	_pause.custom_minimum_size = Vector2(48, 48)
	_pause.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	add_child(_pause)
	_title()
	var box := _page("paused")
	box.add_child(_label("Paused", 34))
	box.add_child(_button("Resume", func() -> void: resume.emit()))
	_sound = _button("", func() -> void: sound_toggled.emit(), false)
	box.add_child(_sound)
	box.add_child(_button("Start over", func() -> void: play.emit(), false))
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
	show_sound(sound_on)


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
	low.add_child(_button("Play", func() -> void: play.emit()))
	low.add_child(_label("Destroy the 3 war robots", 16, PLAIN))
	page.add_child(low)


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
	_pause.visible = key == "play"


func fit(top: float) -> void:
	_pause.offset_left = -60
	_pause.offset_right = -12
	_pause.offset_top = top + 12
	_pause.offset_bottom = top + 60
	_logo.offset_top = top + 34


func show_sound(on: bool) -> void:
	_sound.text = "Sound: on" if on else "Sound: off"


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
