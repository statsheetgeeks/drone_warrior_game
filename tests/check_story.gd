extends SceneTree
## Checks the 106 levels of the story without drawing anything: every layout is sound, the rules hold, and a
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
var difficulty := 0
var expert := false


func _init() -> void:
	var only := Array(OS.get_cmdline_user_args())
	for arg: String in only.duplicate():
		if arg.begins_with("runs="):
			runs = int(arg.get_slice("=", 1))
			only.erase(arg)
		elif arg.begins_with("pace="):
			pace = float(arg.get_slice("=", 1))
			only.erase(arg)
		elif arg.begins_with("difficulty="):
			difficulty = int(arg.get_slice("=", 1))
			only.erase(arg)
	if "newcomer" in only:
		only.erase("newcomer")
		how = LevelPilot.NEWCOMER
	if "expert" in only:          # the best stand-in there is, to see whether a level can be won at all
		only.erase("expert")
		expert = true
	if only.is_empty() or only[0] == "rules":
		ok(Story.ids().size() == 106, "There are 106 levels")
		for id in Story.ids():
			_check_level(id)
		_check_rules()
		_check_fair()
		_check_turns()
		_check_pairs()
		_check_walker()
		_check_machines()
		_check_together()
		_check_siege()
		_check_harder()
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
		if w.siege:                # the base is shut until a wall falls
			need.call(not been.has(nav.cell(w.siege.workers[0].pos)), "the base is open")
			_open_base(w)
			nav.update(w)
			been = _flood(nav, w.start)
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
	var widest := 0.0          # room for the biggest robot that comes in a wave, or for the boss
	for e in Story.enemies(map):
		if Troops.ROBOTS.has(e) and Troops.ROBOTS[e].has("attacks"):
			widest = maxf(widest, Troops.ROBOTS[e].body + 6.0)
		elif e == "overseer":
			widest = maxf(widest, Robot.RADIUS * Troops.ROBOTS[e].size + 6.0)
	if widest > 0.0:
		var nav := w.nav_for(widest, false)
		var been := _flood(nav, w.start)
		need.call(not nav.grid.is_point_solid(nav.cell(w.start)), "a big robot can't stand at the start")
		for d in w.doors:
			need.call(not nav.grid.is_point_solid(nav.cell(d)), "the door at %s is too tight for a big robot" % d)
			need.call(been.has(nav.cell(d)), "a big robot can't walk from the door at %s to the start" % d)
	need.call(w._ways_in().size() >= 2, "enemies have fewer than two ways in at the start")
	for e in Story.enemies(map):
		need.call(Troops.ROBOTS.has(e) or Drones.KINDS.has(e), "there is no enemy called " + e)
	need.call(map.has("boss") == (id.ends_with("5") or id.begins_with("21")), "only the fifth level has a boss")
	need.call(not map.has("boss") or (id.begins_with("21") and id != "21-6") or Story.bosses(map) == Story.bosses(Story.area_of(id)), "it has the wrong boss")
	ok(wrong.is_empty(), "%s %s: the layout is sound %s" % [Story.label(id), map.name, ", ".join(wrong)])


## Breaks the first wall of the base
func _open_base(w: World) -> void:
	for i in w.blocks.size():
		if w.blocks[i].strong:
			w.blocks[i].locked = false
			w._hurt_block(i, 9999)
			return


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


## A field with one of the new robots, and no more waves until it is beaten
func _machine(type: String, at: Vector2, you: Vector2, more := {}) -> World:
	var w := _field([{type: 1}, {"midge": 1}], more)
	w.doors = [at, at] as Array[Vector2]
	w.you.pos = you
	_run(w, 0.1)
	w.robots[0].pos = at
	return w


