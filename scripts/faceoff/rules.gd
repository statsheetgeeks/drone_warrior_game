extends RefCounted
## The rules of Face-off, the first version of Arena mode: two sides on one screen, two minutes, and the most hits
## wins. Like world.gd, this never draws or reads the screen. mode.gd passes it what the thumbs do and draws it.
##
## A drone shoots only where its nose points, and has one shell in the air at a time. A hit doesn't destroy
## anything: it scores a point and sends the other drone spinning.

signal event(kind: String, at: Vector2)

const CELL := 40.0
const COLS := 12
const ROWS := 20
const SIZE := Vector2(COLS, ROWS) * CELL

const TIME := 120.0
const READY := 1.5             ## seconds before each game starts
const R := 15.0                ## a drone's size, as a radius
const SHELL_R := 4.0
const SPEED := 125.0
const TURN := 4.6              ## radians per second
const PUSH := 620.0            ## how quickly it speeds up and stops
const SLOW := 0.4              ## a thumb this far out turns the drone without moving it
const SKY_SPEED := [100.0, 155.0]   ## in the sky nobody can stop
const SKY_TURN := 2.7
const RELOAD := 0.35           ## seconds after your last shell is gone
const SPIN := 1.15             ## seconds a hit drone spins
const SAFE := 0.9              ## seconds after that when it can't be hit
const SHOWN := 0.55            ## seconds a ghost can be seen after it fires, is hit or bumps into something

## The games. Each is the same fight with one rule changed:
##   sky      no walls, nobody can stop, and the edges lead to the other side
##   speed    how fast shells fly         life    seconds until one is spent
##   bounce   shells bounce off walls     bank    a shell counts only after a bounce
##   steer    a shell turns when you do   ghost   drones can't be seen until they fire or bump
##   wing     two drones fly in step on each side
const GAMES: Array[Dictionary] = [
	{"id": "straight", "name": "Straight shot", "about": "Shells fly straight and stop at walls. Line up, fire, and get out of the way.", "speed": 330.0, "life": 1.7},
	{"id": "steered", "name": "Steered shot", "about": "Your shell turns when you turn. Fly it around corners, but you're a still target while you do.", "speed": 225.0, "life": 2.8, "steer": true},
	{"id": "ricochet", "name": "Ricochet", "about": "Shells bounce off every wall. Hit your opponent from around a corner.", "speed": 330.0, "life": 3.0, "bounce": true},
	{"id": "bank", "name": "Bank shot", "about": "A shell only counts after it has bounced. It glows when it's live.", "speed": 330.0, "life": 3.2, "bounce": true, "bank": true},
	{"id": "ghosts", "name": "Ghosts", "about": "Nobody can be seen until they fire, get hit or bump into something. You see yourself faintly.", "speed": 330.0, "life": 1.7, "ghost": true},
	{"id": "dogfight", "name": "Dogfight", "about": "Open sky and nobody can stop. Fly off one edge and you come back on the other.", "speed": 330.0, "life": 1.25, "sky": true},
	{"id": "wingmen", "name": "Wingmen", "about": "Two against two in the open sky. Your wingman flies and fires in step with you.", "speed": 330.0, "life": 1.25, "sky": true, "wing": true},
]

## Each field is the top half. The other half is the same turned around, so both sides start equal.
const FIELDS := {
	"Open": [],
	"Blocks": [
		"............",
		"............",
		"............",
		"..##....##..",
		"..##....##..",
		"............",
		".....##.....",
		".....##.....",
		"............",
		"###........."],
	"Maze": [
		"............",
		"............",
		"............",
		"..###..###..",
		"..#......#..",
		"..#......#..",
		".....##.....",
		".....##.....",
		"##........##",
		"##........##"],
}
## Clouds are circles: x, y, radius. The other half is the same turned around.
const SKIES := {
	"Clear": [],
	"Clouds": [[95, 215, 46], [140, 235, 56], [190, 220, 44], [330, 335, 44], [375, 350, 54], [420, 330, 40]],
}

class Craft:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var ang := 0.0             ## where the nose points
	var want := Vector2.ZERO   ## the thumb: which way, and how hard
	var trigger := false
	var ships: Array[Vector2] = [Vector2.ZERO]   ## where each drone of this side is, from pos
	var shells: Array[Shell] = []
	var cool := 0.0
	var stir := 0.0            ## seconds left of spinning
	var safe := 0.0
	var spin := 0.0
	var seen := 0.0
	var touching := false
	var score := 0

class Shell:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var life := 0.0
	var bounces := 0
	var gone := false

var game: Dictionary
var field: String
var sky := false
var you := Craft.new()
var foe := Craft.new()
var left := TIME
var ready := READY
var over := false
var blocks: Array[Rect2] = []
var clouds: Array[Vector3] = []
var rng := RandomNumberGenerator.new()
var _cells := PackedByteArray()


