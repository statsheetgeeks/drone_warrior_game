extends Node
## Runs the game: switches between screens, passes touches to your drone, and saves settings.

const SAVE := "user://drone_warrior.cfg"
const MAP := "res://maps/proving_ground.json"
const THUMB := 46.0             ## how far a thumb slides for full speed
const TICK := 1.0 / 60.0

enum State { TITLE, PLAY, PAUSED, LOST, WON, RIVALS, ARENAS, RESULT, STORY, BRIEF, CLEARED, FAILED, COMIC, SETTINGS, LICENSES, AD }
const COUNTDOWN := 2.4          ## seconds before each round of a duel
const AFTER := 2.2              ## seconds after a kill before the next round

var state := State.TITLE
var world: World
var map: Dictionary
var duel: Duel                  ## the head-to-head battle being fought, or null in the story
var rival := "gnat"             ## the opponent picked last
var arena := "urban"
var level_id := ""              ## the story level that was picked last
var level := {}                 ## the story level being played, or empty
var difficulty := 0             ## how hard the story is: a place in Story.DIFFICULTIES
var all_times: Array[Dictionary] = [{}, {}, {}]   ## for each difficulty, your best time in each story level that you have beaten there
var times: Dictionary:          ## the ones for the difficulty that is chosen
	get: return all_times[difficulty]
var pages_read := {}            ## the levels whose comic page you have read
var _closing := false           ## the comic page on show is the closing one
var records := {}               ## battles won and lost against each opponent
var _intro := 0.0
var best := 0.0                 ## your best time in seconds, or 0 for none yet
var sound_on := true
var buzz_on := true             ## the phone vibrates when you are hit
var calm := false               ## the phone asks for less motion
var test_cutout := 0.0          ## tests set this to stand in for a phone's camera cutout
var _fingers := [-1, -1]        ## the finger that moves the drone, and the one that turns it
var _time := 0.0                ## the time of this run, counting the tries before this one
var _downed := 0
var _hits := 0
var _freeze := 0.0
var _ending := 0.0
var _say := 0.0                 ## seconds left of the big words in a level
var _told := {}
var _revived := false           ## you were revived in this try, which can only be once
var ads := Ads.new()

@onready var view: Node2D = $View
@onready var screens: CanvasLayer = $Screens
@onready var sound: Node = $Sound


func _ready() -> void:
	map = World.load_map(MAP)
	calm = DisplayServer.accessibility_should_reduce_animation() == 1
	view.calm = calm
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK:
		best = cfg.get_value("best", "proving_ground", 0.0)
		sound_on = cfg.get_value("settings", "sound", true)
		buzz_on = cfg.get_value("settings", "vibration", true)
		for r in Rivals.LIST:
			records[r.id] = cfg.get_value("duels", r.id, [0, 0])
		for id in Story.ids():
			for d in all_times.size():
				if cfg.has_section_key(_story_key(d), id):
					all_times[d][id] = cfg.get_value(_story_key(d), id)
		difficulty = clampi(cfg.get_value("settings", "difficulty", 0), 0, Story.DIFFICULTIES.size() - 1)
		for id: String in cfg.get_value("comics", "read", []):
			pages_read[id] = true
	sound.set_on(sound_on)
	sound.buzz_on = buzz_on
	screens.build(sound_on, buzz_on)
	screens.play.connect(func() -> void: start())
	screens.again.connect(func() -> void: start(world.broken()))
	screens.resume.connect(func() -> void: _show(State.PLAY))
	screens.pause.connect(func() -> void: _show(State.PAUSED))
	screens.home.connect(_go_home)
	screens.over.connect(func() -> void:
		if duel:
			start_duel()
		elif level:
			start_level()
		else:
			start())
	screens.pick_rival.connect(_pick_rival)
	screens.pick_arena.connect(func() -> void: _show(State.ARENAS))
	screens.rival_picked.connect(func(id: String) -> void:
		rival = id
		_show(State.ARENAS))
	screens.arena_picked.connect(func(id: String) -> void:
		arena = id
		start_duel())
	screens.rematch.connect(func() -> void: start_duel())
	screens.story.connect(open_story)
	screens.level_picked.connect(open_level)
	screens.difficulty_picked.connect(set_difficulty)
	screens.comic_done.connect(func() -> void:
		if _closing:
			if level and world.won:
				_show(State.CLEARED)
			else:
				open_brief(level_id)
			return
		pages_read[level_id] = true
		_save()
		open_brief(level_id))
	screens.comic_again.connect(func() -> void: open_comic(level_id))
	screens.closing_again.connect(open_closing)
	screens.harder.connect(play_harder)
	screens.comic.calm = calm
	screens.comic.noise.connect(func(kind: String) -> void: sound.play(kind, 0.35))
	screens.fight.connect(func() -> void: start_level())
	screens.next_level.connect(func() -> void: open_level(Story.after(level_id)))
	screens.show_records(records)
	screens.show_story(times, difficulty)
	screens.sound_toggled.connect(func() -> void:
		sound_on = not sound_on
		sound.set_on(sound_on)
		ads.muted = not sound_on
		screens.show_switches(sound_on, buzz_on)
		_save())
	screens.buzz_toggled.connect(func() -> void:
		buzz_on = not buzz_on
		sound.buzz_on = buzz_on
		sound.buzz(80)   # so that you feel what you switched on
		screens.show_switches(sound_on, buzz_on)
		_save())
	screens.revive.connect(_watch_to_revive)
	screens.privacy.connect(ads.open_privacy_choices)
	ads.privacy_changed.connect(func() -> void: screens.show_privacy(ads.has_privacy_choices()))
	ads.muted = not sound_on
	add_child(ads)
	screens.settings.connect(func() -> void: _show(State.SETTINGS))
	screens.licenses.connect(func() -> void:
		screens.fill_licenses()
		_show(State.LICENSES))
	get_viewport().size_changed.connect(_fit)
	_make_world([])
	_show(State.TITLE)


