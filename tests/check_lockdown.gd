extends SceneTree
## Checks Lockdown without drawing anything: every room can be crossed, the rules hold, and a stand-in player
## gets a fair game.
##   godot --headless --path . --script res://tests/check_lockdown.gd
## Add  -- rules  to skip the games, or  -- quick,  -- average  or  -- slow  to play only that player's.

const Rules := preload("res://scripts/lockdown/rules.gd")
const Pilot := preload("res://tests/lockdown_pilot.gd")
const TICK := 1.0 / 60.0
const GAMES := 12
var bad := 0


func _init() -> void:
	var only := OS.get_cmdline_user_args()
	if only.is_empty() or "rules" in only:
		_check_rooms()
		_check_rules()
	var players := {"quick": 0.12, "average": 0.3, "slow": 0.5}
	for who: String in players:
		if only.is_empty() or who in only:
			_games(who, players[who])
	print("ALL GOOD" if bad == 0 else "%d PROBLEMS" % bad)
	quit(bad)


func ok(good: bool, what: String) -> void:
	print("ok    " if good else "WRONG ", what)
	bad += int(not good)


func _check_rooms() -> void:
	var stuck := 0
	var unsafe := 0
	var looks := {}
	for n in 400:
		var r := Rules.new(n + 1)
		for k in n % 5:
			r._enter(Vector2i(k, n), Rules.SIDES[k % 4], k + 1)
		looks[str(r.room.walls)] = true
		unsafe += int(r.touches(r.pos, 24.0))
		for s in r.room.sentries:
			unsafe += int(r.touches(s.pos, Rules.SENTRY_R + 3.0) or s.pos.distance_to(r.pos) < 130.0)
		# Fly the middle of the cells from the start to all three doors, as wide as the drone
		var been := {Vector2i(r.pos / Rules.CELL): true}
		var todo: Array = been.keys()
		while not todo.is_empty():
			var c: Vector2i = todo.pop_back()
			for side in Rules.SIDES:
				if r.clear(Pilot.middle(c), Pilot.middle(c + side), 20.0) and not been.has(c + side):
					been[c + side] = true
					if Rect2i(0, 0, Rules.COLS, Rules.ROWS).has_point(c + side):
						todo.append(c + side)
		stuck += int(been.size() != Rules.COLS * Rules.ROWS + 3)
	ok(stuck == 0, "every part of 400 rooms, and all three open doors, can be reached (%d can't)" % stuck)
	ok(unsafe == 0, "nothing starts in a wall or next to you (%d)" % unsafe)
	ok(looks.size() > 300, "the rooms differ (%d kinds)" % looks.size())
	var a := Rules.new(5)
	var walls := str(a.room.walls)
	a._enter(Vector2i.UP, Vector2i.DOWN, 2)
	a._enter(Vector2i.ZERO, Vector2i.DOWN, 3)
	ok(str(a.room.walls) == walls, "a room you come back to is the same")


## A room without inner walls or sentries, except the ones a check puts in
func _empty(number := 1) -> Rules:
	var r := Rules.new(1)
	r._enter(Vector2i.ZERO, Vector2i.DOWN, number)
	r.room.sentries.clear()
	r.room.walls = Rules._outside()
	r.room.walls.append(r.room.gate)
	return r


func _sentry(r: Rules, at: Vector2) -> Rules.Sentry:
	var s := Rules.Sentry.new()
	s.pos = at
	s.home = at
	s.cool = 99.0
	s.wait = 99.0
	r.room.sentries.append(s)
	r.room.total = r.room.sentries.size()
	return s


func _run(r: Rules, seconds: float) -> void:
	for t in roundi(seconds / TICK):
		r.step(TICK)


