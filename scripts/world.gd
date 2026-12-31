class_name World extends RefCounted
## The rules of the game: flying, shooting, damage and winning. It never draws, plays sound or reads the
## screen. main.gd passes it what the thumbs do, view.gd draws it, and event tells them both what happened.
##
## Every drone is a Craft with a team, whoever flies it. Bullets hurt anyone on another team.
##
## A map with "duel" set is a head-to-head arena, and one World is one round in it. A duel has its own rules:
## each drone has health (its armor) and each bullet takes some (its power), drones can hide under cover, and a
## radar shows both sides where the other one is every few seconds.
##
## A map with "waves" as well is a level of the story. It fights by the rules of a duel, but enemies come in waves,
## robots patrol, and the boss comes last. With "boss2", a second boss joins when the first is at half health, or comes at the same time from the other side if the level says "together". A level with a "base" is a siege: siege.gd has its rules. What each kind of enemy is like is in troops.gd.

signal event(kind: String, at: Vector2, size: float)

const EDGE := 24.0
const CLOSE := 105.0       ## a hidden drone is still seen from this near
const LOUD := 1.3          ## seconds a hidden drone can be seen after it fires
const RADAR := 5.0         ## seconds between radar sweeps in a duel
const LOCK := 45.0         ## after this long, a duel has nowhere left to hide
const GATE_WARN := 1.0     ## seconds a gate blinks before it shuts
const SMALL := 2           ## how many of the smallest robots may attack at once, besides the others
const LULL := 1.6          ## seconds between a wave that is beaten and the next one
const REPAIR := 45         ## health that a repair gives back in a level
const MINE_REACH := 46.0   ## how close you can get to a mine
const REVIVE_SAFE := 3.0   ## seconds after a revive during which nothing can hurt you
const MINE_ARM := 0.9      ## seconds before a new mine works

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
	# Only in duels
	var charge := 0.0               ## how long it has been taking aim, for guns that need it
	var burst := 0                  ## shots left in this burst
	var covered := false            ## it is under trees, steam or dust
	var loud := 0.0                 ## seconds left during which cover doesn't hide it
	var known := Vector2.ZERO       ## where it last saw its enemy, or the radar did
	var known_age := 99.0
	# Only in levels
	var full := 1                   ## its health when it is whole
	var seen := Vector2.ZERO        ## where you or your radar last saw it
	var seen_age := 99.0
	var plate := false              ## its front plate stopped the last bullet, so the next one gets through
	var mending: Craft = null       ## the drone it is repairing
	var fired := 0                  ## how many times it has fired
	var shield := 0.0               ## seconds left during which a Boa protects it
	var rush := false               ## it is flying into you on purpose
	var wants := false              ## it would like a turn to attack
	var attacking := false          ## it has one
	var last_turn := -99.0          ## when its last turn ended

## A shot that flies over the walls and bursts where it lands
class Lob:
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var age := 0.0
	var flight := 1.0
	var r := 0.0
	var power := 0

class Mine:
	var pos := Vector2.ZERO
	var age := 0.0
	var hp := 3
	var power := 0

class Shot:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var team := 0
	var by := ""
	var left := 0.0                 ## how much farther it can fly
	var gone := false
	var power := 1

## Something solid. Bullets can break it if it has hp, and a gate opens and shuts.
class Block:
	var rect := Rect2()
	var look := ""
	var hp := 0                     ## 0 can't be broken
	var full := 0
	var flash := 0.0
	var gate := []                  ## [seconds open, seconds shut, where in that cycle it starts]
	var shut := true
	var warn := false
	var strong := false             ## part of a base: only your bullets hurt it, and nothing sees or walks through it
	var locked := false             ## the turrets of the base still protect it

## A place to hide: a circle that may drift along a loop.
class Cover:
	var pos := Vector2.ZERO
	var r := 0.0
	var look := ""
	var path: Array[Vector2] = []
	var pace := 0.0

const NOSE_WAIT := 0.7     ## seconds after the right thumb lifts before the nose follows the flight again