## Start a run. With broken, try again without the robots you already beat.
func start(broken: Array = []) -> void:
	if broken.is_empty():
		_time = 0.0
		_downed = 0
		_hits = 0
	else:
		_time += world.time
		_downed += world.downed
		_hits += world.hits
	_make_world(broken)
	_show(State.PLAY)


func _make_world(broken: Array) -> void:
	duel = null
	level = {}
	view.setup(map)
	_enter(World.new(map, broken))


func _enter(w: World) -> void:
	world = w
	world.event.connect(_on_event)
	view.duel = duel
	view.banner = ""
	_ending = 0.0
	_freeze = 0.0
	view.world = world
	_fit()
	view.jump()


# ---- The levels of the story

func open_story() -> void:
	if level:
		_make_world([])
	screens.show_story(times, difficulty)
	_show(State.STORY)


## The tabs at the top of the Story page. Each difficulty has its own record of the levels that you have beaten.
func set_difficulty(d: int) -> void:
	difficulty = d
	_save()
	screens.show_story(times, difficulty)


## Some levels have a comic page before them, which opens by itself the first time.
func open_level(id: String) -> void:
	if Comics.before(id) >= 0 and not pages_read.has(id):
		open_comic(id)
	else:
		open_brief(id)


func open_comic(id: String) -> void:
	level_id = id
	_closing = false
	screens.fill_comic(Comics.PAGES[Comics.before(id)])
	_show(State.COMIC)


## The end of the story, after the last level is won
func open_closing() -> void:
	_closing = true
	screens.fill_comic(Comics.CLOSING, harder_label(), "See your result" if level and world.won else "Back")
	_show(State.COMIC)


## What the button on the closing page says, and what it does
func harder_label() -> String:
	return "Play again on a higher difficulty" if difficulty < Story.DIFFICULTIES.size() - 1 else "Play %s again" % Story.DIFFICULTIES[difficulty].name


func play_harder() -> void:
	set_difficulty(mini(difficulty + 1, Story.DIFFICULTIES.size() - 1))
	open_story()
	screens.story_top()


func open_brief(id: String) -> void:
	level_id = id
	screens.fill_brief(id, Story.load_level(id, difficulty), times.get(id, 0.0), difficulty)
	_show(State.BRIEF)


func start_level() -> void:
	duel = null
	level = Story.load_level(level_id, difficulty)
	view.setup(level)
	_enter(World.new(level))
	_revived = false
	_intro = COUNTDOWN
	_say = 0.0
	_show(State.PLAY)


