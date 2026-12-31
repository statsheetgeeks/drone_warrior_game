extends RefCounted
## The rules of Lockdown: fly from room to room through a robot base, one screen at a time. Like world.gd, this
## never draws or reads the screen. mode.gd passes it what the thumbs do and draws it.
##
## Your drone flies like it does in the rest of the game: any way, with the same speeds, and it takes a moment to
## stop. The sentries walk and fire in eight directions. One touch of anything ends a drone.

signal event(kind: String, at: Vector2)

const CELL := 160.0
const COLS := 3
const ROWS := 5
const SIZE := Vector2(COLS, ROWS) * CELL
const THICK := 12.0            ## how thick the walls are
const DOOR := 120.0            ## how wide the four doors are
const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

const DRONES := 3              ## how many you start with
const EXTRA := 5000            ## another drone each time you score this much
const KILL := 100
const SWEEP := 25              ## for each sentry in the room, when none are left
const FLIGHT: Dictionary = Drones.KINDS.kestrel
const NOSE_WAIT := 0.35        ## seconds after you stop firing before the nose follows the flight again
const ON_TARGET := 0.3         ## how close to your thumb the nose must point before the guns fire
const YOUR_R := 11.0           ## smaller than it looks, which feels fair
const YOUR_SHOTS := 3          ## how many of your bullets can be in the air
const RELOAD := 0.22
const BULLET := 430.0
const SENTRY_R := 15.0
const WARDEN_R := 17.0
const READY := 1.1             ## seconds before the sentries wake up
const DOWN := 1.5              ## seconds between losing a drone and flying the next one

class Sentry:
	var pos := Vector2.ZERO
	var home := Vector2.ZERO
	var go := Vector2.ZERO     ## the way it walks, or zero while it stands
	var face := Vector2.DOWN
	var wait := 0.0            ## seconds until it thinks again
	var cool := 0.0
	var aiming := 0.0
	var walked := 0.0
	var dead := false

class Shot:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var by: Sentry             ## null for yours
	var gone := false

class Room:
	var at := Vector2i.ZERO    ## where it is in the base
	var number := 1            ## how many rooms you have entered, which sets how hard it is
	var from := Vector2i.DOWN  ## the side you came in by. That door is shut
	var walls: Array[Rect2] = []
	var gate := Rect2()        ## the shut door, which is also one of the walls
	var sentries: Array[Sentry] = []
	var total := 0

# The controls
var move := Vector2.ZERO       ## which way to fly, up to length 1
var fire := Vector2.ZERO       ## which way to shoot, or zero

var room: Room
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var aim := 0.0                 ## where the nose points: 0 is up, clockwise
var bank := 0.0
var shots: Array[Shot] = []
var drones := DRONES
var score := 0
var killed := 0
var time := 0.0                ## since you entered the room, or started again in it
var down := 0.0                ## seconds left until your next drone
var over := false
var warden := Vector2.ZERO
var warden_out := false
var rng := RandomNumberGenerator.new()
var _seed := 0
var _cool := 0.0
var _lazy := 9.0               ## seconds since you last fired


func _init(random_seed := 0) -> void:
	if random_seed:
		rng.seed = random_seed
	_seed = rng.randi()
	_enter(Vector2i.ZERO, Vector2i.DOWN, 1)


# ---- How hard each room is

static func count(n: int) -> int:
	return mini(9, 4 + n / 2)


static func pace(n: int) -> float:
	return minf(76.0, 27.0 + n * 3.5)


## How many bullets the sentries may have in the air together. In the first room they don't fire.
static func most_shots(n: int) -> int:
	return 0 if n == 1 else mini(6, 1 + n / 2)


static func bullet(n: int) -> float:
	return minf(290.0, 125.0 + n * 12.0)


## How often a sentry notices the wall in front of it
static func care(n: int) -> float:
	return minf(0.96, 0.82 + n * 0.015)


func warden_after() -> float:
	return maxf(10.0, 16.5 - room.number * 0.5)


## The fewer sentries are left, the faster it comes, but you can always outfly it.
func warden_speed() -> float:
	var gone := 1.0 - float(room.sentries.size()) / maxi(1, room.total)
	return minf(FLIGHT.sideways * 0.9, lerpf(66.0, 118.0, gone) + room.number * 2.0)