var size := Vector2.ZERO
var start := Vector2.ZERO
var walls: Array[Rect2] = []       ## nothing flies, sees or shoots through these
var blocks: Array[Block] = []      ## what each wall is, in the same order
var gates: Array[Block] = []
var covers: Array[Cover] = []
var duel := false
var exposed := false               ## the round has gone on so long that cover stops working
var layout := 0                    ## goes up when a wall breaks or a gate moves, so that pilots find new ways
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
var level := false                 ## this is a level of the story
var waves: Array = []              ## who comes in each wave: {type: how many}
var wave := 0                      ## how many waves have come
var doors: Array[Vector2] = []     ## where enemies come in
var mines: Array[Mine] = []
var lobs: Array[Lob] = []
var boss: Object                   ## the first one, once it has come: a Craft or a Robot
var bosses: Array = []             ## every boss that has come: drones, and the walker
var _navs := {}                    ## the same for robots, by how much room they need
var nav: Nav                       ## one map of the ways around the walls, shared by every pilot in a level
var attackers := 2                 ## how many enemies may attack at the same time
var roles := false                 ## attackers work together: one in front, the next from the side
var pace := 1.0                    ## how often enemies attack: 2 is twice as often
var harder := 1.0                  ## how much more health enemies have, and how much faster they fire (story.gd)
var _turn_wait := 0.0              ## seconds until the next turn can start
var _light_wait := 0.0             ## the same for the smallest robots
var siege: Siege                   ## the base in the last level, or null
var _info: Dictionary
var _coming: Array = []            ## enemies on their way in: [type, where, seconds left]
var _lull := 0.0
var _lock_at := LOCK
var _called := false               ## the boss has called for help, or for the other boss
var _gift := false                 ## the first of two bosses to fall has left its repair
var _last := Vector2.ZERO          ## where the last enemy went down
var _wander: Dictionary
var _wander_wait := 9.0


## broken lists the robots that are already beaten, when you try again
func _init(map: Dictionary, broken: Array = [], random_seed := 0) -> void:
	if random_seed:
		rng.seed = random_seed
	duel = map.get("duel", false)
	level = map.has("waves")
	_info = map
	size = Vector2(map.size[0], map.size[1]) if map.size is Array else Vector2(map.size, map.size)
	start = Vector2(map.start[0], map.start[1])
	harder = map.get("harder", 1.0)
	_wander = map.get("wander", {})
	for w: Array in map.get("walls", []):
		_add_block(Rect2(w[0], w[1], w[2], w[3]))
	for b: Dictionary in map.get("blocks", []):
		var rect := Rect2(b.at[0], b.at[1], b.at[2], b.at[3])
		_add_block(rect, b)
		var other := Rect2(size - rect.end, rect.size)   # the other half of an arena is this half turned around
		if not level and not other.is_equal_approx(rect):
			_add_block(other, b)
	for c: Dictionary in map.get("covers", []):
		_add_cover(c, false)
		if not level and not Vector2(c.at[0], c.at[1]).is_equal_approx(size / 2.0):
			_add_cover(c, true)
	_step_gates(0.0)
	var routes: Array = map.get("robots", [])
	for i: int in routes.size():
		var path: Array[Vector2] = []
		for p: Array in (routes[i].route if level else routes[i]):
			path.append(Vector2(p[0], p[1]))
		var r := Robot.new(path, robot_kind(routes[i].kind) if level else {})
		if i in broken:
			r.hp = 0
			wrecks.append({"pos": r.pos, "ang": r.heading})
		robots.append(r)
	you = add_craft("kestrel", 1, start)
	you.safe = 0.0 if duel else 2.0
	if level:
		you.safe = 1.0
		nav = Nav.new()
		for d: Array in map.doors:
			doors.append(Vector2(d[0], d[1]))
		waves = map.waves
		attackers = map.get("attackers", 2)
		roles = map.get("roles", false)
		pace = map.get("pace", 1.0) * Troops.hurry(harder)
		if map.has("base"):
			siege = Siege.new(self, map.base)


func _add_block(rect: Rect2, info := {}) -> void:
	var b := Block.new()
	b.rect = rect
	b.look = info.get("look", "")
	b.hp = info.get("hp", 0)
	b.full = b.hp
	b.gate = info.get("gate", [])
	b.strong = info.get("strong", false)
	b.locked = b.strong
	if b.gate.is_empty():
		walls.append(rect)
		blocks.append(b)
	else:
		b.shut = false
		gates.append(b)


func _add_cover(info: Dictionary, turned: bool) -> void:
	var place := func(p: Array) -> Vector2: return size - Vector2(p[0], p[1]) if turned else Vector2(p[0], p[1])
	var c := Cover.new()
	c.pos = place.call(info.at)
	c.r = info.r
	c.look = info.look
	c.pace = info.get("pace", 0.0)
	for p: Array in info.get("path", []):
		c.path.append(place.call(p))
	covers.append(c)


static func load_map(file: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(file))


