extends SceneTree
## Checks Face-off without drawing anything: the fields are fair, the rules hold, and computer pilots of each level
## play every game against each other.
##   godot --headless --path . --script res://tests/check_faceoff.gd
## Add  -- rules  to skip the games.

const Rules := preload("res://scripts/faceoff/rules.gd")
const Flyer := preload("res://scripts/faceoff/pilot.gd")
const TICK := 1.0 / 60.0
const ROUNDS := 2
var bad := 0


func _init() -> void:
	_check_fields()
	_check_rules()
	if not "rules" in OS.get_cmdline_user_args():
		_check_games()
	print("ALL GOOD" if bad == 0 else "%d PROBLEMS" % bad)
	quit(bad)


func ok(good: bool, what: String) -> void:
	print("ok    " if good else "WRONG ", what)
	bad += int(not good)


func ready_(game: String, field: String) -> Rules:
	var r := Rules.new(game, field, 5)
	r.ready = 0.0
	return r


func run(r: Rules, seconds: float) -> void:
	for i in roundi(seconds / TICK):
		r.step(TICK)


func _check_fields() -> void:
	for f: String in Rules.FIELDS:
		var r := ready_("straight", f)
		var even := true
		var free := 0
		for x in Rules.COLS:
			for y in Rules.ROWS:
				even = even and r.solid(x, y) == r.solid(Rules.COLS - 1 - x, Rules.ROWS - 1 - y)
				free += int(not r.solid(x, y))
		var been := {Vector2i(r.you.pos / Rules.CELL): true}
		var todo: Array = been.keys()
		while not todo.is_empty():
			var c: Vector2i = todo.pop_back()
			for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if not r.solid(c.x + side.x, c.y + side.y) and not been.has(c + side):
					been[c + side] = true
					todo.append(c + side)
		ok(even and been.size() == free, "%s is the same for both sides, and every part can be reached" % f)
	for g in Rules.GAMES:
		for f: String in Rules.fields(g.id):
			var r := Rules.new(g.id, f, 1)
			if not r.sky and (r.wall(r.you.pos) or r.wall(r.foe.pos)):
				ok(false, "%s on %s starts in a wall" % [g.id, f])


func _check_rules() -> void:
	var r := ready_("straight", "Open")
	r.you.trigger = true
	r.step(TICK)
	ok(r.you.shells.size() == 1, "the trigger fires")
	run(r, 0.5)
	ok(r.you.shells.size() == 1, "only one shell is in the air")
	r.you.trigger = false
	r.foe.pos = r.you.pos + Vector2(0, -300)
	run(r, 1.0)
	ok(r.you.score == 1 and r.foe.score == 0 and r.foe.stir > 0.0, "a hit scores a point and sends the other side spinning")
	r.foe.trigger = true
	r.step(TICK)
	ok(r.foe.shells.is_empty(), "nobody fires while the other side spins")

	r = ready_("straight", "Open")
	r.you.want = Vector2.RIGHT * Rules.SLOW
	var from := r.you.pos
	run(r, 1.0)
	ok(r.you.pos == from and absf(r.you.ang) < 0.01, "a small push turns the drone and doesn't move it")
	r.you.want = Vector2.RIGHT
	run(r, 5.0)
	ok(is_equal_approx(r.you.pos.x, Rules.SIZE.x - Rules.R), "walls stop a drone")
	r.you.want = Vector2(1, -1).normalized()
	from = r.you.pos
	run(r, 1.0)
	ok(r.you.pos.y < from.y - 50.0, "it slides along a wall")

	r = ready_("straight", "Blocks")
	r.you.trigger = true
	run(r, 1.4)
	r.you.trigger = false
	ok(r.you.score == 0, "a block stops a straight shot")

	r = ready_("steered", "Open")
	r.you.trigger = true
	run(r, 0.3)
	r.you.want = Vector2.RIGHT * Rules.SLOW
	run(r, 0.6)
	ok(r.you.shells.size() == 1 and r.you.shells[0].vel.normalized().x > 0.99, "a steered shell turns with its drone")

	r = ready_("ricochet", "Open")
	r.you.ang = -PI / 4.0
	r.foe.pos = Vector2(20, 20)
	r.you.trigger = true
	run(r, 1.5)
	ok(r.you.shells.size() == 1 and r.you.shells[0].bounces == 1 and r.you.shells[0].vel.x < 0.0 and r.you.shells[0].vel.y < 0.0, "a shell bounces off a wall like light")

	r = ready_("bank", "Open")
	r.foe.pos = r.you.pos + Vector2(0, -200)
	r.you.trigger = true
	run(r, 1.0)
	ok(r.you.score == 0 and not r.you.shells.is_empty(), "a bank shot passes until it has bounced")
	r.foe.pos = Vector2(240, 100)
	run(r, 1.6)
	ok(r.you.score == 1, "and counts after that")

	r = ready_("ghosts", "Open")
	r.step(TICK)
	ok(r.hidden(r.you), "a ghost can't be seen")
	r.you.trigger = true
	r.step(TICK)
	ok(not r.hidden(r.you), "until it fires")
	r.you.trigger = false
	run(r, 1.0)
	ok(r.hidden(r.you), "and then it's gone again")
	r.you.want = Vector2.DOWN
	run(r, 1.4)
	var gave := false
	for i in 30:
		r.step(TICK)
		gave = gave or not r.hidden(r.you)
	r.you.want = Vector2.UP
	run(r, 1.0)
	r.you.want = Vector2.DOWN
	for i in 90:
		r.step(TICK)
		gave = gave or not r.hidden(r.you)
	ok(gave, "a bump gives it away")

	r = ready_("dogfight", "Clear")
	r.foe.pos = Vector2(400, 400)
	r.you.pos = Vector2(100, 100)
	r.you.vel = Vector2.UP * 100.0
	r.foe.vel = Vector2.DOWN * 100.0
	run(r, 2.0)
	ok(r.you.pos.y > 600.0, "the top of the sky leads to the bottom, and nobody stops")
	r = ready_("wingmen", "Clear")
	r.foe.pos = Vector2(r.you.pos.x + 64, r.you.pos.y - 200)
	r.you.trigger = true
	r.step(TICK)
	ok(r.you.shells.size() == 2, "wingmen fire together")

	r = ready_("straight", "Open")
	run(r, Rules.TIME + 0.1)
	ok(r.over, "the game ends after two minutes")