# ---- Rooms

func _enter(at: Vector2i, from: Vector2i, number: int) -> void:
	room = Room.new()
	room.at = at
	room.from = from
	room.number = number
	var dice := RandomNumberGenerator.new()   # the same place in the base always has the same walls
	dice.seed = hash([_seed, at])
	room.walls = _outside()
	for w in _inside(dice):
		room.walls.append(w)
	room.gate = door(from)
	room.walls.append(room.gate)
	_start()
	var cells: Array[Vector2] = []
	for x in COLS:
		for y in ROWS:
			var c := (Vector2(x, y) + Vector2(0.5, 0.5)) * CELL
			if c.distance_to(pos) > 190.0:
				cells.append(c)
	for i in mini(count(number), cells.size()):
		var s := Sentry.new()
		s.home = cells.pop_at(rng.randi() % cells.size()) + Vector2(rng.randf_range(-34, 34), rng.randf_range(-34, 34))
		s.pos = s.home
		s.cool = rng.randf_range(0.2, 1.4)
		room.sentries.append(s)
	room.total = room.sentries.size()


## Fly in through the shut door, with everything that is left of the room back in its place
func _start() -> void:
	pos = SIZE / 2.0 + Vector2(room.from) * (SIZE / 2.0 - Vector2(48, 48))
	vel = Vector2.ZERO
	aim = (-Vector2(room.from)).angle() + PI / 2.0
	bank = 0.0
	shots.clear()
	time = 0.0
	_cool = 0.0
	warden_out = false
	warden = SIZE / 2.0 + Vector2(room.from) * (SIZE / 2.0 + Vector2(30, 30))
	for s in room.sentries:
		s.pos = s.home
		s.go = Vector2.ZERO
		s.aiming = 0.0


static func door(side: Vector2i) -> Rect2:
	var middle := SIZE / 2.0 + Vector2(side) * SIZE / 2.0
	var wide := Vector2(THICK, DOOR) if side.x else Vector2(DOOR, THICK)
	return Rect2(middle - wide / 2.0, wide)


## The outer walls: each side in two halves, with a door between them
static func _outside() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for side in SIDES:
		var along := Vector2(absi(side.y), absi(side.x))
		var gap := door(side)
		var middle := gap.get_center()
		var long := (SIZE.dot(along) - DOOR) / 2.0 + THICK / 2.0
		for way: float in [-1.0, 1.0]:
			var c := middle + along * way * (DOOR + long) / 2.0
			var wide := along * long + (Vector2.ONE - along) * THICK
			out.append(Rect2(c - wide / 2.0, wide))
	return out


## One wall grows from each inner corner. A set of walls that shuts off a part of the room is thrown away.
static func _inside(dice: RandomNumberGenerator) -> Array[Rect2]:
	while true:
		var shut := {}
		var out: Array[Rect2] = []
		for x in range(1, COLS):
			for y in range(1, ROWS):
				var way := SIDES[dice.randi() % 4]
				var a := Vector2(x, y) * CELL
				var b := a + Vector2(way) * CELL
				var rect := Rect2(a, Vector2.ZERO).expand(b).grow(THICK / 2.0)
				if rect in out:
					continue
				out.append(rect)
				# The two cells on either side of this wall
				var mid := (Vector2(x, y) + Vector2(way) / 2.0)
				var off := Vector2(way.y, way.x).abs() / 2.0
				var one := Vector2i((mid - off).floor())
				var two := Vector2i((mid + off).floor())
				shut[[one, two]] = true
				shut[[two, one]] = true
		if reach(Vector2i.ZERO, shut).size() == COLS * ROWS:
			return out
	return []


## Every cell that can be reached from this one
static func reach(from: Vector2i, shut: Dictionary) -> Dictionary:
	var been := {from: true}
	var todo: Array[Vector2i] = [from]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for side in SIDES:
			var n := c + side
			if Rect2i(0, 0, COLS, ROWS).has_point(n) and not been.has(n) and not shut.has([c, n]):
				been[n] = true
				todo.append(n)
	return been


