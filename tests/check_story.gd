extends SceneTree
## Checks the 25 levels of the story without drawing anything: every layout is sound, the rules hold, and a
## stand-in player can win every level.
##   godot --headless --path . --script res://tests/check_story.gd
## Add  -- 2-3  to play only that level, or  -- rules  to skip the playing. Playing every level takes a few
## minutes, so to go faster, run one for each area at the same time:  -- 1  to  -- 5

const TICK := 1.0 / 60.0
const RUNS := 10
const LONGEST := 420.0
var bad := 0


func _init() -> void:
	var only := OS.get_cmdline_user_args()
	if only.is_empty() or only[0] == "rules":
		ok(Story.ids().size() == 25, "There are 25 levels")
		for id in Story.ids():
			_check_level(id)
		_check_rules()
	if only.is_empty() or only[0] != "rules":
		var rates := {}
		for id in Story.ids():
			if only.is_empty() or id in only or id.get_slice("-", 0) in only:
				rates[id] = _play(id)
		if only.is_empty():
			_check_climb(rates)
	print("ALL GOOD" if bad == 0 else "%d PROBLEMS" % bad)
	quit(bad)


func ok(good: bool, what: String) -> void:
	print("ok    " if good else "WRONG ", what)
	bad += int(not good)


func _check_level(id: String) -> void:
	var map := Story.load_level(id)
	var wrong: Array[String] = []
	var need := func(good: bool, what: String) -> void:
		if not good:
			wrong.append(what)
	var w := World.new(map, [], 1)
	need.call(w.clear_of(w.start, 36.0) == w.start, "the start is blocked")
	need.call(ResourceLoader.exists("res://art/levels/%s.webp" % id), "it has no ground picture")
	for r in w.robots:
		for i in r.route.size():
			var a := r.route[i]
			var b := r.route[(i + 1) % r.route.size()]
			for k in 21:
				var at := a.lerp(b, k / 20.0)
				if w.clear_of(at, r.radius + 6.0) != at:
					need.call(false, "a robot walks into a wall at %s" % at)
					break
	for t in (18 if w.gates.size() else 1):
		w.time = t * 0.5 + 0.25
		w._step_gates(0.0)
		var nav := Nav.new()
		nav.update(w)
		var been := _flood(nav, w.start)
		for d in w.doors:
			need.call(w.clear_of(d, 26.0) == d, "the door at %s is blocked" % d)
			need.call(been.has(nav.cell(d)), "the door at %s can't be reached" % d)
		var shut_in := 0
		for x in range(1, nav.grid.region.size.x - 1):
			for y in range(1, nav.grid.region.size.y - 1):
				shut_in += int(not nav.grid.is_point_solid(Vector2i(x, y)) and not been.has(Vector2i(x, y)))
		need.call(shut_in == 0, "%d places are walled off" % shut_in)
	need.call(w._ways_in().size() >= 2, "enemies have fewer than two ways in at the start")
	for e in Story.enemies(map):
		need.call(Troops.ROBOTS.has(e) or Drones.KINDS.has(e), "there is no enemy called " + e)
	need.call(map.has("boss") == id.ends_with("5"), "only the fifth level has a boss")
	need.call(not map.has("boss") or map.boss == Story.area_of(id).boss, "it has the wrong boss")
	ok(wrong.is_empty(), "%s %s: the layout is sound %s" % [Story.label(id), map.name, ", ".join(wrong)])


func _flood(nav: Nav, from: Vector2) -> Dictionary:
	var todo: Array[Vector2i] = [nav.cell(from)]
	var been := {todo[0]: true}
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n := c + d
			if nav.grid.region.has_point(n) and not been.has(n) and not nav.grid.is_point_solid(n):
				been[n] = true
				todo.append(n)
	return been


## An empty field with these waves
func _field(waves: Array, more := {}) -> World:
	var map := {"duel": true, "size": [1000, 1400], "start": [500, 1200], "doors": [[500, 100], [100, 100]], "robots": [], "waves": waves}
	map.merge(more, true)
	var w := World.new(map, [], 1)
	w.you.safe = 9999.0
	w.you.trigger = false
	return w


func _run(w: World, seconds: float) -> void:
	for i in roundi(seconds / TICK):
		w.step(TICK)


func _beat(w: World) -> void:
	for c in w.crafts:
		if c != w.you:
			w._hurt(c, 9999, c.pos)


