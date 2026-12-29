extends RefCounted
## A stand-in player for Lockdown. It flies to a door, shoots what lines up with it and dodges some bullets.

const Rules := preload("res://scripts/lockdown/rules.gd")
var room: Rules.Room
var goal := Vector2i.UP
var stay := 7.0                ## seconds it fights before it heads for a door
var wits := 0.2                ## seconds it takes to notice something
var _wait := 0.0
var _dodge := Vector2.ZERO


func think(r: Rules, dt: float) -> void:
	if room != r.room:
		room = r.room
		var doors := Rules.SIDES.filter(func(s: Vector2i) -> bool: return s != room.from)
		goal = doors[r.rng.randi() % 3]
	r.move = Vector2.ZERO
	_wait -= dt
	if _wait <= 0.0:   # it only looks up now and then, like a person
		_wait = wits
		r.fire = Vector2.ZERO
		_dodge = Vector2.ZERO
		for s in r.shots:
			var to := r.pos - s.pos
			var way := s.vel.normalized()
			if s.by and to.dot(way) > 0.0 and to.length() < 190.0 and absf(to.cross(way)) < 20.0:
				for side: Vector2 in [way.orthogonal(), -way.orthogonal()]:
					if r.clear(r.pos, r.pos + side * 34.0, 14.0):
						_dodge = side
						break
		if _dodge == Vector2.ZERO:
			for s in r.room.sentries:
				var to := s.pos - r.pos
				if absf(to.cross(Rules.eight(to))) < 14.0 and to.length() < 420.0 and r.clear(r.pos, s.pos):
					r.fire = Rules.eight(to)
					break
	if r.fire != Vector2.ZERO:
		return
	if _dodge != Vector2.ZERO and r.clear(r.pos, r.pos + _dodge * 6.0, 13.0):
		r.move = _dodge
		return
	if r.time < stay and not r.room.sentries.is_empty():
		_line_up(r)
		return
	_go(r)


## Move a little until the nearest sentry in plain sight is straight ahead.
func _line_up(r: Rules) -> void:
	for s in r.room.sentries:
		var to := s.pos - r.pos
		if to.length() < 330.0 and r.clear(r.pos, s.pos):
			var way := Vector2(signf(to.x), 0) if absf(to.x) < absf(to.y) else Vector2(0, signf(to.y))
			if r.clear(r.pos, r.pos + way * 12.0, 14.0):
				r.move = way
			return


## Along the middle of the cells to the door
func _go(r: Rules) -> void:
	var here := Vector2i((r.pos / Rules.CELL).floor()).clamp(Vector2i.ZERO, Vector2i(Rules.COLS - 1, Rules.ROWS - 1))
	var last := Vector2i(Rules.COLS / 2, Rules.ROWS / 2) + goal * Vector2i(Rules.COLS / 2, Rules.ROWS / 2)
	var next := last + goal
	if here != last:
		var way := {last: last}
		var todo: Array[Vector2i] = [last]
		while not way.has(here) and not todo.is_empty():
			var c: Vector2i = todo.pop_front()
			for side in Rules.SIDES:
				var n := c + side
				if Rect2i(0, 0, Rules.COLS, Rules.ROWS).has_point(n) and not way.has(n) and r.clear(middle(c), middle(n), 12.0):
					way[n] = c
					todo.append(n)
		next = way.get(here, here)
	var to := middle(next) - middle(here)
	var off := middle(here) - r.pos
	var side := Vector2(off.x, 0) if to.x == 0.0 else Vector2(0, off.y)   # first get in line with the way out
	r.move = Rules.eight(side) if side.length() > 4.0 else Rules.eight(to)


static func middle(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * Rules.CELL