func touches(at: Vector2, r: float) -> bool:
	for w in room.walls:
		if at.distance_squared_to(at.clamp(w.position, w.end)) < r * r:
			return true
	return false


## Whether something this big can go straight from one place to another
func clear(a: Vector2, b: Vector2, r := 2.0) -> bool:
	var steps := ceili(a.distance_to(b) / 6.0)
	for i in range(1, steps + 1):
		if touches(a.lerp(b, float(i) / steps), r):
			return false
	return true


## The nearest of the eight directions
static func eight(v: Vector2) -> Vector2:
	if v == Vector2.ZERO:
		return v
	return Vector2.from_angle(snappedf(v.angle(), PI / 4.0)).snapped(Vector2(0.0001, 0.0001)).normalized()


# ---- Playing

func step(dt: float) -> void:
	if over:
		return
	if down > 0.0:
		_step_shots(dt)
		down -= dt
		if down <= 0.0:
			if drones == 0:
				over = true
				event.emit("over", pos)
			else:
				_start()
				event.emit("ready", pos)
		return
	time += dt
	_fly(dt)
	if down > 0.0 or _leave():
		return
	if time > READY:
		for s in room.sentries:
			_walk(s, dt)
	_crash()
	_step_shots(dt)
	_step_warden(dt)
	_clear_away()


## Which way the nose points
func ahead() -> Vector2:
	return Vector2.UP.rotated(aim)


func _fly(dt: float) -> void:
	_cool -= dt
	_lazy = 0.0 if fire != Vector2.ZERO else _lazy + dt
	var push := move.limit_length(1.0)
	var want := aim
	if fire != Vector2.ZERO:
		want = fire.angle() + PI / 2.0
	elif push.length() > 0.2 and _lazy > NOSE_WAIT:
		want = push.angle() + PI / 2.0
	aim = rotate_toward(aim, want, FLIGHT.turn * dt)
	vel = vel.move_toward(push * World.top_speed(FLIGHT, angle_difference(aim, push.angle() + PI / 2.0)), FLIGHT.push * dt)
	pos += vel * dt
	bank += (clampf(vel.rotated(-aim).x / FLIGHT.sideways, -1.0, 1.0) - bank) * minf(1.0, dt * 8.0)
	if fire != Vector2.ZERO and absf(angle_difference(aim, want)) < ON_TARGET:
		if _cool <= 0.0 and shots.filter(func(s: Shot) -> bool: return s.by == null).size() < YOUR_SHOTS:
			_cool = RELOAD
			_shoot(pos + ahead() * 20.0, ahead() * BULLET, null)
			event.emit("gun", pos)
	if touches(pos, YOUR_R):
		_lose()


## Going through a door leads to the next room, whether or not this one is clear.
func _leave() -> bool:
	for side in SIDES:
		if (pos - SIZE / 2.0).dot(Vector2(side)) > (SIZE / 2.0).dot(Vector2(side).abs()) + 6.0:
			var was := [pos, vel, aim]
			_enter(room.at + side, -side, room.number + 1)
			var along := Vector2(side.y, side.x).abs()   # you keep your speed, and your place in the doorway
			pos += (was[0] - SIZE / 2.0) * along
			vel = was[1]
			aim = was[2]
			event.emit("room", pos)
			return true
	return false


func _lose() -> void:
	if down > 0.0:
		return
	drones -= 1
	down = DOWN
	event.emit("lost", pos)


func _shoot(from: Vector2, vel: Vector2, by: Sentry) -> void:
	var s := Shot.new()
	s.pos = from
	s.vel = vel
	s.by = by
	shots.append(s)