func _check_rules() -> void:
	var r := _empty()
	r.move = Vector2.LEFT
	_run(r, 2.0)
	ok(r.drones == 2 and r.down > 0.0, "touching a wall costs a drone")
	r = _empty()
	var way := Vector2(0.3, -1.0).normalized()
	r.move = way
	r.fire = Vector2(-1.0, -0.4)
	var from := r.pos
	_run(r, 0.6)
	ok((r.pos - from).normalized().dot(way) > 0.999 and r.pos.distance_to(from) > 40.0, "you can fly any way")
	ok(r.shots.size() > 0 and r.shots[0].vel.normalized().dot(r.fire.normalized()) > 0.95, "you can shoot any other way while you fly")
	r.move = Vector2.ZERO
	from = r.pos
	_run(r, 0.1)
	ok(r.pos.distance_to(from) > 4.0 and r.vel != Vector2.ZERO, "the drone takes a moment to stop")
	r = _empty()
	r.move = Vector2.UP
	for t in 600:
		if r.room.number == 1:
			r.step(TICK)
	ok(r.room.number == 2 and r.room.at == Vector2i.UP and r.room.from == Vector2i.DOWN and r.vel.y < -100.0 and r.drones == 3, "a door leads to the next room and shuts behind you")
	r = _empty()
	_sentry(r, r.pos + Vector2(0, -200))
	r.fire = Vector2.UP
	_run(r, 0.8)
	ok(r.killed == 1 and r.score == Rules.KILL + Rules.SWEEP, "one hit destroys a sentry, and a swept room pays extra")
	r = _empty(4)
	var a := _sentry(r, Vector2(100, 400))
	_sentry(r, Vector2(300, 400))
	r._shoot(a.pos + Vector2(22, 0), Vector2(200, 0), a)
	_run(r, 1.2)
	ok(r.killed == 1 and r.room.sentries == [a], "sentries hit each other")
	r = _empty()
	a = _sentry(r, Vector2(60, 200))
	a.go = Vector2.LEFT
	_run(r, 4.0)
	ok(r.killed == 1, "a sentry that walks into a wall is gone")
	r = _empty()
	_sentry(r, r.pos + Vector2(0, -150))
	r.shots.clear()
	r._shoot(r.pos + Vector2(0, -100), Vector2(0, 200), r.room.sentries[0])
	_run(r, 1.0)
	ok(r.drones == 2, "one hit costs a drone")
	_run(r, 1.0)
	ok(r.down <= 0.0 and r.room.sentries.size() == 1, "the next drone starts in the same room, with only the sentries that were left")
	r = _empty()
	_run(r, r.warden_after() - 0.5)
	ok(not r.warden_out, "the Warden waits")
	r.fire = Vector2.UP
	_run(r, 12.0)
	ok(r.drones < 3, "the Warden comes, and bullets don't stop it")
	var slow := true
	for n in range(1, 60):
		r.room.number = n
		slow = slow and r.warden_speed() < Rules.FLIGHT.sideways
	ok(slow, "you can always outfly the Warden")
	r = _empty()
	r.score = Rules.EXTRA - 50
	r._add(100)
	r._add(100)
	ok(r.drones == 4, "one more drone for each %d points" % Rules.EXTRA)
	r = _empty()
	for k in 3:
		r._lose()
		_run(r, Rules.DOWN + 0.1)
	ok(r.over and r.drones == 0, "the game ends when the last drone is lost")


func _games(who: String, wits: float) -> void:
	var rooms := []
	var scores := []
	var time := 0.0
	var how := {"wall": 0, "warden": 0, "other": 0}
	var own := 0
	var kills := 0
	for n in GAMES:
		var r := Rules.new(n + 1)
		var p := Pilot.new()
		p.wits = wits
		p.stay = 9.0
		r.event.connect(func(kind: String, _at: Vector2) -> void:
			if kind == "lost":
				how["wall" if r.touches(r.pos, Rules.YOUR_R) else "warden" if r.warden_out and r.warden.distance_to(r.pos) < 30.0 else "other"] += 1)
		for t in 60 * 60 * 5:
			p.think(r, TICK)
			r.step(TICK)
			time += TICK
			if r.over:
				break
		rooms.append(r.room.number)
		scores.append(r.score)
		kills += r.killed
	rooms.sort()
	scores.sort()
	print("      %s player: middle game reaches room %d with %d points (worst %d, best %d), %.0f s a game, lost to %s" % [who, rooms[GAMES / 2], scores[GAMES / 2], rooms[0], rooms[-1], time / GAMES, how])
	if who == "average":
		ok(rooms[GAMES / 2] >= 4 and rooms[GAMES / 2] <= 25, "an average player gets a fair game")
