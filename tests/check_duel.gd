extends SceneTree
## Checks the head-to-head battles without drawing anything: the arenas are fair, the rules hold, and a
## stand-in player meets every opponent in every arena.
##   godot --headless --path . --script res://tests/check_duel.gd
## Add  -- gnat  to play only that opponent, or  -- rules  to skip the battles. How hard they are for a person is
## in check_balance.gd.

const TICK := 1.0 / 60.0
## Flies your drone like a fair player: a bit slow to react, and its aim wanders.
const PLAYER := {"range": 200.0, "weave": 0.8, "wits": 0.3, "miss": 0.16, "lead": 0.6, "dodge": 0.35, "flinch": 45}
const ROUNDS := 6
var bad := 0



## The same against a robot. It steps out of the marks on the ground too.
class Fair extends LevelPilot:
	func think(world: World, me: World.Craft, dt: float) -> void:
		super(world, me, dt)
		var out := PhonePilot.marks(world, me)
		if out != Vector2.ZERO:
			me.move = out


func _init() -> void:
	var only := Array(OS.get_cmdline_user_args())
	if only.is_empty() or only[0] == "rules":
		for id: String in Duel.ARENAS:
			_check_arena(id)
			_check_room(id)
		_check_rules()
		_check_robots()
	if only.is_empty() or only[0] != "rules":
		for r in Rivals.LIST:
			if only.is_empty() or r.id in only:
				_battles(r.id)
	print("ALL GOOD" if bad == 0 else "%d PROBLEMS" % bad)
	quit(bad)


func ok(good: bool, what: String) -> void:
	print("ok    " if good else "WRONG ", what)
	bad += int(not good)


func _check_arena(id: String) -> void:
	var map := Duel.load_arena(id)
	var duel := Duel.new("gnat", map)
	var w := duel.next_round(1)
	var ends := [w.you.pos, duel.foe.pos]
	ok(ends.all(func(p: Vector2) -> bool: return w.clear_of(p, 40.0) == p), "%s: both ends are clear" % id)
	ok(not w.open_line(ends[0], ends[1], true) and not w.spots(w.you, duel.foe), "%s: the drones can't see each other at the start" % id)
	var fair := w.blocks.all(func(b: World.Block) -> bool:
		var turned := Rect2(w.size - b.rect.end, b.rect.size)
		return w.blocks.any(func(o: World.Block) -> bool: return o.rect.is_equal_approx(turned) and o.look == b.look))
	ok(fair, "%s: both halves are the same" % id)
	# Whichever gates are shut, one flood from the start reaches every open place
	var across := true
	var shut_in := 0
	for t in (18 if w.gates.size() else 1):
		w.time = t * 0.5 + 0.25
		w._step_gates(0.0)
		var nav := Nav.new()
		nav.update(w)
		var been := _flood(nav, w.you.pos)
		across = across and been.has(nav.cell(duel.foe.pos))
		for x in range(1, nav.grid.region.size.x - 1):
			for y in range(1, nav.grid.region.size.y - 1):
				shut_in += int(not nav.grid.is_point_solid(Vector2i(x, y)) and not been.has(Vector2i(x, y)))
	ok(across, "%s: there is always a way across" % id)
	ok(shut_in == 0, "%s: no place is ever walled off (%d)" % [id, shut_in])


## The biggest robots need more room. They must get from one end to the other, whichever gates are shut.
func _check_room(id: String) -> void:
	var duel := Duel.new("warlord", Duel.load_arena(id))
	var w := duel.next_round(1)
	ok(w.clear_of(w.you.pos, 46.0) == w.you.pos and w.clear_of(duel.foe.pos, 46.0) == duel.foe.pos, "%s: a robot fits at both ends" % id)
	var across := true
	var part := 1.0
	for t in (18 if w.gates.size() else 1):
		w.time = t * 0.5 + 0.25
		w._step_gates(0.0)
		var small := _flood(w.nav_for(Nav.ROOM, false), w.you.pos)
		var been := _flood(w.nav_for(44.0, true), w.you.pos)
		across = across and been.has(w.nav_for(44.0, true).cell(duel.foe.pos))
		part = minf(part, float(been.size()) / small.size())
	ok(across, "%s: the biggest robot can always get across (it reaches %d%%)" % [id, part * 100])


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


