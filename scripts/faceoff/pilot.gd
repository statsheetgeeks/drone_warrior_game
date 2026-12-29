extends RefCounted
## The computer pilot in Face-off. It works the same controls as your thumbs, flies the same drone at the same
## speed, and only knows where you are while it could see you.

const Rules := preload("res://scripts/faceoff/rules.gd")

##   wits    seconds before it reacts to something new      miss    how far off its aim can be, in radians
##   pause   seconds it waits between shots                 dodge   how often it gets out of a shell's way
##   stray   how often it loses its line in the sky
##   tricks  whether it looks for shots off the walls
const LEVELS := {
	"Rookie": {"wits": 0.7, "miss": 0.3, "pause": 2.6, "dodge": 0.1, "stray": 0.6, "tricks": false},
	"Regular": {"wits": 0.4, "miss": 0.14, "pause": 1.4, "dodge": 0.5, "stray": 0.35, "tricks": true},
	"Ace": {"wits": 0.18, "miss": 0.04, "pause": 0.4, "dodge": 0.9, "stray": 0.1, "tricks": true},
}
const WAYS := 48               ## how many directions it tries
const EACH := 3                ## how many of them in one frame

var level: Dictionary
var known := Vector2.ZERO      ## where it last saw the other side
var known_vel := Vector2.ZERO
var known_age := 99.0
var _scan := 0
var _best := 99.0
var _best_way := 0.0
var _shot := INF               ## the direction of a shot that would hit, or INF
var _error := 0.0
var _error_age := 9.0
var _wait := 1.0
var _was_flying := false
var _goal := Vector2.ZERO
var _goal_age := 0.0
var _path := Vector2.ZERO
var _path_age := 9.0
var _threat: Rules.Shell
var _threat_age := 0.0
var _dodges := false
var _drift := 0.0


func _init(level_name: String) -> void:
	level = LEVELS[level_name]


func think(r: Rules, me: Rules.Craft, dt: float) -> void:
	me.trigger = false
	me.want = Vector2.ZERO
	if r.ready > 0.0 or me.stir > 0.0:
		return
	_look(r, me, dt)
	_wait -= dt
	if _was_flying and me.shells.is_empty():
		_wait = level.pause * r.rng.randf_range(0.6, 1.4)
	_was_flying = not me.shells.is_empty()
	_error_age += dt
	if _error_age > 0.9:
		_error_age = 0.0
		_error = r.rng.randf_range(-1.0, 1.0) * level.miss
	if r.sky:
		_dogfight(r, me, dt)
	else:
		_duel(r, me, dt)


func _look(r: Rules, me: Rules.Craft, dt: float) -> void:
	var them := r.other(me)
	known_age += dt
	var near := INF
	for i in them.ships.size():
		if not r.hidden(them, i):
			var gap := r.to(me.pos, r.ship(them, i))
			if gap.length() < near:
				near = gap.length()
				known = r.ship(them, i)
				known_vel = them.vel
				known_age = 0.0


# ---- On the ground

func _duel(r: Rules, me: Rules.Craft, dt: float) -> void:
	if r.game.has("steer") and not me.shells.is_empty() and known_age < 2.0:
		var s: Rules.Shell = me.shells[0]
		var next := known if r.clear(s.pos, known, 5.0) else _along(r, s.pos, known)
		me.want = (next - s.pos).normalized().rotated(_error) * Rules.SLOW
		return
	if _get_away(r, me, dt):
		return
	if r.can_fire(me) and _wait <= 0.0 and known_age < 0.7 and r.other(me).safe <= 0.0:
		_try_ways(r, me)
		if _shot != INF:
			var way := _shot + _error
			me.want = Vector2.from_angle(way) * Rules.SLOW   # stop and turn
			me.trigger = absf(angle_difference(me.ang, way)) < 0.03
			return
	else:
		_shot = INF
	_go(r, me, dt)


## Try a few directions each frame, by following a shell that isn't there. After a full circle it knows the best.
func _try_ways(r: Rules, me: Rules.Craft) -> void:
	for i in EACH:
		var way := _scan * TAU / WAYS if _scan < WAYS else r.to(me.pos, known + known_vel * me.pos.distance_to(known) / r.game.speed).angle()
		var off := _miss(r, me.pos, way)
		if off < _best:
			_best = off
			_best_way = way
		_scan += 1
		if _scan > WAYS:
			_shot = _best_way if _best < Rules.R else INF
			_scan = 0
			_best = 99.0
			return