## The most health one attack takes from someone who doesn't move at all, and the seconds until it first hurts
func _worst(type: String) -> Vector2:
	var most := 0
	var soonest := 99.0
	for n in 3:
		var w := _machine(type, Vector2(500, 420 + n * 60), Vector2(500, 700), {"roles": true})
		w.you.safe = 0.0
		w.you.full = 100000
		w.you.hp = 100000
		var m: Machine = w.robots[0]
		var before := w.you.hp
		var began := 0.0
		var act := ""
		for i in 60 * 40:
			w.you.vel = Vector2.ZERO
			w.you.pos = Vector2(500, 700)
			w.robots = [m] as Array[Robot]     # only its own shots, not those of what it builds
			w.step(TICK)
			if m.act != "" and act == "":
				if began > 0.0:            # nothing from the attack before was still on its way
					most = maxi(most, before - w.you.hp)
				before = w.you.hp
				began = w.time if w.shots.is_empty() and w.lobs.is_empty() else 0.0
			elif w.you.hp < before and began > 0.0:
				soonest = minf(soonest, w.time - began + m.kind.wits)
			act = m.act
	return Vector2(most, soonest)


func _check_machines() -> void:
	for type: String in Troops.ROBOTS:
		var kind: Dictionary = Troops.ROBOTS[type]
		if kind.get("attacks", []).is_empty():
			continue
		ok(kind.pace < 130.0 and kind.get("run", 0.0) <= 212.0, "%s is slower than you" % type)
		ok(kind.rest >= 1.0, "%s pauses %.1f s after an attack" % [type, kind.rest])
		var worst := _worst(type)
		ok(worst.x > 0 and worst.x <= 40, "%s takes %d health with one attack if you don't move at all" % [type, worst.x])
		ok(worst.y >= 0.75, "%s gives you %.1f s before it hurts" % [type, worst.y])

	var w := _field([{"mite": 2}, {"midge": 1}])
	_run(w, 9.0)
	ok(w.wave == 1 and w.hunters_left() == 2 and w.foes_left() == 0, "The next wave waits until the robots of this one are beaten")
	var hunting := true
	for r in w.robots:
		hunting = hunting and r.pos.distance_to(w.you.pos) < 500.0
	ok(hunting, "They come looking for you")
	for r in w.robots:
		w._hurt_robot(r, 999)
	_run(w, 0.2)
	ok(w.repairs.size() == 1, "A beaten wave of robots leaves one repair")
	_run(w, 4.0)
	ok(w.wave == 2, "Then the next wave comes")

	w = _field([{"mite": 6}])
	var most := 0
	for i in 60 * 30:
		w.step(TICK)
		most = maxi(most, w.robots.filter(func(r: Robot) -> bool: return r.busy).size())
	ok(most == 2, "Out of six Mites, at most two attack at the same time (%d)" % most)

	w = _machine("dozer", Vector2(500, 300), Vector2(500, 1200))
	var m: Machine = w.robots[0]
	m.heading = PI
	ok(m.stops(Vector2.UP) and m.stops(Vector2.UP), "A Dozer's blade stops every bullet from the front")
	ok(not m.stops(Vector2.DOWN) and not m.stops(Vector2.RIGHT), "But none from the back or the side")
	m.dazed = 1.0
	ok(not m.stops(Vector2.UP), "It stops none while the Dozer is dazed")
	w = _machine("dozer", Vector2(500, 300), Vector2(500, 540), {"blocks": [{"at": [350, 640, 300, 80], "look": "scrap"}]})
	m = w.robots[0]
	for i in 60 * 14:
		w.you.pos = Vector2(500, 580) if m.act != "ram" or m.time < Machine.CHARGE else Vector2(250, 500)
		w.step(TICK)
		if m.dazed > 0.0:
			break
	ok(m.dazed > 2.0, "It's dazed when it runs into a wall")

	# Legs, walls and turns, in real levels: nobody may freeze, scrape along a wall or stretch a leg
	for id: String in ["12-2", "14-1", "15-4"]:
		var map := Story.load_level(id)
		map.robots = []
		map.waves = [{"scuttler": 2, "mite": 3, "lancer": 1}, {"midge": 1}]
		var world := World.new(map, [], 5)
		world.you.safe = 9999.0
		world.you.trigger = false
		var leg := 0.0
		var seconds := 0.0
		var stuck := 0.0
		var shots := {}
		var was := {}
		for i in 60 * 60:
			world.you.pos = world.clear_of(world.start + Vector2(sin(i * TICK * 0.4) * 250.0, -260.0 + cos(i * TICK * 0.23) * 200.0), 30.0)
			world.step(TICK)
			for r in world.robots:
				for l in r.legs:
					leg = maxf(leg, l.foot.distance_to(r.pos) / r.radius)
				if r.kind.has("strafe") and i > 60 * 5:
					seconds += TICK
					stuck += TICK * float((r.pos - was.get(r, r.pos)).length() < r._drift.length() * TICK * 0.4)
					if r.act == "guns":
						shots[r] = shots.get(r, 0) + 1
				was[r] = r.pos
		ok(world.robots.size() == 6 and leg < 3.3, "%s: no leg ever stretches (%.1f times the body's radius)" % [id, leg])
		ok(stuck / seconds < 0.08, "%s: they hardly ever push against a wall or each other (%d%% of the time)" % [id, 100.0 * stuck / seconds])
		ok(shots.size() == 5, "%s: every Mite and Scuttler gets to attack (%d of 5)" % [id, shots.size()])

	w = _machine("mite", Vector2(500, 450), Vector2(500, 700))
	m = w.robots[0]
	var askew := 0.0
	var many := 0
	for i in 60 * 30:
		w.you.pos = Vector2(500, 700) + Vector2.from_angle(i * TICK * 0.8) * 120.0
		w.shots.clear()
		w.step(TICK)
		for s in w.shots:
			many += 1
			askew = maxf(askew, absf(angle_difference(m.heading, s.vel.angle() + PI / 2.0)))
	ok(many > 10 and askew < 0.1, "A Mite only fires straight ahead, from its face (%d bullets, %d degrees off at most)" % [many, rad_to_deg(askew)])

	w = _machine("broadside", Vector2(500, 500), Vector2(500, 900))
	m = w.robots[0]
	var fired := 0
	var worst_off := 0.0
	for i in 60 * 40:
		w.you.pos = (m.pos + Vector2.from_angle(i * TICK * 0.5) * 190.0).clamp(Vector2(60, 60), Vector2(940, 1340))
		w.shots.clear()
		w.step(TICK)
		for s in w.shots:
			fired += 1
			var off := absf(angle_difference(m.heading, s.vel.angle() + PI / 2.0))
			worst_off = maxf(worst_off, absf(off - PI / 2.0))
	ok(fired > 20 and worst_off <= m.kind.wide + 0.06, "Broadside only fires from its sides (%d bullets, %d degrees off at most)" % [fired, rad_to_deg(worst_off)])

	w = _machine("thumper", Vector2(500, 300), Vector2(500, 620), {"blocks": [{"at": [200, 420, 600, 40], "look": "ice"}]})
	w.you.safe = 0.0
	for i in 60 * 14:
		w.you.pos = Vector2(500, 620)
		w.you.known_age = 0.0
		w.step(TICK)
		if w.you.hp < 100:
			break
	ok(w.you.hp < 100, "A Thumper's shell flies over a wall")

	for wall in 2:
		w = _machine("lancer", Vector2(500, 450), Vector2(500, 700))
		m = w.robots[0]
		w.you.safe = 0.0
		var line := 0.0
		for i in 60 * 14:
			w.you.pos = Vector2(500, 700)
			w.step(TICK)
			if m.act == "beam" and m.beam == 0.0:
				line = m.time
				if wall == 1 and w.walls.is_empty():
					w.walls.append(Rect2(300, 560, 400, 40))
					w.blocks.append(World.Block.new())
					w.blocks[-1].hp = 9999
			if line > 0.0 and m.act == "":
				break
		if wall == 0:
			ok(line > 1.0 and w.you.hp < 100, "A Lancer's thin line shows for %.1f s before its beam burns" % line)
		else:
			ok(w.you.hp == 100, "A wall stops the beam")

	w = _machine("assembler", Vector2(500, 300), Vector2(500, 1200))
	most = 0
	for i in 60 * 40:
		w.step(TICK)
		most = maxi(most, w.robots.size() - 1)
	ok(most == Troops.ROBOTS.assembler.most, "An Assembler builds Mites, but no more than %d at once" % most)

	w = _field([{"midge": 1}], {"boss": "hailstorm", "boss2": "dozer", "boss_hp": 0.5})
	_run(w, 1.0)
	_beat(w)
	_run(w, 4.0)
	ok(w.bosses.size() == 1 and w.boss.hp == Troops.ROBOTS.hailstorm.hp / 2, "Two robot bosses have less health each")
	w._hurt_robot(w.boss, w.boss.full / 2 + 2)
	_run(w, 0.5)
	ok(w.bosses.size() == 2 and w.bosses[1].kind.art == "dozer" and w.hunters_left() == 0, "The second robot joins at half its health")
	var both := 0
	var each := [0, 0]
	for i in 60 * 50:
		w.you.pos = Vector2(500 + 300 * sin(i * TICK * 0.5), 800)
		w.step(TICK)
		both += int(w.bosses[0].act != "" and w.bosses[1].act != "")
		for k in 2:
			each[k] += int(w.bosses[k].act != "")
	ok(both == 0 and each.min() > 60, "They never attack at the same moment, and both get their turn %s" % [each])
	var gifts := w.repairs.size()
	w._hurt_robot(w.bosses[1], 9999)
	_run(w, 0.2)
	ok(w.repairs.size() == gifts + 1 and not w.won, "The first robot to fall leaves a repair")
	w._hurt_robot(w.bosses[0], 9999)
	_run(w, 0.2)
	ok(w.won, "The level is won when both robots are down")

	w = _field([{"midge": 1}], {"boss": "warlord", "calls": {"mite": 2}})
	_run(w, 1.0)
	_beat(w)
	_run(w, 4.0)
	ok(w.boss is Machine and w.robots_left() == 1, "A robot can be the boss")
	w._hurt_robot(w.boss, w.boss.full / 2 + 10)
	_run(w, 1.0)
	ok(w.hunters_left() == 2, "It calls other robots at half its health")
	w._hurt_robot(w.boss, 9999)
	_run(w, 0.2)
	ok(not w.won, "They still have to be beaten")
	for r in w.robots:
		w._hurt_robot(r, 9999)
	_run(w, 0.2)
	ok(w.won, "Then the level is won")