func _init(game_id: String, field_name: String, random_seed := 0) -> void:
	if random_seed:
		rng.seed = random_seed
	for g in GAMES:
		if g.id == game_id:
			game = g
	sky = game.has("sky")
	field = field_name
	_cells.resize(COLS * ROWS)
	if sky:
		for c: Array in SKIES[field]:
			clouds.append(Vector3(c[0], c[1], c[2]))
			clouds.append(Vector3(SIZE.x - c[0], SIZE.y - c[1], c[2]))
	else:
		_lay(FIELDS[field])
	you.pos = Vector2(SIZE.x / 2.0, SIZE.y - 60.0)
	you.ang = -PI / 2.0
	foe.pos = Vector2(SIZE.x / 2.0, 60.0)
	foe.ang = PI / 2.0
	if sky:   # not nose to nose
		you.pos.x -= 110.0
		foe.pos.x += 110.0
	if game.has("wing"):
		you.ships = [Vector2(-32, 0), Vector2(32, 0)]
		foe.ships = [Vector2(-32, 0), Vector2(32, 0)]


static func fields(game_id: String) -> Array:
	for g in GAMES:
		if g.id == game_id and g.has("sky"):
			return SKIES.keys()
	return FIELDS.keys()


func _lay(half: Array) -> void:
	for y in half.size():
		var run := 0
		for x in COLS + 1:
			if x < COLS and half[y][x] == "#":
				_cells[y * COLS + x] = 1
				_cells[(ROWS - 1 - y) * COLS + COLS - 1 - x] = 1
				run += 1
			elif run:
				var rect := Rect2(Vector2(x - run, y) * CELL, Vector2(run, 1) * CELL)
				blocks.append(rect)
				blocks.append(Rect2(SIZE - rect.end, rect.size))
				run = 0


# ---- The field

func solid(x: int, y: int) -> bool:
	return x < 0 or y < 0 or x >= COLS or y >= ROWS or _cells[y * COLS + x] == 1


func wall(at: Vector2) -> bool:
	return solid(floori(at.x / CELL), floori(at.y / CELL))


## Whether something this big can go straight from one place to another
func clear(a: Vector2, b: Vector2, r := 0.0) -> bool:
	var side := (b - a).normalized().orthogonal() * r
	var steps := ceili(a.distance_to(b) / 8.0)
	for i in range(1, steps + 1):
		var at := a.lerp(b, float(i) / steps)
		if wall(at + side) or wall(at - side):
			return false
	return true


## The way from one place to another. In the sky, that may be over an edge.
func to(a: Vector2, b: Vector2) -> Vector2:
	var d := b - a
	if sky:
		d = Vector2(wrapf(d.x, -SIZE.x / 2.0, SIZE.x / 2.0), wrapf(d.y, -SIZE.y / 2.0, SIZE.y / 2.0))
	return d


func ship(c: Craft, i: int) -> Vector2:
	return _wrap(c.pos + c.ships[i])


func hidden(c: Craft, i := 0) -> bool:
	if game.has("ghost"):
		return c.seen <= 0.0 and c.stir <= 0.0
	var at := ship(c, i)
	return clouds.any(func(o: Vector3) -> bool: return Vector2(o.x, o.y).distance_to(at) < o.z)


func other(c: Craft) -> Craft:
	return foe if c == you else you


func _wrap(at: Vector2) -> Vector2:
	return at.posmodv(SIZE) if sky else at


# ---- Playing

func step(dt: float) -> void:
	if over:
		return
	if ready > 0.0:
		ready -= dt
		return
	for c: Craft in [you, foe]:
		_fly(c, dt)
	if not sky:
		_bump()
	for c: Craft in [you, foe]:
		_fire(c)
	for c: Craft in [you, foe]:
		_step_shells(c, dt)
	left = maxf(0.0, left - dt)
	if left == 0.0 and you.stir <= 0.0 and foe.stir <= 0.0:   # the last hit plays out
		over = true
		event.emit("over", you.pos)


func _fly(c: Craft, dt: float) -> void:
	c.cool -= dt
	c.seen -= dt
	c.safe -= dt
	if c.stir > 0.0:
		c.stir -= dt
		c.ang = wrapf(c.ang + c.spin * dt, -PI, PI)
		c.vel = c.vel.move_toward(Vector2.ZERO, 330.0 * dt)
		if c.stir <= 0.0:
			c.safe = SAFE
	else:
		var push := minf(1.0, c.want.length())
		var off := angle_difference(c.ang, c.want.angle()) if push > 0.05 else 0.0
		c.ang = wrapf(c.ang + clampf(off, -_turn() * dt, _turn() * dt), -PI, PI)
		if sky:
			var fast: float = lerpf(SKY_SPEED[0], SKY_SPEED[1], push)
			c.vel = Vector2.from_angle(c.ang) * move_toward(c.vel.length(), fast, 260.0 * dt)
		else:   # it flies nose first, so it has to come around before it gets going
			var gas := clampf((push - SLOW) / 0.4, 0.0, 1.0) * maxf(0.0, cos(off))
			c.vel = c.vel.move_toward(Vector2.from_angle(c.ang) * SPEED * gas, PUSH * dt)
	c.pos = _wrap(c.pos + c.vel * dt)
	if not sky:
		_keep_out(c)