## Sentries are strong but not clever: they walk straight at you, and sometimes straight into a wall.
func _walk(s: Sentry, dt: float) -> void:
	s.cool -= dt
	s.wait -= dt
	var to := pos - s.pos
	if s.aiming > 0.0:
		s.aiming -= dt
		if s.aiming <= 0.0:
			_shoot(s.pos + s.face * 22.0, s.face * bullet(room.number), s)
			s.cool = rng.randf_range(0.8, 1.8)
			event.emit("cannon", s.pos)
		return
	var way := eight(to)
	if s.cool <= 0.0 and absf(to.cross(way)) < 13.0 and _in_air() < most_shots(room.number) and clear(s.pos, pos):
		s.aiming = 0.32
		s.face = way
		return
	if s.wait <= 0.0:
		s.wait = rng.randf_range(0.4, 1.0)
		s.go = Vector2.ZERO
		if rng.randf() < 0.75:
			s.go = Vector2(signf(to.x) if absf(to.x) > 14.0 else 0.0, signf(to.y) if absf(to.y) > 14.0 else 0.0).normalized()
			if rng.randf() < care(room.number):
				s.go = _around(s)
	if s.go != Vector2.ZERO:
		s.face = s.go
		s.pos += s.go * pace(room.number) * dt
		s.walked += pace(room.number) * dt


## The way it wants to go, or only a part of it when a wall is there
func _around(s: Sentry) -> Vector2:
	var far := pace(room.number) * s.wait
	for way: Vector2 in [s.go, Vector2(signf(s.go.x), 0), Vector2(0, signf(s.go.y))]:
		if way != Vector2.ZERO and clear(s.pos, s.pos + way * far, SENTRY_R + 2.0):
			return way
	return Vector2.ZERO


func _in_air() -> int:
	return shots.filter(func(s: Shot) -> bool: return s.by != null).size() \
			+ room.sentries.filter(func(s: Sentry) -> bool: return s.aiming > 0.0).size()


## Anything that touches a wall, a sentry or you is gone.
func _crash() -> void:
	for s in room.sentries:
		if touches(s.pos, SENTRY_R):
			s.dead = true
		for o in room.sentries:
			if o != s and o.pos.distance_to(s.pos) < SENTRY_R * 2.0:
				s.dead = true
		if s.pos.distance_to(pos) < SENTRY_R + YOUR_R:
			s.dead = true
			_lose()


func _step_shots(dt: float) -> void:
	for s in shots:
		for part in 3:   # small steps, so that a fast bullet can't jump over anything
			s.pos += s.vel * dt / 3.0
			_check(s)
			if s.gone:
				break
	# Bullets that meet stop each other
	for a in shots:
		for b in shots:
			if a.by == null and b.by != null and not a.gone and not b.gone and a.pos.distance_to(b.pos) < 10.0:
				a.gone = true
				b.gone = true
				event.emit("chip", a.pos)
	shots = shots.filter(func(s: Shot) -> bool: return not s.gone)


func _check(s: Shot) -> void:
	if not Rect2(Vector2.ZERO, SIZE).grow(20.0).has_point(s.pos):
		s.gone = true
	elif touches(s.pos, 2.0):
		s.gone = true
		event.emit("chip", s.pos)
	elif s.by != null and down <= 0.0 and s.pos.distance_to(pos) < YOUR_R + 2.0:
		s.gone = true
		_lose()
	else:
		for o in room.sentries:   # they hit each other too
			if o != s.by and not o.dead and o.pos.distance_to(s.pos) < SENTRY_R + 4.0:
				o.dead = true
				s.gone = true
				return


## The warden comes for anyone who stays too long. It goes through walls, and nothing can stop it.
func _step_warden(dt: float) -> void:
	if time < warden_after():
		return
	if not warden_out:
		warden_out = true
		event.emit("warden", warden)
	warden = warden.move_toward(pos, warden_speed() * dt)
	for s in room.sentries:
		if s.pos.distance_to(warden) < WARDEN_R + SENTRY_R:
			s.dead = true
	if warden.distance_to(pos) < WARDEN_R + YOUR_R:
		_lose()


## Every sentry that is gone counts, however it happened. Tricking them is half the game.
func _clear_away() -> void:
	var left: Array[Sentry] = []
	for s in room.sentries:
		if s.dead:
			killed += 1
			_add(KILL)
			event.emit("boom", s.pos)
		else:
			left.append(s)
	var swept := left.is_empty() and not room.sentries.is_empty()
	room.sentries = left
	if swept:
		_add(SWEEP * room.total)
		event.emit("swept", pos)


func _add(n: int) -> void:
	if (score + n) / EXTRA > score / EXTRA:
		drones += 1
		event.emit("extra", pos)
	score += n