## Both bosses at the same time, from opposite sides
func _check_together() -> void:
	for id in ["21-1", "21-2", "21-3", "21-4", "21-5"]:
		var w := World.new(Story.load_level(id), [], 3)
		w.you.safe = 9999.0
		w.you.trigger = false
		ok(w.waves.size() == 1 and w.waves[0].overseer == 2, "%s has one wave with two Overseers" % id)
		_run(w, 40.0)
		_beat(w)
		for r in w.robots:
			w._hurt_robot(r, 9999)
		for i in 60 * 8:
			if w.bosses.is_empty():
				w.step(TICK)
		var far: float = w.bosses[0].pos.distance_to(w.bosses[-1].pos)
		ok(w.bosses.size() == 2 and w.bosses[0] is World.Craft and w.bosses[1] is Machine and far > w.size.x * 0.8, "%s: then a drone and a robot come at once, %d apart" % [id, far])
		var gifts := w.repairs.size()
		w._hurt(w.bosses[0], 9999, w.bosses[0].pos)
		_run(w, 0.3)
		ok(w.repairs.size() == gifts + 1 and not w.won and w.bosses.size() == 2, "%s: the first to fall leaves a repair" % id)
		w._hurt_robot(w.bosses[1], 9999)
		for r in w.robots:
			w._hurt_robot(r, 9999)
		_run(w, 0.3)
		ok(w.won, "%s: it is won when both are down" % id)