## what is its numbers, if they aren't the usual ones
func add_craft(type: String, team: int, at: Vector2, brain: Brain = null, what := {}) -> Craft:
	var c := Craft.new()
	c.type = type
	c.kind = what if not what.is_empty() else Troops.kind(type, harder) if level and team != 1 else Drones.KINDS[type]
	c.team = team
	c.brain = brain
	c.pos = at
	c.hp = c.kind.armor if duel else c.kind.hp
	c.full = c.hp
	if brain:
		c.cool = 1.4
	crafts.append(c)
	return c


## The numbers of a robot in this level
func robot_kind(type: String) -> Dictionary:
	return Troops.robot(type, harder)


## A robot as your opponent in a head-to-head battle
func add_rival_robot(what: Dictionary, at: Vector2) -> Robot:
	var path: Array[Vector2] = [at, Vector2(at.x, size.y - at.y)]
	var r: Robot
	if what.has("attacks"):
		r = Machine.new(path, what)
		r.hunts = false
	else:
		r = Walker.new(path, what)
	robots.append(r)
	bosses.append(r)
	boss = r
	return r


func step(dt: float) -> void:
	time += dt
	if duel:
		_step_gates(dt)
		_step_covers(dt)
		_step_radar(dt)
	if level or not bosses.is_empty():
		_step_turns(dt)
	for c in crafts:
		if c.brain:
			c.brain.think(self, c, dt)
		_fly(c, dt)
	for r in robots:
		if r.hp > 0 and not (duel and (won or lost)):
			r.step(self, dt)
	_step_shots(dt)
	_step_repairs()
	if level and not won and not lost:
		_step_mines(dt)
		_step_lobs(dt)
		_step_waves(dt)
	elif not bosses.is_empty() and not won and not lost:
		_step_lobs(dt)
		_step_coming(dt)
	if not won and not lost and not duel:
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
	if duel or not c.brain:
		c.pos = c.pos.clamp(Vector2(EDGE, EDGE), size - Vector2(EDGE, EDGE))
	c.bank += (clampf(c.vel.rotated(-c.aim).x / c.kind.sideways, -1.0, 1.0) - c.bank) * minf(1.0, dt * 8.0)
	if duel:
		_guns(c, dt)
	elif c.trigger and c.cool <= 0.0 and not won and enemy_near(c):
		c.cool = c.kind.reload
		c.muzzle = 0.05
		for side: float in c.kind.guns:
			shoot(c.pos + Vector2(side, -c.kind.nose).rotated(c.aim), c.aim, c.kind.bullet, c.team, c.type)
		event.emit("gun" if c == you else "shot", c.pos, 1.0)


## The nearest place to this one that is outside every wall. Where walls meet, stepping out of one can lead
## into the next, so it looks again.
func clear_of(at: Vector2, r: float) -> Vector2:
	for again in 3:
		var out := _out_of_walls(at, r)
		if out == at:
			break
		at = out
	return at


func _out_of_walls(at: Vector2, r: float) -> Vector2:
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


func shoot(from: Vector2, aim: float, speed: float, team: int, by: String, power := 1, reach := 0.0) -> void:
	var s := Shot.new()
	s.pos = from
	s.vel = Vector2.UP.rotated(aim) * speed
	s.team = team
	s.by = by
	s.power = power
	s.left = reach if reach > 0.0 else 470.0 if speed > 300.0 else 620.0
	shots.append(s)


func _step_shots(dt: float) -> void:
	for s in shots:
		s.pos += s.vel * dt
		s.left -= s.vel.length() * dt
		if s.left <= 0.0:
			s.gone = true
			continue
		for i in walls.size():
			if walls[i].has_point(s.pos):
				s.gone = true
				event.emit("chip", s.pos, 1.0)
				if blocks[i].hp > 0 and (not blocks[i].strong or s.team == you.team):
					_hurt_block(i, s.power)
				break
		if s.gone:
			continue
		for c in crafts:
			# Your own drone is a little harder to hit than it looks, which feels fair
			if c.hp > 0 and c.team != s.team and c.pos.distance_to(s.pos) < (13.0 if c == you else c.kind.r + 3.0):
				s.gone = true
				if c.shield > 0.0 or _plated(c, s):
					event.emit("chip", s.pos, 1.0)
					break
				_hurt(c, s.power, s.pos)
				break
		if s.gone:
			continue
		for r in robots:
			if r.hp > 0 and r.team != s.team and r.pos.distance_to(s.pos) < r.radius:
				s.gone = true
				if r.stops(s.vel):
					event.emit("chip", s.pos, 1.0)
					break
				var weak := r.from_behind(s.vel)
				event.emit("weak" if weak else "hit", s.pos, 1.0)
				_hurt_robot(r, (2 if weak else 1) * s.power)
				break
		if s.gone or s.team != you.team:
			continue
		for m in mines:
			if m.pos.distance_to(s.pos) < 13.0:
				s.gone = true
				m.hp -= s.power
				event.emit("hit", s.pos, 1.0)
				if m.hp <= 0:
					mines.erase(m)
					event.emit("boom", m.pos, 0.8)
				break