## ", Difficult", or nothing on Normal
func _on_difficulty() -> String:
	return ", " + Story.DIFFICULTIES[difficulty].name if difficulty > 0 else ""


## The name of the level, before anything moves
func _introduce() -> bool:
	if _intro <= 0.0:
		return false
	_intro -= TICK
	if _revived:
		view.banner = "Get ready!" if _intro > 0.0 else ""
		view.banner_small = "Full health" if _intro > 0.0 else ""
		return _intro > 0.0
	view.banner = "%s  %s" % [Story.label(level_id), level.name] if _intro > 0.0 else ""
	view.banner_small = Story.area_of(level_id).name + _on_difficulty() if _intro > 0.0 else ""
	return _intro > 0.0


## Big words that go away after a moment
func _announce(big: String, small := "") -> void:
	view.banner = big
	view.banner_small = small
	_say = 1.8


func _step_level() -> void:
	if _say > 0.0:
		_say -= TICK
		if _say <= 0.0:
			view.banner = ""
	if not world.won and not world.lost:
		_level_hints()
		return
	if _ending == 0.0:
		_say = 0.0
		view.banner = "Drone down" if world.lost else Story.boss_names(level) + (" are down!" if level.has("boss2") else " is down!") if level.has("boss") else "Level clear!"
		view.banner_small = ""
	_ending += TICK
	if _ending < AFTER:
		return
	if world.won:
		if not times.has(level_id) or world.time < times[level_id]:
			times[level_id] = world.time
			_save()
		screens.fill_cleared(level_id, level, world.time, times[level_id], world.downed)
		if Story.after(level_id) == "":   # the story ends without an ad
			open_closing()
		elif Story.ends_area(level_id) and ads.ready_for(Ads.BREAK):
			_break_for_ad()
		else:
			_show(State.CLEARED)
	else:
		_fail()


# ---- Ads. The game never waits for one: without an ad, there is no break and no offer.

## An area is won. The ad comes before the page with the Next button, so that nobody taps it by accident.
func _break_for_ad() -> void:
	screens.fill_ad("%s is free" % Story.area_of(level_id).name, "A short ad, then on to the next area.")
	_show(State.AD)
	ads.play(Ads.BREAK, func(_watched: bool) -> void:
		if state == State.AD:
			_show(State.CLEARED))


func _fail(note := "") -> void:
	screens.fill_failed(level, world.wave, world.waves_in_all(), world.siege, not _revived and ads.ready_for(Ads.REVIVE), note)
	_show(State.FAILED)


func _watch_to_revive() -> void:
	if not ads.ready_for(Ads.REVIVE):   # it was too old by now
		_fail("There is no ad to watch right now.")
		return
	screens.fill_ad("Hold on", "Watch the ad to the end, and you're back in the fight.")
	_show(State.AD)
	ads.play(Ads.REVIVE, _after_revive_ad.bind(world))


func _after_revive_ad(watched: bool, fight: World) -> void:
	if fight != world or not world.lost or _revived or state not in [State.AD, State.FAILED]:
		return
	if not watched:
		if state == State.AD:
			_fail("The ad didn't play to the end, so there was no revive.")
		return
	_revived = true
	world.revive()
	_ending = 0.0
	_freeze = 0.0
	_intro = COUNTDOWN
	_show(State.PLAY)


func _level_hints() -> void:
	if world.siege and world.siege.stage == Siege.Stage.TURRETS and world.time > 0.4:
		_tell("siege", "Take out all %s turrets. Workers rebuild them one at a time, so be quick." % ["four", "five", "six"][difficulty])
	if world.time > 0.4:
		_tell("duel", "Arrow keys fly. Hold Space to aim at the nearest enemy." if not _touch() else "Left thumb flies. Right thumb aims.")
	if world.siege == null and world.foes_left() == 0 and world.hunters_left() == 0 and world.boss == null and world.robots_left() > 0 and world.wave == world.waves.size():
		_tell("find", "Now the robots. Follow a yellow arrow, and shoot the vents at the back.")
	if world.you.hp < 60 and not world.repairs.is_empty():
		_tell("repair", "Green arrows point to repairs.")
	if world.you.covered:
		_tell("cover", "You're hidden here until you fire. Your guns wait for your right thumb.")
	if not world.lobs.is_empty():
		_tell("lob", "A shot lands in the red circle. Get out of it.")
	if not world.mines.is_empty():
		_tell("mine", "A blinking red light is a mine. Shoot it, or fly around.")
	_robot_hints()