func _check_siege() -> void:
	var w := World.new(Story.load_level("21-6"), [], 3)
	w.you.safe = 9999.0
	w.you.trigger = false
	var s := w.siege
	var most_gap := 0
	var many := 0
	var walls := s._sections(w)
	var count := walls.size()
	w._hurt_block(w.blocks.find(walls[0]), 9999)
	ok(s._sections(w).size() == count, "The turrets protect the walls")
	w._hurt_robot(s.turrets[0], 9999)
	_run(w, 4.0)
	ok(s.guards.size() == 1 and s.guards[0].pos.distance_to(s.turrets[0].post) < 70.0, "A robot from inside defends the place of a turret")
	_run(w, s._base.rest + 3.0)
	ok(s.builder != null and s.workers.size() == 4 and s.turrets[0].hp <= 0, "Then a worker comes out")
	w._hurt_robot(s.builder, 9999)
	_run(w, 1.0)
	ok(s.builder == null and s.workers.size() == 5 and s.turrets[0].hp <= 0, "Beating it stops the work")
	var took := 0.0
	while s.turrets[0].hp <= 0 and took < 90.0:
		_run(w, 0.5)
		took += 0.5
	ok(s.turrets[0].hp > 0 and took >= 15.0 and took < 60.0, "If you let one work, the turret is back after %d s" % took)
	w._hurt_robot(s.turrets[0], 9999)
	ok(s.stage == Siege.Stage.TURRETS, "Every turret has to fall")
	for t in s.turrets:
		if t.hp > 0:
			w._hurt_robot(t, 9999)
	_run(w, 3.0)
	ok(s.stage == Siege.Stage.WALLS and s.guards.size() >= 4 and w.repairs.size() == 1, "Then the walls can be hurt, and you get the first repair")
	var none := 0
	for i in 60 * 40:
		w.step(TICK)
		none = none + 1 if s.helpers(w) == 0 else 0
		many = maxi(many, s.helpers(w))
		if i % 1200 == 0:          # you beat all of them now and then
			_beat(w)
			for r in w.robots:
				if not r is Guard and not r is Worker:
					w._hurt_robot(r, 9999)
		most_gap = maxi(most_gap, none)
	ok(most_gap < 60 * 2, "Help is never gone for longer than %.1f s" % (most_gap / 60.0))
	ok(s._up(s.turrets) == 0 and s.builder == null, "Nobody rebuilds the turrets any more")
	ok(many >= 2 and many <= w._info.base.most, "The enemy keeps sending help, up to %d at once" % many)
	ok(s._sections(w).size() == count and walls.all(func(b: World.Block) -> bool: return b.hp == b.full), "The enemy can't hurt its own walls")
	var b := walls[0]
	w.you.pos = b.rect.get_center() + Vector2(0, 200)
	for r in w.robots + []:
		if not r is Guard and not r is Worker:
			w._hurt_robot(r, 9999)
	_beat(w)
	w.you.aim = 0.0
	w.you.turn = Vector2.UP
	w.you.trigger = true
	_run(w, 2.0)
	ok(b.hp < b.full, "Your guns fire at a wall that you point at")
	w._hurt_block(w.blocks.find(b), 9999)
	_run(w, 0.2)
	ok(s.stage == Siege.Stage.WORKERS and s._up(s.workers) == 5, "Behind the wall are the workers")
	for r in s.workers:
		w._hurt_robot(r, 9999)
	_run(w, 1.0)
	ok(w.repairs.size() == 2, "And the second repair, the last before the bosses")
	ok(w.bosses.is_empty(), "You get a moment before the bosses")
	_run(w, 3.0)
	ok(w.bosses.size() == 2 and w.bosses[0] is Machine and w.bosses[1] is World.Craft, "Then Warlord and Viper come out together")
	w._hurt_robot(w.bosses[0], 9999)
	_run(w, 1.0)
	ok(not w.won, "One of them isn't enough")
	w._hurt(w.bosses[1], 9999, w.bosses[1].pos)
	_run(w, 0.2)
	ok(w.won and w.robots_left() == 0 and w.enemy_drones() == 0, "The base falls with both of them")