func _hurt(c: Craft, n: int, at: Vector2) -> void:
	if c.safe > 0.0 or won or (duel and lost):
		return
	c.hp -= n
	c.flash = 0.06
	if c == you:
		if not duel:
			c.safe = 1.6
		hits += 1
		event.emit("hurt", c.pos, clampf(n / 20.0, 0.25, 1.0) if duel else 1.0)
		if c.hp <= 0:
			lost = true
			event.emit("boom", c.pos, 1.9)
			event.emit("lost", c.pos, 1.0)
		return
	event.emit("hit", at, 1.0)
	if c.hp <= 0:
		downed += 1
		event.emit("boom", c.pos, 1.0 if level and c not in bosses else 1.9 if duel else 1.0)
		_last = c.pos
		if c in bosses:
			_boss_fell(c.pos)
		if duel and not level:
			won = true
	elif level and c == boss and not _called and c.hp * 2 <= c.full:
		_call()


## The boss is at half its health. Its helpers come, and so does the other boss if there is one.
func _call() -> void:
	_called = true
	if _info.has("calls"):
		_bring(_info.calls)
		event.emit("calls", boss.pos, 1.0)
	if _info.has("boss2"):
		_bring({_info.boss2: 1})


## The first of two bosses to fall leaves a repair, for the fight with the other one.
func _boss_fell(at: Vector2) -> void:
	if not _info.has("boss2"):
		return
	if not _called:
		_call()
	if not _gift:
		_gift = true
		_drop_repair(at)


func _hurt_robot(r: Robot, n: int) -> void:
	r.hp -= n
	r.flash = 0.05
	if not r.awake:
		wake(r)
	if r.hp > 0:
		if level and r == boss and not _called and r.hp * 2 <= r.full:
			_call()
		return
	var hunter := is_hunter(r)
	event.emit("boom", r.pos, r.radius / 16.0 if hunter else 2.4)
	wrecks.append({"pos": r.pos, "ang": r.heading, "size": r.radius / 34.0 if hunter else r.size})
	if level:
		_last = r.pos
		downed += 1
		if hunter:
			end_robot_turn(r)
			if r is Walker and _info.get("together", false):   # the biggest of the last armies
				_drop_repair(r.pos)
			return
		if r in bosses:
			_boss_fell(r.pos)
		else:
			_drop_repair(r.pos)
		return
	if duel:
		if not hunter:
			_beat_robot()
		return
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


## Your opponent in a head-to-head battle is down, and so is everything that it built.
func _beat_robot() -> void:
	won = true
	downed += 1
	lobs.clear()
	for s in shots:
		s.gone = true
	for r in robots:
		if r.hp > 0:
			r.hp = 0
			event.emit("boom", r.pos, r.radius / 16.0)


## A robot that came in a wave, unlike the ones that patrol and the bosses
func is_hunter(r: Robot) -> bool:
	return (r is Machine or r is Walker) and r not in bosses


func hunters_left() -> int:
	return robots.filter(func(r: Robot) -> bool: return r.hp > 0 and is_hunter(r)).size()


func robots_left() -> int:
	return robots.filter(func(r: Robot) -> bool: return r.hp > 0).size()


## Which robots are beaten, so that you can try again without them
func broken() -> Array:
	return range(robots.size()).filter(func(i: int) -> bool: return robots[i].hp <= 0)


func _step_repairs() -> void:
	for at in repairs.duplicate():
		if you.hp > 0 and at.distance_to(you.pos) < 38.0:
			if level and you.hp == you.full:   # it stays there until you need it
				continue
			repairs.erase(at)
			you.hp = mini(you.full, you.hp + REPAIR) if level else you.kind.hp
			event.emit("repair", at, 1.0)


# ---- Enemy drones arriving

## A robot that is attacked calls two drones, and three for the last robot.
func wake(r: Robot) -> void:
	r.awake = true
	if level:
		return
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


# ---- Duels

