extends SceneTree
## Checks the 50 levels of the story without drawing anything: every layout is sound, the rules hold, and a
## stand-in player can win every level.
##   godot --headless --path . --script res://tests/check_story.gd
## Add  -- 2-3  to play only that level, or  -- rules  to skip the playing. Playing every level takes a few
## minutes, so to go faster, run one for each area at the same time:  -- 1  to  -- 5

const TICK := 1.0 / 60.0
const LONGEST := 420.0
var bad := 0
var runs := 10
var pace := 0.0               ## tries another pace than the one in the level
var how := LevelPilot.PLAYER


func _init() -> void:
	var only := Array(OS.get_cmdline_user_args())
	for arg: String in only.duplicate():
		if arg.begins_with("runs="):
			runs = int(arg.get_slice("=", 1))
			only.erase(arg)
		elif arg.begins_with("pace="):
			pace = float(arg.get_slice("=", 1))
			only.erase(arg)
	if "newcomer" in only:
		only.erase("newcomer")
		how = LevelPilot.NEWCOMER
	if only.is_empty() or only[0] == "rules":
		ok(Story.ids().size() == 50, "There are 50 levels")
		for id in Story.ids():
			_check_level(id)
		_check_rules()
		_check_fair()
		_check_turns()
		_check_pairs()
		_check_walker()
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
		var shut_at := Vector2.ZERO
		for x in range(1, nav.grid.region.size.x - 1):
			for y in range(1, nav.grid.region.size.y - 1):
				if not nav.grid.is_point_solid(Vector2i(x, y)) and not been.has(Vector2i(x, y)):
					shut_in += 1
					shut_at = nav.grid.get_point_position(Vector2i(x, y))
		need.call(shut_in == 0, "%d places are walled off, one at %s" % [shut_in, shut_at])
	need.call(w._ways_in().size() >= 2, "enemies have fewer than two ways in at the start")
	for e in Story.enemies(map):
		need.call(Troops.ROBOTS.has(e) or Drones.KINDS.has(e), "there is no enemy called " + e)
	need.call(map.has("boss") == id.ends_with("5"), "only the fifth level has a boss")
	need.call(not map.has("boss") or Story.bosses(map) == Story.bosses(Story.area_of(id)), "it has the wrong boss")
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
	var w := _field([{"midge": 2}, {"midge": 3}], {"boss": "gnat", "calls": {"midge": 2}})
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
	ok(w.boss != null and w.boss.hp == 110 and w.enemy_drones() == 1, "The boss comes last, with its own armor")
	w._hurt(w.boss, 60, w.boss.pos)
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
	ok(w.enemy_drones() == 3, "A Hive launches Midges, two at once at most (%d)" % w.enemy_drones())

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
	_run(w, 16.0)
	ok(w.you.hp == 84 and w.downed == 1, "A Hound flies into you (health %d)" % w.you.hp)

	w = _field([{"midge": 1}], {"robots": [{"kind": "stalker", "route": [[500, 500], [520, 500]]}], "covers": [{"at": [500, 500], "r": 90, "look": "tree"}]})
	w.you.pos = Vector2(500, 900)
	ok(w.robot_hidden(w.robots[0]) and not w.spots_robot(w.you, w.robots[0]), "A Stalker under a tree can't be seen")
	w.robots[0].loud = 1.0
	ok(w.spots_robot(w.you, w.robots[0]), "It can when it takes aim")


## What makes the fights fair: time to see a burst coming, a pause after it, and no enemy you can't outrun
func _check_fair() -> void:
	for type: String in Troops.DRONES.keys() + Troops.BOSSES.keys():
		var kind := Troops.kind(type)
		var style := Troops.style(type)
		var top := 206.0 if Troops.BOSSES.has(type) else 201.0
		ok(kind.ahead < top and kind.ahead < Drones.KINDS.kestrel.ahead, "%s is slower than you (%d)" % [type, kind.ahead])
		ok(style.rest >= 1.3, "%s pauses %.1f s after an attack" % [type, style.rest])
		if kind.has("ram"):
			continue
		var notice: float = kind.get("lob", kind.get("charge", 0.0) + style.range / kind.bullet)
		ok(notice >= 0.75, "%s gives you %.1f s before its first bullet arrives" % [type, notice])
		var burst: int = kind.get("burst", 1) * kind.power * kind.guns.size()
		ok(burst <= 34, "%s takes at most %d health with one burst" % [type, burst])