## The harder difficulties: more enemies, more health, faster fire, and the same number of bosses
func _check_harder() -> void:
	for d in [1, 2]:
		var name_: String = Story.DIFFICULTIES[d].name
		var h: float = Story.DIFFICULTIES[d].harder
		var wrong := []
		for id in Story.ids():
			var was := Story.load_level(id)
			var now := Story.load_level(id, d)
			var most := 0
			for i in was.waves.size():
				for type: String in was.waves[i]:
					most = maxi(most, int(now.waves[i][type]) - 2 * int(was.waves[i][type]))
			if Story.how_many(now) != roundi(Story.how_many(was) * h) or Story.bosses(now) != Story.bosses(was) or most > 0:
				wrong.append("%s: %d and %d" % [id, Story.how_many(was), Story.how_many(now)])
		ok(wrong.is_empty(), "%s: every level has %d%% more enemies and the same bosses %s" % [name_, roundi((h - 1.0) * 100.0), wrong])
		wrong = []
		for type: String in Troops.DRONES.keys() + Troops.BOSSES.keys():
			if Troops.kind(type, h).armor != roundi(Troops.kind(type).armor * h):
				wrong.append(type)
		for type: String in Troops.ROBOTS:
			if Troops.robot(type, h).hp != roundi(Troops.ROBOTS[type].hp * h):
				wrong.append(type)
		ok(wrong.is_empty(), "%s: they all have more health %s" % [name_, wrong])
		for type: String in ["midge", "dart", "adder", "scuttler", "lancer", "warlord"]:
			var more := _attacks({type: 1}, h, 1) / _attacks({type: 1}, 1.0, 1)
			ok(absf(more - h) < 0.17, "%s: %s fires %.2f times as fast" % [name_, type, more])
		var crowd := _attacks({"midge": roundi(6 * h)}, h, 2) / _attacks({"midge": 6}, 1.0, 2)
		ok(crowd > h, "%s: a bigger wave really puts more on you, and doesn't just wait (%.2f times the fire)" % [name_, crowd])
	var w := World.new(Story.load_level("21-6", 2), [], 3)
	w.you.safe = 9999.0
	w.you.trigger = false
	ok(w.siege.turrets.size() == 6 and w.siege.workers.size() == 8 and w.siege.turrets[0].hp == 75, "Impossible: six turrets protect the base")
	for t in w.siege.turrets:
		w._hurt_robot(t, 9999)
	_run(w, 4.0)
	ok(w.siege.guards.size() == 6 and w.siege.stage == Siege.Stage.WALLS, "Impossible: each of them gets a defender")