## A gun can take aim first (charge), fire several times in a row (burst) and spread its bullets (fan).
func _guns(c: Craft, dt: float) -> void:
	c.loud -= dt
	var kind := c.kind
	var ready := c.trigger and c.cool <= 0.0 and not won and not lost and enemy_in_sight(c)
	# Your guns fire on their own, so under cover they wait for the right thumb. Otherwise you could never hide.
	if not c.brain and c.covered and not exposed and c.turn == Vector2.ZERO:
		ready = false
	if kind.has("charge"):
		if c.charge > 0.0 or ready:
			if c.charge == 0.0:
				event.emit("aim", c.pos, 1.0)
			c.charge += dt
			if c.charge < kind.charge:
				return
			c.charge = 0.0
			_fire(c)
			c.cool = kind.reload
		return
	if c.burst > 0:
		if c.cool <= 0.0:
			c.burst -= 1
			_fire(c)
			c.cool = kind.gap if c.burst else kind.reload
	elif ready:
		_fire(c)
		c.burst = kind.get("burst", 1) - 1
		c.cool = kind.gap if c.burst else kind.reload


func _fire(c: Craft) -> void:
	c.muzzle = 0.05
	c.loud = LOUD
	c.fired += 1
	for side: float in c.kind.guns:
		for fan: float in c.kind.get("fan", [0.0]):
			shoot(c.pos + Vector2(side, -c.kind.nose).rotated(c.aim), c.aim + fan, c.kind.bullet, c.team, c.type, c.kind.power, c.kind.get("reach", 0.0))
	event.emit("gun" if c == you else c.kind.get("noise", "gun"), c.pos, 1.0)


func enemy_in_sight(c: Craft) -> bool:
	for o in crafts:
		if o.team != c.team and o.pos.distance_to(c.pos) < c.kind.sight and spots(c, o):
			return true
	for r in robots:
		if r.hp > 0 and r.team != c.team and r.pos.distance_to(c.pos) < c.kind.sight and spots_robot(c, r):
			return true
	if c == you:   # your guns also fire at a mine, when you point at it
		for m in mines:
			var to := m.pos - c.pos
			if to.length() < 260.0 and absf(angle_difference(c.aim, to.angle() + PI / 2.0)) < 0.2 and open_line(c.pos, m.pos):
				return true
		if siege and siege.aimed_at(self, c):
			return true
	return false


## Whether one drone can see another. Fences and cars are low enough to see over.
func spots(c: Craft, o: Craft) -> bool:
	if o.hp <= 0 or (hidden(o) and c.pos.distance_to(o.pos) > CLOSE):
		return false
	return open_line(c.pos, o.pos)


func spots_robot(c: Craft, r: Robot) -> bool:
	return (not robot_hidden(r) or c.pos.distance_to(r.pos) < CLOSE + r.radius) and open_line(c.pos, r.pos)


## Some robots know how to stand under a tree.
func robot_hidden(r: Robot) -> bool:
	return r.kind.get("hides", false) and r.loud <= 0.0 and not exposed and in_cover(r.pos)


func hidden(c: Craft) -> bool:
	return c.covered and c.loud <= 0.0 and not exposed


func open_line(a: Vector2, b: Vector2, low_too := false) -> bool:
	var around := Rect2(a, Vector2.ZERO).expand(b).grow(1.0)
	for i in walls.size():
		var w := walls[i]
		if (blocks[i].hp > 0 and not low_too and not blocks[i].strong) or not around.intersects(w):
			continue
		if w.has_point(a) or w.has_point(b):
			return false
		if Geometry2D.segment_intersects_segment(a, b, w.position, w.end) != null \
				or Geometry2D.segment_intersects_segment(a, b, Vector2(w.end.x, w.position.y), Vector2(w.position.x, w.end.y)) != null:
			return false
	return true


func in_cover(at: Vector2) -> bool:
	return covers.any(func(v: Cover) -> bool: return v.pos.distance_to(at) < v.r)


## You were shot down, and get to go on from the same place: whole again, and safe for a moment.
func revive() -> void:
	lost = false
	you.hp = you.full
	you.safe = REVIVE_SAFE
	you.vel = Vector2.ZERO
	you.move = Vector2.ZERO
	you.turn = Vector2.ZERO
	if you not in crafts:
		crafts.push_front(you)
	shots = shots.filter(func(s: Shot) -> bool: return s.team == you.team)
	lobs.clear()
	mines = mines.filter(func(m: Mine) -> bool: return m.pos.distance_to(you.pos) > MINE_REACH * 2.0)
	event.emit("repair", you.pos, 1.0)


