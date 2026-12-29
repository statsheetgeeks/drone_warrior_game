class_name World extends RefCounted
## The rules of the game: flying, shooting, damage and winning. It never draws, plays sound or reads the
## screen. main.gd passes it what the thumbs do, view.gd draws it, and event tells them both what happened.
##
## Every drone is a Craft with a team, whoever flies it. Bullets hurt anyone on another team. That is what
## head-to-head battles and battle royales will build on: add more crafts, each with its own team.

signal event(kind: String, at: Vector2, size: float)

const EDGE := 24.0

class Craft:
	var type := ""
	var kind: Dictionary
	var team := 1
	var brain: Brain                ## null when a person flies it
	# The controls
	var move := Vector2.ZERO        ## which way to go, up to length 1
	var turn := Vector2.ZERO        ## which way to face, or zero to follow the flight
	var trigger := true
	# How it is doing
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var aim := 0.0                  ## where the nose points: 0 is up the map, clockwise
	var bank := 0.0
	var hp := 1
	var safe := 0.0                 ## seconds left during which nothing can hurt it
	var cool := 0.0
	var muzzle := 0.0
	var flash := 0.0
	var lazy := 9.0                 ## seconds since the right thumb last turned the nose

class Shot:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var team := 0
	var by := ""
	var left := 0.0                 ## how much farther it can fly
	var gone := false

const NOSE_WAIT := 0.7     ## seconds after the right thumb lifts before the nose follows the flight again

var size := Vector2.ZERO
var start := Vector2.ZERO
var walls: Array[Rect2] = []       ## nothing flies, sees or shoots through these
var crafts: Array[Craft] = []
var robots: Array[Robot] = []
var shots: Array[Shot] = []
var repairs: Array[Vector2] = []
var wrecks: Array[Dictionary] = []
var you: Craft
var time := 0.0
var downed := 0                    ## enemy drones you shot down
var hits := 0                      ## hits you have taken
var won := false
var lost := false
var screen := Vector2(360, 780)    ## how much of the map is in sight, so that enemies arrive from outside it
var rng := RandomNumberGenerator.new()
var _wander: Dictionary
var _wander_wait := 9.0


## broken lists the robots that are already beaten, when you try again
func _init(map: Dictionary, broken: Array = [], random_seed := 0) -> void:
	if random_seed:
		rng.seed = random_seed
	size = Vector2(map.size, map.size)
	start = Vector2(map.start[0], map.start[1])
	_wander = map.wander
	for w: Array in map.walls:
		walls.append(Rect2(w[0], w[1], w[2], w[3]))
	for i: int in map.robots.size():
		var path: Array[Vector2] = []
		for p: Array in map.robots[i]:
			path.append(Vector2(p[0], p[1]))
		var r := Robot.new(path)
		if i in broken:
			r.hp = 0
			wrecks.append({"pos": r.pos, "ang": r.heading})
		robots.append(r)
	you = add_craft("kestrel", 1, start)
	you.safe = 2.0


static func load_map(file: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(file))


func add_craft(type: String, team: int, at: Vector2, brain: Brain = null) -> Craft:
	var c := Craft.new()
	c.type = type
	c.kind = Drones.KINDS[type]
	c.team = team
	c.brain = brain
	c.pos = at
	c.hp = c.kind.hp
	if brain:
		c.cool = 1.4
	crafts.append(c)
	return c


func step(dt: float) -> void:
	time += dt
	for c in crafts:
		if c.brain:
			c.brain.think(self, c, dt)
		_fly(c, dt)
	for r in robots:
		if r.hp > 0:
			r.step(self, dt)
	_step_shots(dt)
	_step_repairs()
	if not won and not lost:
		_send(dt)
	crafts = crafts.filter(func(c: Craft) -> bool: return c.hp > 0)
	shots = shots.filter(func(s: Shot) -> bool: return not s.gone)


# ---- Flying