## An empty arena with two drones 200 apart
func _yard(more := {}) -> World:
	var map := {"duel": true, "size": [1000, 1000], "start": [500, 600]}
	map.merge(more)
	var w := World.new(map, [], 1)
	w.add_craft("kestrel", 2, Vector2(500, 400)).aim = PI
	return w


func _run(w: World, seconds: float) -> void:
	for i in roundi(seconds / TICK):
		w.step(TICK)


func _check_rules() -> void:
	var w := _yard()
	var foe := w.crafts[1]
	ok(w.you.hp == 100 and foe.hp == 100, "Both drones start a duel with their full armor")
	foe.trigger = false
	_run(w, 1.0)
	ok(foe.hp < 100 and w.you.hp == 100, "Bullets take health")
	_run(w, 9.0)
	ok(w.won and not w.lost and w.downed == 1, "Shooting down the opponent wins the round")

	w = _yard({"covers": [{"at": [500, 400], "r": 80, "look": "tree"}]})
	foe = w.crafts[1]
	foe.trigger = false
	_run(w, 1.0)
	ok(w.hidden(foe) and not w.spots(w.you, foe) and foe.hp == 100, "A drone under cover is hidden, and your guns don't give it away")
	foe.pos = w.you.pos + Vector2(0, -90)
	w.covers[0].pos = foe.pos
	w._step_covers(0.0)
	ok(w.hidden(foe) and w.spots(w.you, foe), "Up close, cover doesn't help")
	foe.pos = Vector2(500, 400)
	w.covers[0].pos = foe.pos
	w._step_covers(0.0)
	foe.loud = 1.0
	ok(w.spots(w.you, foe), "Firing gives a hidden drone away")
	w.time = World.LOCK
	foe.loud = 0.0
	w._step_radar(TICK)
	ok(w.exposed and w.spots(w.you, foe), "After %d seconds nobody can hide" % World.LOCK)

	w = _yard({"covers": [{"at": [500, 600], "r": 60, "look": "tree"}]})
	w.crafts[1].trigger = false
	w.crafts[1].loud = 99.0
	_run(w, 1.0)
	ok(w.crafts[1].hp == 100, "Under cover, your guns wait for your right thumb")
	w.you.turn = Vector2.UP
	_run(w, 1.0)
	ok(w.crafts[1].hp < 100, "Under cover, your guns fire when you aim")

	w = _yard({"blocks": [{"at": [400, 494, 200, 12], "look": "fence", "hp": 36}]})
	foe = w.crafts[1]
	foe.trigger = false
	var before := w.layout
	_run(w, 4.0)
	ok(w.walls.is_empty() and w.layout > before and foe.hp < 100, "Bullets break a fence, then get through")

	w = _yard({"blocks": [{"at": [400, 494, 200, 12], "look": "gate", "gate": [2, 2, 0]}]})
	w.crafts[1].trigger = false
	w.you.trigger = false
	ok(w.walls.is_empty(), "A gate starts open")
	w.you.pos = Vector2(500, 500)
	_run(w, 2.1)
	ok(w.walls.size() == 1 and w.clear_of(w.you.pos, 19.0) == w.you.pos, "A gate shuts, and pushes a drone out of the way")
	_run(w, 2.0)
	ok(w.walls.is_empty(), "The gate opens again")

	w = _yard()
	var bow := w.add_craft("longbow", 2, Vector2(500, 300))
	bow.aim = PI
	w.crafts[1].trigger = false
	w.crafts[1].hp = 0
	w.you.trigger = false
	_run(w, 0.8)
	ok(bow.charge > 0.0 and w.shots.is_empty(), "The sniper takes aim before it fires")
	_run(w, 0.8)
	ok(w.you.hp == 100 - bow.kind.power, "The sniper's shot lands")

	var duel := Duel.new("gnat", Duel.load_arena("urban"))
	var first := duel.next_round(1).you.pos
	duel.world.won = true
	duel.score()
	ok(not duel.over(), "One kill isn't enough")
	ok(duel.next_round(2).you.pos != first and duel.world.you.hp == 100, "The next round swaps ends and repairs both drones")
	duel.world.lost = true
	duel.score()
	duel.next_round(3).won = true
	duel.score()
	ok(duel.over() and duel.yours == 2 and duel.theirs == 1, "Two kills win the battle")