func _check_turns() -> void:
	var w := _field([{"midge": 6}])
	w.you.pos = Vector2(500, 700)
	var most := 0
	var near := 0.0
	var ticks := 0
	var fired := {}
	for i in 60 * 40:
		w.step(TICK)
		most = maxi(most, w.crafts.filter(func(c: World.Craft) -> bool: return c != w.you and c.burst > 0).size())
		for c in w.crafts:
			if c.burst > 0:
				fired[c] = true
		if w.time > 6.0:
			ticks += 1
			near += w.crafts.filter(func(c: World.Craft) -> bool: return c != w.you and c.pos.distance_to(w.you.pos) < 150.0).size()
	ok(most <= 2, "Out of six Midges, at most two attack at the same time (%d)" % most)
	ok(near / ticks < 0.6, "They don't crowd you (%.1f within 150)" % (near / ticks))
	ok(fired.size() >= 5, "They all get their turn (%d)" % fired.size())

	w = _field([{"nymph": 2, "mender": 1}])
	_run(w, 3.0)
	var hurt: World.Craft = w.crafts.filter(func(c: World.Craft) -> bool: return c.type == "nymph")[0]
	var medic: World.Craft = w.crafts.filter(func(c: World.Craft) -> bool: return c.type == "mender")[0]
	hurt.hp = 8
	w.step(TICK)
	ok(not hurt.attacking and hurt.brain._hiding > 0.0, "A badly hurt enemy breaks off")
	_run(w, 3.0)
	ok(hurt.pos.distance_to(medic.pos) < 200.0 and hurt.hp > 8, "It goes to a Mender for repairs (health %d)" % hurt.hp)

	w = _field([{"adder": 1, "boa": 1}])
	w.you.pos = Vector2(500, 700)
	for i in 60 * 12:
		w.step(TICK)
		if w.crafts.any(func(c: World.Craft) -> bool: return c.shield > 3.5):
			break
	var friend: World.Craft = w.crafts.filter(func(c: World.Craft) -> bool: return c.type == "adder")[0]
	ok(friend.shield > 0.0, "A Boa hugs its friend")
	w.shots.clear()
	w.shoot(friend.pos + Vector2(0, 40), 0.0, 520.0, 1, "kestrel")
	_run(w, 0.15)
	ok(friend.hp == friend.full, "Nothing hurts it while the shield lasts")
	_run(w, 4.0)
	ok(friend.shield == 0.0, "The shield ends")

	w = _field([{"cobra": 1}], {"blocks": [{"at": [200, 400, 600, 40], "look": "tower"}]})
	w.you.pos = Vector2(500, 560)
	w.you.safe = 0.0
	for i in 60 * 20:
		w.step(TICK)
		w.you.known_age = 0.0
		w.crafts[-1].known_age = 0.0
		if not w.lobs.is_empty():
			break
	ok(not w.lobs.is_empty(), "A Cobra lobs its shot")
	_run(w, 1.0)
	ok(w.you.hp == 100, "It takes a while to land")
	_run(w, 0.7)
	ok(w.you.hp == 82, "It hurts you if you stay in the circle (health %d)" % w.you.hp)

	w = _field([{"adder": 3}], {"roles": true})
	w.you.pos = Vector2(500, 700)
	var widest := 0.0
	for i in 60 * 25:
		w.step(TICK)
		var on := w.crafts.filter(func(c: World.Craft) -> bool: return c.attacking and c.pos.distance_to(w.you.pos) < 280.0)
		if on.size() == 2:
			widest = maxf(widest, absf(angle_difference((on[0].pos - w.you.pos).angle(), (on[1].pos - w.you.pos).angle())))
	ok(widest > 1.2, "With roles, two attackers come from different sides (%d degrees)" % rad_to_deg(widest))


func _check_pairs() -> void:
	for first in 2:   # whichever of the two falls first
		var w := _field([{"midge": 1}], {"boss": "gnat", "boss2": "bulwark"})
		_run(w, 1.0)
		_beat(w)
		_run(w, 4.0)
		ok(w.bosses.size() == 1 and w.boss.type == "gnat", "The first boss comes alone")
		w._hurt(w.boss, 56, w.boss.pos)
		_run(w, 1.0)
		ok(w.bosses.size() == 2 and w.bosses[1].type == "bulwark", "At half its health the second one joins")
		var before := w.repairs.size()
		w._hurt(w.bosses[first], 999, w.bosses[first].pos)
		_run(w, 0.1)
		ok(w.repairs.size() == before + 1 and not w.won, "The first to fall leaves a repair, and the other fights on")
		w._hurt(w.bosses[1 - first], 999, w.boss.pos)
		_run(w, 0.2)
		ok(w.won and w.repairs.size() == before + 1, "The level is won when both are down")