## Top speed when flying at this angle from the nose: fastest ahead, slower sideways, slowest backward
static func top_speed(kind: Dictionary, off: float) -> float:
	var c := cos(off)
	return lerpf(kind.sideways, kind.ahead if c > 0.0 else kind.backward, c * c)


func _fly(c: Craft, dt: float) -> void:
	c.safe -= dt
	c.cool -= dt
	c.muzzle -= dt
	c.flash = maxf(0.0, c.flash - dt)
	var push := c.move.limit_length(1.0)
	c.lazy = 0.0 if c.turn != Vector2.ZERO else c.lazy + dt
	var want := c.aim
	if c.turn != Vector2.ZERO:
		want = c.turn.angle() + PI / 2.0
	elif push.length() > 0.2 and c.lazy > NOSE_WAIT:
		want = push.angle() + PI / 2.0
	c.aim = rotate_toward(c.aim, want, c.kind.turn * dt)
	var top := top_speed(c.kind, angle_difference(c.aim, push.angle() + PI / 2.0))
	c.vel = c.vel.move_toward(push * top, c.kind.push * dt)
	c.pos = clear_of(c.pos + c.vel * dt, 20.0)
	if not c.brain:
		c.pos = c.pos.clamp(Vector2(EDGE, EDGE), size - Vector2(EDGE, EDGE))
	c.bank += (clampf(c.vel.rotated(-c.aim).x / c.kind.sideways, -1.0, 1.0) - c.bank) * minf(1.0, dt * 8.0)
	if c.trigger and c.cool <= 0.0 and not won and enemy_near(c):
		c.cool = c.kind.reload
		c.muzzle = 0.05
		for side: float in c.kind.guns:
			shoot(c.pos + Vector2(side, -c.kind.nose).rotated(c.aim), c.aim, c.kind.bullet, c.team, c.type)
		event.emit("gun" if c == you else "shot", c.pos, 1.0)


## The nearest place to this one that is outside every wall
func clear_of(at: Vector2, r: float) -> Vector2:
	for w in walls:
		var wide := w.grow(r)
		if wide.has_point(at):
			var out := [at.x - wide.position.x, wide.end.x - at.x, at.y - wide.position.y, wide.end.y - at.y]
			match out.find(out.min()):
				0: at.x = wide.position.x
				1: at.x = wide.end.x
				2: at.y = wide.position.y
				3: at.y = wide.end.y
	return at


func can_see(a: Vector2, b: Vector2) -> bool:
	for w in walls:
		if w.has_point(a) or w.has_point(b):
			return false
		var p := [w.position, Vector2(w.end.x, w.position.y), w.end, Vector2(w.position.x, w.end.y)]
		for k in 4:
			if Geometry2D.segment_intersects_segment(a, b, p[k], p[(k + 1) % 4]) != null:
				return false
	return true


# ---- Fighting

func nearest_enemy(at: Vector2, team: int) -> Craft:
	var best: Craft = null
	for c in crafts:
		if c.team != team and c.hp > 0 and (best == null or c.pos.distance_squared_to(at) < best.pos.distance_squared_to(at)):
			best = c
	return best


## The guns fire on their own when an enemy is close enough
func enemy_near(c: Craft) -> bool:
	for o in crafts:
		if o.team != c.team and o.hp > 0 and o.pos.distance_to(c.pos) < c.kind.sight:
			return true
	for r in robots:
		if r.hp > 0 and r.team != c.team and r.pos.distance_to(c.pos) < c.kind.sight:
			return true
	return false


func shoot(from: Vector2, aim: float, speed: float, team: int, by: String) -> void:
	var s := Shot.new()
	s.pos = from
	s.vel = Vector2.UP.rotated(aim) * speed
	s.team = team
	s.by = by
	s.left = 470.0 if speed > 300.0 else 620.0
	shots.append(s)