## Pilots work the same controls as a person, so they can play each other. Each game runs on a thread of its own.
func _check_games() -> void:
	var jobs := []
	for g in Rules.GAMES:
		for f: String in Rules.fields(g.id):
			for pair: Array in [["Ace", "Regular"], ["Regular", "Rookie"], ["Regular", "Regular"]]:
				for n in ROUNDS:
					jobs.append({"game": g.id, "field": f, "pair": pair, "n": n})
	var task := WorkerThreadPool.add_group_task(func(i: int) -> void: _play(jobs[i]), jobs.size(), -1, true)
	WorkerThreadPool.wait_for_group_task_completion(task)
	var wins := {}
	var i := 0
	while i < jobs.size():
		var words := "%s, %s: " % [jobs[i].game, jobs[i].field]
		var hits := 0
		for k in 3:
			var a := 0
			var b := 0
			for n in ROUNDS:
				a += jobs[i].a
				b += jobs[i].b
				ok_quiet(not jobs[i].stuck, "a drone was in a wall")
				i += 1
			hits += a + b
			var pair: Array = jobs[i - 1].pair
			words += "  %s %.1f, %s %.1f" % [pair[0], float(a) / ROUNDS, pair[1], float(b) / ROUNDS]
			if pair[0] != pair[1]:
				wins[pair] = wins.get(pair, [0, 0, 0])
				wins[pair][0] += a
				wins[pair][1] += b
				wins[pair][2] += int(a > b)
		ok(hits >= ROUNDS * 3 * 3, words)
	for pair: Array in wins:
		ok(wins[pair][0] > wins[pair][1] * 1.2, "%s beats %s, %d hits to %d, and on %d of 19 fields" % [pair[0], pair[1], wins[pair][0], wins[pair][1], wins[pair][2]])


func ok_quiet(good: bool, what: String) -> void:
	if not good:
		ok(false, what)


static func _play(job: Dictionary) -> void:
	var r := Rules.new(job.game, job.field, 100 + job.n)
	var a: Rules.Craft = r.foe if job.n % 2 else r.you   # they take turns at each end
	var b := r.other(a)
	var one := Flyer.new(job.pair[0])
	var two := Flyer.new(job.pair[1])
	job.stuck = false
	while not r.over:
		one.think(r, a, TICK)
		two.think(r, b, TICK)
		r.step(TICK)
		job.stuck = job.stuck or (not r.sky and (r.wall(a.pos) or r.wall(b.pos)))
	job.a = a.score
	job.b = b.score