## How far a shell fired this way would pass from the other drone
func _miss(r: Rules, from: Vector2, way: float) -> float:
	var s := r.shell(from, way)
	var near := 99.0
	var t := 0.0
	var step := 1.0 / 20.0
	while not s.gone and t < 2.2:
		r.advance(s, step)
		t += step
		if s.bounces > (1 if level.tricks or r.game.has("bank") else 0) + int(r.game.has("bank") and level.tricks):
			break
		if r.live(s) and not s.gone:
			near = minf(near, s.pos.distance_to(known + known_vel * minf(t, 0.6)) + t * 1.5)
	return near


## Get out of the way of a shell, if it notices in time.
func _get_away(r: Rules, me: Rules.Craft, dt: float) -> bool:
	var them := r.other(me)
	if them.shells.is_empty():
		_threat = null
		return false
	var s: Rules.Shell = them.shells[0]
	if s != _threat:
		_threat = s
		_threat_age = 0.0
		_dodges = r.rng.randf() < level.dodge
	_threat_age += dt
	if not _dodges or _threat_age < level.wits:
		return false
	var way := s.vel.normalized()
	var gap := r.to(s.pos, me.pos)
	if gap.dot(way) < 0.0 or gap.length() > 330.0 or absf(gap.cross(way)) > 34.0:
		return false
	var side := way.orthogonal()
	if gap.dot(side) < 0.0:
		side = -side
	if not r.sky and not r.clear(me.pos, me.pos + side * 40.0, Rules.R):
		side = -side
	me.want = side
	return true


## Close in on the other drone, and move about once it's near.
func _go(r: Rules, me: Rules.Craft, dt: float) -> void:
	_goal_age -= dt
	var close := me.pos.distance_to(known) < 230.0 and r.clear(me.pos, known)
	if _goal_age <= 0.0 or me.pos.distance_to(_goal) < 24.0:
		_goal_age = r.rng.randf_range(1.2, 2.6)
		_path_age = 9.0
		if known_age < 3.0 and not close and r.rng.randf() < 0.75:
			_goal = known
		else:
			_goal = _free(r, me.pos if close else Rules.SIZE / 2.0, 150.0 if close else 420.0)
	_path_age += dt
	if _path_age > 0.25 or me.pos.distance_to(_path) < 8.0:
		_path_age = 0.0
		_path = _along(r, me.pos, _goal)
	me.want = (_path - me.pos).normalized()


func _free(r: Rules, near: Vector2, far: float) -> Vector2:
	for i in 30:
		var c := Vector2i(r.rng.randi() % Rules.COLS, r.rng.randi() % Rules.ROWS)
		if not r.solid(c.x, c.y) and _middle(c).distance_to(near) < far:
			return _middle(c)
	return near


static func _middle(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * Rules.CELL


## The next place to head for on the shortest way around the walls
func _along(r: Rules, from: Vector2, goal: Vector2) -> Vector2:
	if r.clear(from, goal, Rules.R):
		return goal
	var a := Vector2i((from / Rules.CELL).floor())
	var b := Vector2i((goal / Rules.CELL).floor())
	var next := {b: b}
	var todo: Array[Vector2i] = [b]
	var i := 0
	while i < todo.size() and not next.has(a):
		var c := todo[i]
		i += 1
		for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n := c + side
			if not next.has(n) and not r.solid(n.x, n.y):
				next[n] = c
				todo.append(n)
	if not next.has(a):
		return goal
	var at: Vector2i = next[a]
	for k in 6:   # cut the corners that can be cut
		if at == b or not r.clear(from, _middle(next[at]), Rules.R):
			break
		at = next[at]
	return _middle(at)


# ---- In the sky

func _dogfight(r: Rules, me: Rules.Craft, dt: float) -> void:
	_goal_age -= dt
	if _goal_age <= 0.0:   # now and then it breaks away, so that nobody circles forever
		_goal_age = r.rng.randf_range(1.0, 2.5)
		_drift = r.rng.randf_range(-1.4, 1.4) if r.rng.randf() < level.stray else 0.0
	if _get_away(r, me, dt):
		return
	if known_age > 1.2:
		me.want = Vector2.from_angle(me.ang + _drift * 0.5)
		return
	var gap := INF * Vector2.ONE
	for i in me.ships.size():   # line up whichever drone is closest to a hit
		var g := r.to(r.ship(me, i), known + known_vel * known_age)
		g += (known_vel) * minf(0.7, g.length() / r.game.speed)
		if gap.x == INF or absf(angle_difference(me.ang, g.angle())) < absf(angle_difference(me.ang, gap.angle())):
			gap = g
	var way := gap.angle() + _error
	me.want = Vector2.from_angle(way + _drift)
	var reach: float = r.game.speed * r.game.life
	me.trigger = _wait <= 0.0 and gap.length() < reach * 0.8 and absf(angle_difference(me.ang, way)) < 0.07