## What to know about each robot, the first time you meet it
func _robot_hints() -> void:
	if world.duel and not level and duel.foe is Walker:
		_tell("walker", "It only fires forward, and it turns slowly. Get behind it.")
	for r in world.robots:
		if r is Machine and r.hp > 0 and r.pos.distance_to(world.you.pos) < 330.0:
			if r.dazed > 0.0:
				_tell("dazed", "It ran into a wall and it's dazed. Shoot it now.")
			elif r.kind.has("plate"):
				_tell("plate", "Its armor stops bullets from the front. Step aside when it charges, then hit its back.")
			elif r.kind.has("arcs"):
				_tell("arcs", "It only fires from its sides, where the ground is red. Stay in front of it or behind it.")
			elif r.act == "build":
				_tell("build", "It builds a new Mite every few seconds. Go for the builder.")


# ---- Head-to-head

func start_duel() -> void:
	level = {}
	duel = Duel.new(rival, Duel.load_arena(arena))
	view.setup(duel.arena)
	_next_round()
	_show(State.PLAY)


func _next_round() -> void:
	_enter(duel.next_round())
	_intro = COUNTDOWN


## The rest of the round waits until the countdown ends.
func _count_down() -> bool:
	if _intro <= 0.0:
		return false
	_intro -= TICK
	view.banner = "Round %d" % duel.round_number
	view.banner_small = "Best of three" if duel.round_number == 1 else "%d – %d" % [duel.yours, duel.theirs]
	if _intro < 0.7:
		view.banner = "Fight!"
		view.banner_small = ""
	if _intro <= 0.0:
		view.banner = ""
	return _intro > 0.0


func _end_round() -> void:
	if _ending == 0.0:
		duel.score()
		view.banner = "You got it!" if world.won else "Drone down"
		view.banner_small = "%d – %d" % [duel.yours, duel.theirs]
	_ending += TICK
	if _ending < AFTER:
		return
	if not duel.over():
		_next_round()
		return
	var r: Array = records.get(rival, [0, 0])
	records[rival] = [r[0] + int(duel.yours > duel.theirs), r[1] + int(duel.yours < duel.theirs)]
	_save()
	screens.show_records(records)
	screens.fill_result(duel)
	_show(State.RESULT)


func _pick_rival() -> void:
	_show(State.RIVALS)


## Behind the title is always the story map.
func _go_home() -> void:
	if duel or level:
		_make_world([])
	_show(State.TITLE)


func _physics_process(_dt: float) -> void:
	if state != State.PLAY:
		return
	if duel and _count_down():
		view.step(TICK)
		return
	if level and _introduce():
		view.step(TICK)
		return
	if _freeze > 0.0:
		_freeze -= TICK
		return
	var keys := _keys()
	var you := world.you
	if keys != Vector2.ZERO:
		you.move = keys
	elif _fingers[0] == -1:
		you.move = Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_SPACE):
		you.turn = _toward_nearest()
	elif _fingers[1] == -1:
		you.turn = Vector2.ZERO
	world.step(TICK)
	view.step(TICK)
	sound.rotor(you.hp > 0, you.vel.length() / 215.0)
	if duel:
		_duel_hints()
		if world.won or world.lost:
			_end_round()
		return
	if level:
		_step_level()
		return
	if world.time > 0.4:
		_tell("fly", "Arrow keys fly. Hold Space to face the nearest enemy." if not _touch() else "Left thumb flies. Right thumb aims.")
	if world.time > 7.0 and not world.robots.any(func(r: Robot) -> bool: return r.awake):
		_tell("find", "Follow a yellow arrow to a war robot.")
	if world.won or world.lost:
		_ending += TICK
		if _ending > (2.2 if world.won else 1.3):
			_finish()