func _walker(at: Vector2, more := {}) -> World:
	var w := _field([{"midge": 1}], more)
	_run(w, 0.2)
	_beat(w)
	w.waves.append({"midge": 1})
	w._lull = 999.0
	w._arrive("overseer", at)
	return w


func _check_walker() -> void:
	var what: Dictionary = Troops.ROBOTS.overseer
	ok(what.pace > 1.9 * Troops.ROBOTS.runner.pace and what.pace < Drones.KINDS.kestrel.sideways, "The Overseer is much quicker than other robots, but slower than you")
	ok(what.volleys * what.power * 2 <= 34, "Its burst takes at most %d health" % (what.volleys * what.power * 2))
	ok(what.wits + what.near / what.bullet >= 0.75, "You have %.1f s before its first bullet arrives" % (what.wits + what.near / what.bullet))
	var w := _walker(Vector2(500, 200))
	w.you.pos = Vector2(500, 1200)
	var r: Walker = w.robots[0]
	_run(w, 9.0)
	ok(r.pos.distance_to(w.you.pos) < 280.0, "It walks up to you (%d away)" % r.pos.distance_to(w.you.pos))
	# Fly around it for a while. It must never fire outside the quarter circle in front of its face.
	var fired := 0
	var worst := 0.0
	var behind := 0.0
	for i in 60 * 40:
		var turn := i * TICK * (1.05 if i < 60 * 20 else 0.1)
		w.you.pos = (r.pos + Vector2.from_angle(turn) * 140.0).clamp(Vector2(60, 60), Vector2(940, 1340))
		w.shots.clear()
		w.step(TICK)
		for s in w.shots:
			fired += 1
			worst = maxf(worst, absf(angle_difference(r.heading, s.vel.angle() + PI / 2.0)))
		behind += int(absf(angle_difference(r.heading, (w.you.pos - r.pos).angle() + PI / 2.0)) > PI / 2.0) * TICK
	ok(fired > 20, "It fires when you are in front of it (%d bullets)" % fired)
	ok(worst <= PI / 4.0 + 0.01, "It only fires within 45 degrees of its face (%d)" % rad_to_deg(worst))
	ok(behind > 5.0, "You can stay behind it for a while (%.1f s)" % behind)
	w = _walker(Vector2(500, 200), {"blocks": [{"at": [100, 600, 800, 12], "look": "fence", "hp": 20}, {"at": [300, 800, 400, 60], "look": "tower"}]})
	w.you.pos = Vector2(500, 1200)
	_run(w, 14.0)
	ok(w.walls.size() == 1 and w.robots[0].pos.y > 860.0, "It tramples a fence and walks around a building %s" % w.robots[0].pos.round())
	w.you.team = 1
	w._hurt_robot(w.robots[0], 9999)
	ok(w.robots_left() == 0, "It can be beaten")


## Returns how many of the runs the stand-in player won.
func _play(id: String) -> float:
	var map := Story.load_level(id)
	var wins := 0
	var total := 0.0
	var health := 0
	var stuck := false
	var inside := false
	var reached := {}
	for n in runs:
		var w := World.new(map, [], n * 31 + 7)
		w.you.brain = LevelPilot.new(w.rng, how)
		if pace > 0.0:
			w.pace = pace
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
	print("      %s %-18s won %d of %d, %3d s, health left %d, lost in wave %s" % [Story.label(id), map.name, wins, runs, total / runs, health / maxi(1, wins), reached])
	if stuck:
		ok(false, "%s: a run never ended" % id)
	if inside:
		ok(false, "%s: a drone got inside a wall" % id)
	ok(wins >= 2, "%s: can be won" % id)
	return float(wins) / runs


func _check_climb(rates: Dictionary) -> void:
	var by_area: Array[float] = []
	for a in Story.AREAS.size():
		var sum := 0.0
		for n in Story.LEVELS:
			sum += rates["%d-%d" % [a + 1, n + 1]]
		by_area.append(sum / Story.LEVELS)
	print("      won by area: ", by_area)
	ok(by_area[0] > by_area[4] and by_area[5] > by_area[9], "The last area of each half is harder than its first")
