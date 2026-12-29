extends SceneTree
## Checks the rules without drawing anything: a simple pilot plays the test map from start to finish.
##   godot --headless --path . --script res://tests/check_game.gd

const TICK := 1.0 / 60.0
var bad := 0


func _init() -> void:
	var map := World.load_map("res://maps/proving_ground.json")
	_check_map(map)
	_check_flight(map)
	_check_rules(map)
	var wins := 0
	for run in 12:
		wins += int(_play(map, run + 1))
	ok(wins >= 6, "The pilot wins at least half its runs (%d of 12)" % wins)
	print("ALL GOOD" if bad == 0 else "%d PROBLEMS" % bad)
	quit(bad)


func ok(good: bool, what: String) -> void:
	print("ok    " if good else "WRONG ", what)
	bad += int(not good)


func _check_map(map: Dictionary) -> void:
	var w := World.new(map, [], 1)
	ok(w.clear_of(w.start, 30.0) == w.start, "The start is clear of buildings")
	var clear := true
	for r in w.robots:
		for i in r.route.size():
			var a := r.route[i]
			var b := r.route[(i + 1) % r.route.size()]
			for k in 21:
				clear = clear and w.clear_of(a.lerp(b, k / 20.0), 60.0) == a.lerp(b, k / 20.0)
	ok(clear, "Every robot's route is clear of buildings")


func _check_flight(map: Dictionary) -> void:
	for test: Array in [["ahead", Vector2.UP, 215.0], ["sideways", Vector2.LEFT, 150.0], ["backward", Vector2.DOWN, 95.0]]:
		var w := World.new(map, [], 1)
		w.walls.clear()
		w.you.pos = Vector2(960, 960)
		w.you.turn = Vector2.UP
		w.you.move = test[1]
		for i in 60:
			w._fly(w.you, TICK)
		ok(absf(w.you.vel.length() - test[2]) < 1.0, "Top speed %s is %d, as in Open Sky" % [test[0], roundi(w.you.vel.length())])
	var c := World.new(map, [], 1)
	c.you.pos = Vector2(400, 700)
	c.you.move = Vector2.LEFT
	for i in 300:
		c._fly(c.you, TICK)
	ok(c.clear_of(c.you.pos, 19.0) == c.you.pos, "A building stops the drone")
	c.you.move = Vector2(-1, 1)
	for i in 900:
		c._fly(c.you, TICK)
	ok(c.you.pos.x >= World.EDGE and c.you.pos.y <= c.size.y - World.EDGE, "The edge of the map stops the drone")


func _check_rules(map: Dictionary) -> void:
	var w := World.new(map, [], 1)
	var r := w.robots[0]
	w._hurt_robot(r, 1)
	ok(w.enemy_drones() == 2, "A robot that is attacked calls two drones")
	r.heading = 0.0
	ok(r.from_behind(Vector2.UP) and not r.from_behind(Vector2.DOWN) and not r.from_behind(Vector2.LEFT), "Only shots from behind reach the vents")
	w.you.safe = 0.0
	w._hurt(w.you, 1, w.you.pos)
	w._hurt(w.you, 1, w.you.pos)
	ok(w.you.hp == w.you.kind.hp - 1, "A second hit right after the first doesn't count")
	w._hurt_robot(r, 999)
	ok(w.repairs.size() == 1 and w.robots_left() == 2, "A beaten robot leaves a repair")
	w.you.pos = w.repairs[0]
	w._step_repairs()
	ok(w.you.hp == w.you.kind.hp and w.repairs.is_empty(), "The repair fixes the drone")
	var again := World.new(map, w.broken(), 1)
	ok(again.robots_left() == 2 and again.you.hp == 4, "Trying again keeps beaten robots beaten")
	again._hurt_robot(again.robots[1], 999)
	again._hurt_robot(again.robots[2], 999)
	ok(again.won, "Beating every robot wins")
	var solo := World.new(map, [], 1)
	var rival := solo.add_craft("kestrel", 3, solo.start + Vector2(0, -200))
	solo.you.safe = 0.0
	rival.aim = PI
	rival.lazy = 0.0
	for i in 90:
		solo.step(TICK)
	ok(rival.hp < 4 and solo.you.hp < 4, "Two drones on different teams can fight, for later battles")


func _play(map: Dictionary, n: int) -> bool:
	var w := World.new(map, [], n)
	var pilot := Pilot.new(w)
	var inside := false
	while not w.won and not w.lost and w.time < 420.0:
		pilot.fly(w)
		w.step(TICK)
		inside = inside or w.clear_of(w.you.pos, 19.0) != w.you.pos
	print("      run %d: %s at %d s, robots left %d, drones shot down %d, hits taken %d" % [n, "won" if w.won else "lost" if w.lost else "OUT OF TIME", w.time, w.robots_left(), w.downed, w.hits])
	if inside:
		ok(false, "The drone got inside a building")
	return w.won