func _duel_hints() -> void:
	if world.won or world.lost:
		return
	if world.time > 0.4:
		_tell("duel", "Arrow keys fly. Hold Space to aim at your opponent." if not _touch() else "Left thumb flies. Right thumb aims.")
	if world.you.known_age > 1.0 and world.time > 5.5:
		_tell("radar", "The radar finds your opponent every few seconds. Follow the red arrow.")
	if world.you.covered:
		_tell("cover", "You're hidden here until you fire. Your guns wait for your right thumb.")
	if not world.lobs.is_empty():
		_tell("lob", "A shot lands in the red circle. Get out of it.")
	_robot_hints()


func _finish() -> void:
	var total := _time + world.time
	if world.won:
		var record := best == 0.0 or total < best
		if record:
			best = total
			_save()
		screens.fill_won(total, best, record, _downed + world.downed, _hits + world.hits)
		_show(State.WON)
	else:
		screens.fill_lost(world.robots_left(), world.robots.size())
		_show(State.LOST)


## Something happened on the map. Pass it on to the picture, the sound and the phone.
func _on_event(kind: String, at: Vector2, size: float) -> void:
	view.happened(kind, at, size)
	var far := clampf((at.distance_to(world.you.pos) - 200.0) / 500.0, 0.0, 1.0)
	match kind:
		"gun", "hit", "weak", "cannon", "step", "hurt": sound.play(kind, far)
		"boom": sound.play("bigboom" if size > 1.4 else "boom", far)
		"repair", "won": sound.play("good")
		"smash": sound.play("boom", far)
		"gate": sound.play("step", far)
		"wave":
			if world.wave > 1:
				_announce("Wave %d" % world.wave)
		"boss":
			sound.play("warn")
			var who := Troops.about(Story.bosses(level)[world.bosses.size() - 1])
			if world.siege or level.has("together"):
				_announce(Story.boss_names(level), "Both at once")
				_tell("both", "The first one you beat leaves a repair.")
				return
			_announce(who.name, who.title)
			if world.bosses[-1] is Walker:
				_tell("walker", "It only fires forward, and it turns slowly. Get behind it.")
			elif world.bosses.size() == 2:
				_tell("pair", "Now there are two. The first one you beat leaves a repair.")
		"stage":
			sound.play("warn")
			_announce(world.siege.title(), world.siege.how_to())
		"rebuild": _tell("rebuild", "A worker is rebuilding a turret. Shoot it to stop it.")
		"rebuilt":
			sound.play("warn", far)
			_announce("Turret rebuilt", "Take it out again")
		"calls": _tell("calls", "%s called for help!" % world.boss.kind.name)
		"aim": sound.play("warn", far)
		"rush": sound.play("warn", far)
	match kind:
		"hurt":
			sound.buzz(40)
			if not calm and not world.duel:
				_freeze = 0.06
		"aim": _tell("beam", "Red beams mean it's about to fire. Slide sideways, or get behind something.")
		"hug": _tell("hug", "A Boa is shielding its friend. Shoot the Boa, or wait until the shield fades.")
		"lock": _tell("lock", "The radar is locked on. Nobody can hide now.")
		"hit":
			if not level and world.robots.any(func(r: Robot) -> bool: return r.hp > 0 and r.hp < Robot.HP - 25):
				_tell("vents", "Get behind it. The glowing vents take double damage.")


## Each hint shows once per launch, and waits until the one before it has been read.
func _tell(key: String, text: String) -> void:
	if not _told.has(key) and view.tell(text):
		_told[key] = true


func _touch() -> bool:
	return OS.has_feature("mobile")


# ---- Thumbs and keys

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and state == State.PLAY:
			var side := 0 if event.position.x < view.size.x / 2.0 else 1
			if _fingers[side] == -1:
				_fingers[side] = event.index
				view.thumbs[side] = [event.position, event.position]
		elif not event.pressed:
			_lift(_fingers.find(event.index))
	elif event is InputEventScreenDrag and state == State.PLAY:
		_slide(_fingers.find(event.index), event.position)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_P, KEY_ESCAPE]:
		_toggle_pause()