func _hurt_block(i: int, n: int) -> void:
	var b := blocks[i]
	if b.locked:
		return
	b.hp -= n
	b.flash = 0.06
	if b.hp <= 0:
		blocks.remove_at(i)
		walls.remove_at(i)
		layout += 1
		event.emit("smash", b.rect.get_center(), clampf(b.rect.size.length() / 80.0, 0.6, 1.4))


func _step_gates(dt: float) -> void:
	for b in blocks:
		b.flash = maxf(0.0, b.flash - dt)
	for g in gates:
		var at := fmod(time + g.gate[2], g.gate[0] + g.gate[1])
		var shut: bool = at >= g.gate[0]
		g.warn = not shut and at > g.gate[0] - GATE_WARN
		if shut == g.shut:
			continue
		g.shut = shut
		layout += 1
		if shut:
			walls.append(g.rect)
			blocks.append(g)
		else:
			var i := blocks.find(g)
			walls.remove_at(i)
			blocks.remove_at(i)
		event.emit("gate", g.rect.get_center(), 1.0)


func _step_covers(dt: float) -> void:
	for v in covers:
		if v.path.is_empty():
			continue
		v.pos = v.pos.move_toward(v.path[0], v.pace * dt)
		if v.pos == v.path[0]:
			v.path.append(v.path.pop_front())
	for c in crafts:
		c.covered = in_cover(c.pos)


## You always know where an enemy in plain sight is. The radar finds the others now and then, unless they hide.
func _step_radar(dt: float) -> void:
	if time >= _lock_at and not exposed:
		exposed = true
		event.emit("lock", you.pos, 1.0)
	var every := 1.0 if exposed else RADAR
	var sweep := fmod(time, every) < dt
	for c in crafts:
		c.known_age += dt
		if c == you and not level and not bosses.is_empty():   # a robot is too big to hide
			if sweep or spots_robot(you, boss):
				c.known = boss.pos
				c.known_age = 0.0
			continue
		var foe := nearest_enemy(c.pos, c.team)
		if foe and ((sweep and not hidden(foe)) or spots(c, foe)):
			c.known = foe.pos
			c.known_age = 0.0
		if level and c != you:
			c.seen_age += dt
			if (sweep and not hidden(c)) or spots(you, c):
				c.seen = c.pos
				c.seen_age = 0.0


# ---- Levels of the story

## An armored front stops every other bullet that hits it.
func _plated(c: Craft, s: Shot) -> bool:
	if not c.kind.has("plate") or s.vel.normalized().dot(Vector2.UP.rotated(c.aim)) > -0.5:
		return false
	c.plate = not c.plate
	return c.plate


## Who attacks next: the one that has waited longest. A robot that has you in its sights counts as an attacker too.
func _step_turns(dt: float) -> void:
	_turn_wait -= dt
	_light_wait -= dt
	if _turn_wait > 0.0:
		return
	var busy := robots.filter(func(r: Robot) -> bool: return r.hp > 0 and r.busy).size()
	if attackers_now() >= maxi(1, _at_once(attackers) - busy):
		return
	var next: Craft = null
	for c in crafts:
		if c.wants and not c.attacking and c.hp > 0 and (next == null or c.last_turn < next.last_turn):
			next = c
	if next:
		next.attacking = true
		_turn_wait = 0.6 / pace


## How many may attack at the same time. More enemies would only wait longer for their turns, so a harder level
## gives more turns as well. Half a turn more means one more, half of the time.
func _at_once(n: int) -> int:
	var many := n * harder
	return int(many) + int(fmod(time, 8.0) < 8.0 * (many - int(many)))


func attackers_now() -> int:
	return crafts.filter(func(c: Craft) -> bool: return c.attacking and c.hp > 0).size()


func end_turn(c: Craft) -> void:
	if c.attacking:
		c.attacking = false
		c.last_turn = time
		_turn_wait = 0.5 / pace


## A robot in a wave asks before it attacks, so that robots and drones share the same turns. The smallest ones have
## turns of their own.
func may_attack(r: Machine) -> bool:
	if r.attacking:
		return true
	var light: bool = r.kind.has("light")
	var on := robots.filter(func(o: Robot) -> bool: return o.hp > 0 and o.busy and o.kind.has("light") == light).size()
	if light:
		if on >= _at_once(SMALL) or _light_wait > 0.0:
			return false
	elif on + attackers_now() >= _at_once(attackers) or _turn_wait > 0.0:
		return false
	for o in robots:   # the one that has waited longest goes first
		if o is Machine and o != r and o.hp > 0 and is_hunter(o) and o.wants and not o.attacking and o.kind.has("light") == light and o.last_turn < r.last_turn:
			return false
	r.attacking = true
	if light:
		_light_wait = 0.4 / pace
	else:
		_turn_wait = 0.6 / pace
	return true


