extends RefCounted
## A stand-in player for Lockdown. It flies to a door, shoots what lines up with it and dodges some bullets.

const Rules := preload("res://scripts/lockdown/rules.gd")
var room: Rules.Room
var goal := Vector2i.UP
var stay := 7.0                ## seconds it fights before it heads for a door
var miss := 0.08               ## how far off its aim can be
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
			var near := 420.0
			for s in r.room.sentries:
				var to := s.pos - r.pos
				if to.length() < near and r.clear(r.pos, s.pos):
					near = to.length()
					r.fire = to.rotated(r.rng.randf_range(-miss, miss))
	if _dodge != Vector2.ZERO and r.clear(r.pos, r.pos + _dodge * 6.0, 13.0):
		r.move = _dodge
		return
	if r.time < stay and not r.room.sentries.is_empty():
		_hold(r)
		return
	_go(r)


## Stop, and back away from anything that comes close.
func _hold(r: Rules) -> void:
	for s in r.room.sentries:
		var off := r.pos - s.pos
		if off.length() < 110.0 and r.clear(r.pos, s.pos) and r.clear(r.pos, r.pos + off.normalized() * 50.0, 16.0):
			r.move = off.normalized() * 0.5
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
	var to := Vector2(next - here)
	var off := middle(here) - r.pos
	off -= off.project(to) if to != Vector2.ZERO else Vector2.ZERO   # how far it is from the line to fly along
	r.move = (off * 0.03 + to * (0.75 if off.length() < 24.0 else 0.0)).limit_length(1.0)


static func middle(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * Rules.CELL