## Each stick starts wherever the thumb comes down, and follows a thumb that slides too far, so that
## turning back is quick.
func _slide(side: int, at: Vector2) -> void:
	if side < 0:
		return
	var from: Vector2 = view.thumbs[side][0]
	var way := (at - from) / THUMB
	if way.length() > 1.0:
		from = at - way.normalized() * THUMB
		way = way.normalized()
	view.thumbs[side] = [from, at]
	if side == 0:
		world.you.move = way if way.length() > 0.15 else Vector2.ZERO
	elif way.length() > 0.25:
		world.you.turn = way


func _lift(side: int) -> void:
	if side < 0:
		return
	_fingers[side] = -1
	view.thumbs[side] = []
	if side == 0:
		world.you.move = Vector2.ZERO
	else:
		world.you.turn = Vector2.ZERO


func _keys() -> Vector2:
	var held := func(a: Key, b: Key) -> float:
		return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0
	return Vector2(held.call(KEY_RIGHT, KEY_D) - held.call(KEY_LEFT, KEY_A), held.call(KEY_DOWN, KEY_S) - held.call(KEY_UP, KEY_W))


func _toward_nearest() -> Vector2:
	if duel:   # the keys can't find a drone that you couldn't
		return (world.you.known - world.you.pos).normalized() if world.you.known_age < 1.5 else Vector2.ZERO
	var way := Vector2.ZERO
	var spots := world.robots.filter(func(r: Robot) -> bool: return r.hp > 0 and not world.robot_hidden(r)).map(func(r: Robot) -> Vector2: return r.pos)
	var foe := world.nearest_enemy(world.you.pos, world.you.team)
	if foe and not level:
		spots.append(foe.pos)
	for c in world.crafts:
		if level and c != world.you and world.spots(world.you, c):
			spots.append(c.pos)
	if world.siege and spots.is_empty() or world.siege and world.siege.stage == Siege.Stage.WALLS:
		spots.append(world.siege.wall_near(world, world.you.pos))
	for at: Vector2 in spots:
		var to := at - world.you.pos
		if way == Vector2.ZERO or to.length() < way.length():
			way = to
	return way.normalized()


# ---- Screens

func _show(s: State) -> void:
	state = s
	ads.idle = s not in [State.PLAY, State.AD, State.COMIC]
	_lift(0)
	_lift(1)
	view.title = s == State.TITLE
	view.playing = s == State.PLAY
	if s != State.PLAY:
		sound.rotor(false)
	screens.open(State.keys()[s].to_lower())


func _toggle_pause() -> void:
	if state == State.PLAY:
		_show(State.PAUSED)
	elif state == State.PAUSED:
		_show(State.PLAY)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if state == State.PLAY:
				_show(State.PAUSED)
		NOTIFICATION_WM_GO_BACK_REQUEST:   # Android's back button or swipe
			if state == State.TITLE:
				get_tree().quit()
			elif state in [State.BRIEF, State.COMIC, State.CLEARED, State.FAILED]:
				open_story()
			elif state in [State.LOST, State.WON, State.RIVALS, State.RESULT, State.STORY, State.SETTINGS]:
				_go_home()
			elif state == State.ARENAS:
				_show(State.RIVALS)
			elif state == State.LICENSES:
				_show(State.SETTINGS)
			else:
				_toggle_pause()


## Fit the view to the phone, and keep the score clear of the camera cutout.
func _fit() -> void:
	var size := get_viewport().get_visible_rect().size
	var top := test_cutout
	if OS.has_feature("mobile"):
		var window := DisplayServer.window_get_size()
		top = DisplayServer.get_display_safe_area().position.y * size.y / maxf(1.0, window.y)
	world.screen = size
	view.size = size
	view.top = top
	screens.fit(top)


## Where the best times of a difficulty are kept. Normal's place is older than the others.
func _story_key(d: int) -> String:
	return "story" if d == 0 else "story_" + String(Story.DIFFICULTIES[d].name).to_lower()


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("best", "proving_ground", best)
	cfg.set_value("settings", "sound", sound_on)
	cfg.set_value("settings", "vibration", buzz_on)
	for id: String in records:
		cfg.set_value("duels", id, records[id])
	cfg.set_value("settings", "difficulty", difficulty)
	for d in all_times.size():
		for id: String in all_times[d]:
			cfg.set_value(_story_key(d), id, all_times[d][id])
	cfg.set_value("comics", "read", pages_read.keys())
	cfg.save(SAVE)