## Robots as opponents
func _check_robots() -> void:
	for r in Rivals.LIST:
		if not r.has("robot"):
			continue
		var duel := Duel.new(r.id, Duel.load_arena("scrap"))
		var w := duel.next_round(1)
		ok(duel.foe is Robot and duel.foe.hp == Rivals.robot(r).hp and w.crafts.size() == 1, "%s: a robot is your only opponent" % r.id)
		w.you.trigger = false
		w.you.hp = 100000
		_run(w, 30.0)
		ok(w.you.hp < 100000 and not w.lost, "%s: it finds you and attacks" % r.id)
		w._hurt_robot(duel.foe, 9999)
		ok(w.won and w.robots_left() == 0 and w.lobs.is_empty() and w.repairs.is_empty(), "%s: beating it wins the round, and nothing that it built is left" % r.id)
		_run(w, 2.0)
		duel.score()
		duel.next_round(2)
		ok(duel.yours == 1 and duel.world.robots.size() == 1 and duel.foe.hp == duel.foe.full and duel.foe.pos.y > duel.world.you.pos.y, "%s: the next round starts fresh, with the ends swapped" % r.id)
		var slowest := 0.0
		for arena: String in Duel.ARENAS:
			if arena == "maze":     # its gates can send a slow robot back and forth, until you move
				continue
			duel = Duel.new(r.id, Duel.load_arena(arena))
			for end in 2:
				w = duel.next_round(end + 1)
				w.you.trigger = false
				while w.you.hp == 100 and w.time < 60.0:
					w.step(TICK)
				slowest = maxf(slowest, w.time)
		ok(slowest < 45.0, "%s: it never gets stuck on its way to you (%d s at most)" % [r.id, slowest])
	var w := _yard()
	w.crafts.pop_back()
	var foe := w.add_rival_robot(Troops.ROBOTS.warlord, Vector2(500, 300))
	w.you.trigger = false
	_run(w, 0.5)
	foe.hp = 1
	var mite := Machine.new([Vector2(100, 100), Vector2(500, 500)] as Array[Vector2], Troops.ROBOTS.mite)
	w.robots.append(mite)
	w._hurt_robot(mite, 99)
	ok(not w.won, "Beating a Mite doesn't win the round")


func _battles(id: String) -> void:
	var won := 0
	var played := 0
	var longest := 0.0
	var inside := false
	var line := ""
	for arena: String in Duel.ARENAS:
		var duel := Duel.new(id, Duel.load_arena(arena))
		var wins := 0
		var total := 0.0
		for n in ROUNDS:
			var w := duel.next_round(n * 31 + 7)
			w.you.brain = Fair.new(w.rng, PLAYER) if duel.foe is Robot else Duelist.new(w.rng, PLAYER)
			while not w.won and not w.lost and w.time < 180.0:
				w.step(TICK)
				if roundi(w.time * 60.0) % 10 == 0:
					for c: Object in w.crafts + w.robots:
						inside = inside or w.clear_of(c.pos, c.radius - 2.0 if c is Robot else 15.0).distance_to(c.pos) > 0.5
			if w.time >= 180.0:
				print("      no end: %s in %s, health %d to %d, at %s and %s" % [id, arena, w.you.hp, duel.foe.hp, w.you.pos, duel.foe.pos])
			wins += int(w.won)
			total += w.time
			longest = maxf(longest, w.time)
		won += wins
		played += ROUNDS
		line += "  %s %d/%d in %ds" % [arena, wins, ROUNDS, total / ROUNDS]
	print("      %s:%s" % [id, line])
	ok(not inside, "%s: no drone gets inside a wall" % id)
	ok(longest < 180.0, "%s: every round ends (longest %d s)" % [id, longest])
	ok(won >= played * 0.5, "%s: can be beaten (you won %d of %d)" % [id, won, played])   # by a player this good