func _step_shots(dt: float) -> void:
	for s in shots:
		s.pos += s.vel * dt
		s.left -= s.vel.length() * dt
		if s.left <= 0.0:
			s.gone = true
			continue
		for w in walls:
			if w.has_point(s.pos):
				s.gone = true
				event.emit("chip", s.pos, 1.0)
				break
		if s.gone:
			continue
		for c in crafts:
			# Your own drone is a little harder to hit than it looks, which feels fair
			if c.hp > 0 and c.team != s.team and c.pos.distance_to(s.pos) < (13.0 if c == you else c.kind.r + 3.0):
				s.gone = true
				_hurt(c, 1, s.pos)
				break
		if s.gone:
			continue
		for r in robots:
			if r.hp > 0 and r.team != s.team and r.pos.distance_to(s.pos) < Robot.RADIUS:
				s.gone = true
				var weak := r.from_behind(s.vel)
				event.emit("weak" if weak else "hit", s.pos, 1.0)
				_hurt_robot(r, 2 if weak else 1)
				break


func _hurt(c: Craft, n: int, at: Vector2) -> void:
	if c.safe > 0.0 or won:
		return
	c.hp -= n
	c.flash = 0.06
	if c == you:
		c.safe = 1.6
		hits += 1
		event.emit("hurt", c.pos, 1.0)
		if c.hp <= 0:
			lost = true
			event.emit("boom", c.pos, 1.9)
			event.emit("lost", c.pos, 1.0)
		return
	event.emit("hit", at, 1.0)
	if c.hp <= 0:
		downed += 1
		event.emit("boom", c.pos, 1.0)


func _hurt_robot(r: Robot, n: int) -> void:
	r.hp -= n
	r.flash = 0.05
	if not r.awake:
		wake(r)
	if r.hp > 0:
		return
	event.emit("boom", r.pos, 2.4)
	wrecks.append({"pos": r.pos, "ang": r.heading})
	if robots_left() == 0:
		won = true
		for c in crafts:
			if c != you:
				c.hp = 0
				event.emit("boom", c.pos, 1.0)
		for s in shots:
			s.gone = true
		event.emit("won", r.pos, 1.0)
	else:
		repairs.append(r.pos)


func robots_left() -> int:
	return robots.filter(func(r: Robot) -> bool: return r.hp > 0).size()


## Which robots are beaten, so that you can try again without them
func broken() -> Array:
	return range(robots.size()).filter(func(i: int) -> bool: return robots[i].hp <= 0)


func _step_repairs() -> void:
	for at in repairs.duplicate():
		if you.hp > 0 and at.distance_to(you.pos) < 38.0:
			repairs.erase(at)
			you.hp = you.kind.hp
			event.emit("repair", at, 1.0)


# ---- Enemy drones arriving

## A robot that is attacked calls two drones, and three for the last robot.
func wake(r: Robot) -> void:
	r.awake = true
	_group(3 if robots_left() == 1 else 2)


func _send(dt: float) -> void:
	_wander_wait -= dt
	if _wander_wait <= 0.0:
		_wander_wait = _wander.every
		if enemy_drones() < 2 + broken().size():
			_group(1 + mini(1, broken().size()))


func enemy_drones() -> int:
	return crafts.filter(func(c: Craft) -> bool: return c.team != you.team and c.hp > 0).size()


## They come from outside the screen, but from inside the map.
func _group(n: int) -> void:
	var out := screen.length() * 0.5 + 60.0
	var way := rng.randf() * TAU
	for i in 24:
		if Rect2(Vector2.ZERO, size).has_point(you.pos + Vector2.from_angle(way) * out):
			break
		way += TAU / 24.0
	for i in n:
		if enemy_drones() >= _wander.most:
			return
		var at := you.pos + Vector2.from_angle(way + (i - (n - 1) / 2.0) * 0.2) * (out + 30.0 * i)
		add_craft("stinger", 2, clear_of(at, 24.0), Brain.new(rng))