## Two robot bosses never start to attack while the other one is at it. Building doesn't count.
func boss_may_attack(r: Machine) -> bool:
	for o: Object in bosses:
		if o != r and o.hp > 0 and (o is Machine and o.act not in ["", "build"] or o is Machine and time - o.last_turn < 0.5):
			return false
	return true


func end_robot_turn(r: Robot) -> void:
	if r is Machine and r.attacking:
		r.attacking = false
		r.last_turn = time
		if not r.kind.has("light"):
			_turn_wait = 0.5 / pace


## The ways around the walls for robots of this size
func nav_for(room: float, tramples: bool) -> Nav:
	var key := "%d %s" % [room, tramples]
	if not _navs.has(key):
		_navs[key] = Nav.new()
		_navs[key].room = room
		_navs[key].tramples = tramples
		_navs[key].exact = not level        # the story was balanced without it
	_navs[key].update(self)
	return _navs[key]


## How far something can fly this way before it meets a wall
func clear_run(from: Vector2, on: Vector2, most: float) -> float:
	var best := most
	for w in walls:
		if w.has_point(from):
			return 0.0
		var p := [w.position, Vector2(w.end.x, w.position.y), w.end, Vector2(w.position.x, w.end.y)]
		for k in 4:
			var at: Variant = Geometry2D.segment_intersects_segment(from, from + on * most, p[k], p[(k + 1) % 4])
			if at != null:
				best = minf(best, from.distance_to(at))
	return best


## Enemy drones that attack, unlike the ones that only support
func fighters_left() -> int:
	return crafts.filter(func(c: Craft) -> bool: return c.team != you.team and c.hp > 0 and not Troops.supports(c.type)).size()


## A Mender that a hurt drone can run to
func medic_for(c: Craft) -> Craft:
	for o in crafts:
		if o != c and o.team == c.team and o.hp > 0 and o.kind.has("mend"):
			return o
	return null


## The next wave comes when nobody is left of the one before. The boss also waits until the robots are beaten.
func _step_waves(dt: float) -> void:
	_step_coming(dt)
	if siege:
		siege.step(self, dt)
		return
	if not _coming.is_empty() or enemy_drones() > 0 or hunters_left() > 0:
		_lull = LULL
		return
	var total := waves.size() + int(_info.has("boss"))
	if wave == total:
		if robots_left() == 0:
			_win()
		return
	if wave == waves.size() and robots_left() > 0:
		return
	if wave > 0 and _lull == LULL:
		_drop_repair(_last)
	_lull -= dt
	if _lull > 0.0:
		return
	wave += 1
	exposed = false
	_lock_at = time + LOCK
	if wave <= waves.size():
		_bring(waves[wave - 1])
		event.emit("wave", you.pos, 1.0)
	else:
		_bring(_info.get("boss_with", {}))
		if _info.get("together", false):
			var ends := _far_ends()
			bring_both(ends[0], ends[1])
		else:
			_arrive(_info.boss, _ways_in()[0])


## Both bosses at once
func bring_both(a: Vector2, b: Vector2) -> void:
	_called = true             # nobody is left to call
	_arrive(_info.boss, a)
	_arrive(_info.boss2, b)


## The two doors that are farthest from each other, but neither of them right next to you
func _far_ends() -> Array[Vector2]:
	var best: Array[Vector2] = []
	var most := -1.0
	for a in doors:
		for b in doors:
			var apart := a.distance_to(b) - (0.0 if minf(a.distance_to(you.pos), b.distance_to(you.pos)) > 330.0 else 5000.0) + 10000.0
			if a != b and apart > most:
				most = apart
				best = [a, b]
	return best


func _step_coming(dt: float) -> void:
	for a: Array in _coming.duplicate():
		a[2] -= dt
		if a[2] <= 0.0:
			_coming.erase(a)
			_arrive(a[0], a[1])


## In the nearest place that a drone can fly to
func _drop_repair(at: Vector2) -> void:
	nav.update(self)
	repairs.append(nav.near(at.clamp(Vector2(60, 60), size - Vector2(60, 60))))


func waves_in_all() -> int:
	return waves.size() + int(_info.has("boss"))


