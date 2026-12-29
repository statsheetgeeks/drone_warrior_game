extends SceneTree
## Checks the head-to-head battles without drawing anything: the arenas are fair, the rules hold, and a
## stand-in player meets every opponent in every arena.
##   godot --headless --path . --script res://tests/check_duel.gd
## Add  -- gnat  to play only that opponent, or  -- rules  to skip the battles.

const TICK := 1.0 / 60.0
## Flies your drone like a fair player: a bit slow to react, and its aim wanders.
const PLAYER := {"range": 200.0, "weave": 0.8, "wits": 0.3, "miss": 0.16, "lead": 0.6, "dodge": 0.35, "flinch": 45}
const ROUNDS := 6
var bad := 0


func _init() -> void:
	var only := OS.get_cmdline_user_args()
	if only.is_empty() or only[0] == "rules":
		for id: String in Duel.ARENAS:
			_check_arena(id)
		_check_rules()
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
			w.you.brain = Duelist.new(w.rng, PLAYER)
			while not w.won and not w.lost and w.time < 180.0:
				w.step(TICK)
				if roundi(w.time * 60.0) % 10 == 0:
					for c in w.crafts:
						inside = inside or w.clear_of(c.pos, 15.0).distance_to(c.pos) > 0.5
			wins += int(w.won)
			total += w.time
			longest = maxf(longest, w.time)
		won += wins
		played += ROUNDS
		line += "  %s %d/%d in %ds" % [arena, wins, ROUNDS, total / ROUNDS]
	print("      %s:%s" % [id, line])
	ok(not inside, "%s: no drone gets inside a wall" % id)
	ok(longest < 180.0, "%s: every round ends (longest %d s)" % [id, longest])
	ok(won >= played * 0.2 and won < played, "%s: can be beaten, but not every time (you won %d of %d)" % [id, won, played])