## How many times a minute these enemies fire at you while you fly in a small circle
func _attacks(who: Dictionary, h: float, attackers: int) -> float:
	var shots := [0]
	for n in 3:
		var w := _field([who], {"harder": h, "attackers": attackers})
		w.event.connect(func(kind: String, _at: Vector2, _size: float) -> void: shots[0] += int(kind in ["cannon", "shot", "gun"]))
		w.rng.seed = n + 1
		for i in 60 * 80:
			w.you.pos = Vector2(500, 750) + Vector2.from_angle(i * TICK * 0.5) * 60.0
			w.step(TICK)
	return shots[0] / 4.0


## Returns how many of the runs the stand-in player won.
func _play(id: String) -> float:
	var map := Story.load_level(id, difficulty)
	var wins := 0
	var total := 0.0
	var health := 0
	var stuck := false
	var inside := false
	var reached := {}
	for n in runs:
		var w := World.new(map, [], n * 31 + 7)
		w.you.brain = load("res://tests/expert_pilot.gd").new(w.rng) if expert else LevelPilot.new(w.rng, how)
		if pace > 0.0:
			w.pace *= pace / float(map.get("pace", 1.0))
		while not w.won and not w.lost and w.time < (LONGEST * 2.0 if expert else LONGEST):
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
	ok(wins >= (2 if difficulty == 0 else 1), "%s: can be won" % id)
	return float(wins) / runs


func _check_climb(rates: Dictionary) -> void:
	var by_area: Array[float] = []
	for a in Story.AREAS.size():
		var sum := 0.0
		for n in Story.count(a):
			sum += rates["%d-%d" % [a + 1, n + 1]]
		by_area.append(sum / Story.count(a))
	print("      won by area: ", by_area)
	ok(by_area[0] > by_area[4] and by_area[5] > by_area[9] and by_area[10] > by_area[14] and by_area[15] > by_area[19], "In each set of five areas, the last is harder than the first")