## Drones still to beat in this wave, with the ones on their way
func foes_left() -> int:
	return enemy_drones() + _coming.size()


## The doors that are out of your sight, farthest first
func _ways_in() -> Array[Vector2]:
	var out := doors.duplicate()
	out.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(you.pos) > b.distance_squared_to(you.pos))
	var far: Array[Vector2] = []
	for d: Vector2 in out:
		if d.distance_to(you.pos) > 480.0 or (d.distance_to(you.pos) > 300.0 and not open_line(d, you.pos)):
			far.append(d)
	if far.is_empty():
		far.append(out[0])
	return far


func _bring(who: Dictionary, ways: Array[Vector2] = []) -> void:
	if ways.is_empty():
		ways = _ways_in()
	var n := 0
	for type: String in who:
		for i: int in int(who[type]):
			_coming.append([type, ways[n % ways.size()], 0.05 + float(_info.get("gap", 0.45)) * n])
			n += 1


func _arrive(type: String, at: Vector2) -> void:
	if Troops.ROBOTS.has(type):
		var what := robot_kind(type)
		var r: Robot
		if what.has("attacks"):
			r = Machine.new([clear_of(at + Vector2.from_angle(rng.randf() * TAU) * 10.0, what.body), you.pos], what)
		else:
			r = Walker.new([at, you.pos], what)
		robots.append(r)
		if type in [_info.get("boss", ""), _info.get("boss2", "")]:
			if r is Machine:
				r.hunts = false
			if bosses.is_empty():
				boss = r
			bosses.append(r)
			r.full = roundi(r.full * _info.get("boss_hp", 1.0))   # two robots in one fight have less each
			r.hp = r.full
			event.emit("boss", at, 1.0)
		return
	var c := add_craft(type, 2, clear_of(at + Vector2.from_angle(rng.randf() * TAU) * 14.0, 24.0), Troops.pilot(type, rng))
	c.aim = (you.pos - c.pos).angle() + PI / 2.0
	c.known = you.pos
	c.known_age = 0.0
	if type in [_info.get("boss", ""), _info.get("boss2", "")]:
		if bosses.is_empty():
			boss = c
		bosses.append(c)
		c.full = roundi(c.full * _info.get("drone_hp", 1.0))
		c.hp = c.full
		event.emit("boss", c.pos, 1.0)


## A carrier launches a drone. It joins at the start of the next step.
func hatch(type: String, at: Vector2) -> void:
	_coming.append([type, at, 0.0])


func _win() -> void:
	won = true
	mines.clear()
	lobs.clear()
	for s in shots:
		s.gone = true
	event.emit("won", _last, 1.0)


func lay_mine(at: Vector2, power: int) -> void:
	var m := Mine.new()
	m.pos = at
	m.power = power
	mines.append(m)


## Send a shot over the walls. It lands on this place after a while, wherever you are by then.
func lob(c: Craft, to: Vector2) -> void:
	launch(c.pos, to, c.kind.lob, c.kind.burst_r, c.kind.power)
	c.fired += 1
	c.muzzle = 0.08
	c.loud = LOUD


func launch(from: Vector2, to: Vector2, flight: float, r: float, power: int) -> void:
	var l := Lob.new()
	l.from = from
	l.to = to.clamp(Vector2(EDGE, EDGE), size - Vector2(EDGE, EDGE))
	l.flight = flight
	l.r = r
	l.power = power
	lobs.append(l)
	event.emit("cannon", from, 1.0)


func _step_lobs(dt: float) -> void:
	for c in crafts:
		c.shield = maxf(0.0, c.shield - dt)
	for l: Lob in lobs.duplicate():
		l.age += dt
		if l.age < l.flight:
			continue
		lobs.erase(l)
		event.emit("boom", l.to, 1.6)
		if you.hp > 0 and you.pos.distance_to(l.to) < l.r + 6.0:
			_hurt(you, l.power, l.to)


func _step_mines(dt: float) -> void:
	for m: Mine in mines.duplicate():
		m.age += dt
		if m.age > MINE_ARM and you.hp > 0 and m.pos.distance_to(you.pos) < MINE_REACH and open_line(m.pos, you.pos):
			mines.erase(m)
			event.emit("boom", m.pos, 1.3)
			_hurt(you, m.power, m.pos)


## A drone that flies into you on purpose
func ram(c: Craft) -> void:
	c.hp = 0
	downed += 1
	_last = c.pos
	event.emit("boom", c.pos, 1.3)
	_hurt(you, c.kind.ram, c.pos)