func _check_rules() -> void:
	var w := _field([{"midge": 2}, {"midge": 3}], {"boss": "gnat", "boss_armor": 90, "calls": {"midge": 2}})
	_run(w, 1.0)
	ok(w.wave == 1 and w.enemy_drones() == 2, "The first wave comes at once")
	_run(w, 5.0)
	ok(w.wave == 1, "The next wave waits until this one is beaten")
	_beat(w)
	_run(w, 0.2)
	ok(w.repairs.size() == 1 and not w.won, "A beaten wave leaves a repair")
	_run(w, 3.5)
	ok(w.wave == 2 and w.enemy_drones() == 3, "Then the second wave comes")
	_beat(w)
	_run(w, 2.0)
	ok(w.boss != null and w.boss.hp == 90 and w.enemy_drones() == 1, "The boss comes last, with its own armor")
	w._hurt(w.boss, 50, w.boss.pos)
	_run(w, 1.0)
	ok(w.enemy_drones() == 3, "At half its health, the boss calls for help")
	w._hurt(w.boss, 999, w.boss.pos)
	_run(w, 0.2)
	ok(not w.won, "Its helpers still have to be beaten")
	_beat(w)
	_run(w, 0.2)
	ok(w.won, "Then the level is won")

	w = _field([{"midge": 1}], {"boss": "gnat", "robots": [{"kind": "runner", "route": [[200, 200], [800, 200]]}]})
	_run(w, 1.0)
	_beat(w)
	_run(w, 4.0)
	ok(w.boss == null and not w.won, "The boss waits until the robots are beaten")
	ok(w.robots[0].hp == 55 and w.robots[0].radius < 22.0, "A Runner is a small robot")
	w.you.hp = 50
	w._hurt_robot(w.robots[0], 999)
	w.you.pos = w.repairs[-1]
	w._step_repairs()
	ok(w.you.hp == 50 + World.REPAIR, "A repair gives back some health")
	w.you.hp = 100
	w.repairs.append(w.you.pos)
	w._step_repairs()
	ok(w.repairs.has(w.you.pos), "A repair stays where it is while you don't need it")
	_run(w, 3.0)
	ok(w.boss != null, "Then the boss comes")

	w = _field([{"hive": 1}])
	_run(w, 24.0)
	ok(w.enemy_drones() == 4, "A Hive launches Midges, three at once at most (%d)" % w.enemy_drones())

	w = _field([{"buckler": 1, "mender": 1}])
	_run(w, 2.0)
	var buckler: World.Craft = w.crafts[1]
	var shot := World.Shot.new()
	shot.vel = Vector2.DOWN * 500.0
	buckler.aim = 0.0
	ok(w._plated(buckler, shot) and not w._plated(buckler, shot), "A Buckler's front stops every other bullet")
	shot.vel = Vector2.UP * 500.0
	ok(not w._plated(buckler, shot) and not w._plated(buckler, shot), "Its back stops none")
	buckler.hp = 10
	_run(w, 6.0)
	ok(buckler.hp > 15, "A Mender repairs its friends")

	w = _field([{"midge": 1}])
	w.lay_mine(w.you.pos + Vector2(30, 0), 20)
	w.you.safe = 0.0
	_run(w, 0.5)
	ok(w.you.hp == 100, "A new mine takes a moment to arm")
	_run(w, 0.6)
	ok(w.you.hp == 80 and w.mines.is_empty(), "Then it goes off when you are near")
	w.lay_mine(w.you.pos + Vector2(0, -150), 20)
	for i in 3:
		w.shoot(w.you.pos + Vector2(0, -60), 0.0, 520.0, 1, "kestrel")
	_run(w, 0.4)
	ok(w.mines.is_empty(), "Three bullets clear a mine")
	_beat(w)
	w.waves.append({"midge": 1})
	w.lay_mine(w.you.pos + Vector2(0, -150), 20)
	w.you.trigger = true
	w.you.turn = Vector2.UP
	_run(w, 0.8)
	ok(w.mines.is_empty(), "Your guns fire at a mine when you point at it")

	w = _field([{"hound": 1}])
	w.you.safe = 0.0
	w.you.pos = Vector2(500, 700)
	_run(w, 9.0)
	ok(w.you.hp == 80 and w.downed == 1, "A Hound flies into you (health %d)" % w.you.hp)

	w = _field([{"midge": 1}], {"robots": [{"kind": "stalker", "route": [[500, 500], [520, 500]]}], "covers": [{"at": [500, 500], "r": 90, "look": "tree"}]})
	w.you.pos = Vector2(500, 900)
	ok(w.robot_hidden(w.robots[0]) and not w.spots_robot(w.you, w.robots[0]), "A Stalker under a tree can't be seen")
	w.robots[0].loud = 1.0
	ok(w.spots_robot(w.you, w.robots[0]), "It can when it takes aim")


## Returns how many of the runs the stand-in player won.
func _play(id: String) -> float:
	var map := Story.load_level(id)
	var wins := 0
	var total := 0.0
	var health := 0
	var stuck := false
	var inside := false
	var reached := {}
	for n in RUNS:
		var w := World.new(map, [], n * 31 + 7)
		w.you.brain = LevelPilot.new(w.rng)
		while not w.won and not w.lost and w.time < LONGEST:
			w.step(TICK)
			if roundi(w.time * 60.0) % 15 == 0:
				for c in w.crafts:
					inside = inside or w.clear_of(c.pos, 15.0).distance_to(c.pos) > 0.5
		wins += int(w.won)
		total += w.time
		health += w.you.hp if w.won else 0
		if not w.won and not w.lost:
			stuck = true
			print("      never ended, in wave %d, robots left %d, you at %s: " % [w.wave, w.robots_left(), w.you.pos],
				w.crafts.map(func(c: World.Craft) -> String: return "%s %d %s" % [c.type, c.hp, c.pos.round()]))
		if w.lost:
			reached[w.wave] = reached.get(w.wave, 0) + 1
	print("      %s %-18s won %d of %d, %3d s, health left %d, lost in wave %s" % [Story.label(id), map.name, wins, RUNS, total / RUNS, health / maxi(1, wins), reached])
	if stuck:
		ok(false, "%s: a run never ended" % id)
	if inside:
		ok(false, "%s: a drone got inside a wall" % id)
	ok(wins >= 2, "%s: can be won" % id)
	return float(wins) / RUNS


func _check_climb(rates: Dictionary) -> void:
	var by_area: Array[float] = []
	for a in Story.AREAS.size():
		var sum := 0.0
		for n in Story.LEVELS:
			sum += rates["%d-%d" % [a + 1, n + 1]]
		by_area.append(sum / Story.LEVELS)
	print("      won by area: ", by_area)
	ok(by_area[0] > by_area[4], "The last area is harder than the first")