func _turn() -> float:
	return SKY_TURN if sky else TURN


## Drones slide along walls. Touching one gives a ghost away.
func _keep_out(c: Craft) -> void:
	var from := c.pos
	c.pos = c.pos.clamp(Vector2(R, R), SIZE - Vector2(R, R))
	var cell := Vector2i((c.pos / CELL).floor())
	for x in range(cell.x - 1, cell.x + 2):
		for y in range(cell.y - 1, cell.y + 2):
			if x < 0 or y < 0 or x >= COLS or y >= ROWS or not solid(x, y):
				continue
			var near := c.pos.clamp(Vector2(x, y) * CELL, Vector2(x + 1, y + 1) * CELL)
			var gap := c.pos - near
			if gap.length() < R and gap != Vector2.ZERO:
				c.pos = near + gap.normalized() * R
	var push := c.pos - from
	var hit := push.length() > 0.01
	if hit:
		var way := push.normalized()
		var into := -c.vel.dot(way)
		if into > 0.0:
			c.vel += way * into
		if into > 45.0:
			c.seen = maxf(c.seen, SHOWN)
			if not c.touching:
				event.emit("bump", c.pos - way * R)
	c.touching = hit


## Two drones can't be in the same place on the ground. In the sky they pass over each other.
func _bump() -> void:
	var gap := foe.pos - you.pos
	if gap.length() >= R * 2.0:
		return
	var way := gap.normalized() if gap != Vector2.ZERO else Vector2.UP
	var push := way * (R * 2.0 - gap.length()) / 2.0
	you.pos -= push
	foe.pos += push
	for c: Craft in [you, foe]:
		c.seen = maxf(c.seen, SHOWN)
		_keep_out(c)


## Nobody can fire while the other side is spinning.
func can_fire(c: Craft) -> bool:
	return c.shells.is_empty() and c.cool <= 0.0 and you.stir <= 0.0 and foe.stir <= 0.0 and left > 0.0


func _fire(c: Craft) -> void:
	if not c.trigger or not can_fire(c):
		return
	for i in c.ships.size():
		c.shells.append(shell(ship(c, i), c.ang))
	c.seen = maxf(c.seen, SHOWN)
	event.emit("fire", c.pos)


func shell(from: Vector2, ang: float) -> Shell:
	var s := Shell.new()
	s.pos = from
	s.vel = Vector2.from_angle(ang) * game.speed
	s.life = game.life
	return s


func _step_shells(c: Craft, dt: float) -> void:
	if c.shells.is_empty():
		return
	var them := other(c)
	for s in c.shells:
		if game.has("steer") and c.stir <= 0.0:
			s.vel = Vector2.from_angle(c.ang) * game.speed
		var before := s.bounces
		advance(s, dt)
		if s.bounces > before:
			event.emit("bounce", s.pos)
		elif s.gone and s.life > 0.0:
			event.emit("chip", s.pos)
		if s.gone or not live(s) or them.stir > 0.0 or them.safe > 0.0:
			continue
		for i in them.ships.size():
			if to(s.pos, ship(them, i)).length() < R + SHELL_R:
				_hit(c, them, s, ship(them, i))
				return
	c.shells = c.shells.filter(func(s: Shell) -> bool: return not s.gone)
	if c.shells.is_empty():
		c.cool = RELOAD


func live(s: Shell) -> bool:
	return s.bounces > 0 or not game.has("bank")


## Move a shell on. The computer pilot uses this too, to see where a shot would go.
func advance(s: Shell, dt: float) -> void:
	s.life -= dt
	if s.life <= 0.0:
		s.gone = true
		return
	if sky:
		s.pos = _wrap(s.pos + s.vel * dt)
		return
	for axis in 2:   # one direction at a time, so it's clear which way to bounce
		var next := s.pos
		next[axis] += s.vel[axis] * dt
		if not wall(next):
			s.pos = next
		elif game.has("bounce"):
			s.vel[axis] = -s.vel[axis]
			s.bounces += 1
		else:
			s.gone = true
			return


func _hit(by: Craft, them: Craft, s: Shell, at: Vector2) -> void:
	by.score += 1
	them.stir = SPIN
	them.spin = (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(11.0, 15.0)
	them.vel = s.vel.normalized() * 330.0
	them.seen = SPIN + SHOWN
	for c: Craft in [you, foe]:
		c.shells.clear()
		c.cool = RELOAD
	event.emit("scored" if by == you else "struck", at)
