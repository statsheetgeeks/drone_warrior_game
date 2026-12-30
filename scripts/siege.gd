class_name Siege extends RefCounted
## The last level: an attack on the robots' base. It goes in four stages.
##   1. Turrets protect the walls. When one falls, a robot from inside takes its place.
##   2. With every turret down, the walls can be hurt. One of them has to fall.
##   3. The workers inside have to be beaten.
##   4. The base sends out both of its bosses, at the same time.
## All that time the enemy sends help. The words in a level's "base":
##   posts    where the turrets stand            crew    the robot that takes each one's place
##   yard     the inside of the base             workers where they start
##   exits    where the bosses come out
##   sends    the groups that come to help, one after the other
##   every    seconds between them               most    how many helpers there may be at once

enum Stage {TURRETS, WALLS, WORKERS, BOSSES}
const REPLACE := 1.0           ## seconds before a robot takes the place of a turret
const MUSTER := 2.5            ## seconds before the bosses come out
const INSIDE := 165.0          ## how far behind its post a robot climbs from
const REACH := 330.0           ## how near a wall has to be before your guns fire at it

var stage := Stage.TURRETS
var turrets: Array[Guard] = []
var guards: Array[Guard] = []
var workers: Array[Worker] = []
var _base: Dictionary
var _due: Array = []           ## turrets that are being replaced: [which, seconds left]
var _wait := 6.0
var _sent := 0
var _muster := MUSTER
var _bosses_out := false
var _walls := 0


func _init(world: World, base: Dictionary) -> void:
	_base = base
	world.wave = 1
	for p: Array in base.posts:
		var at := Vector2(p[0], p[1])
		var t := Guard.new(at, at, Troops.ROBOTS.gunpost)
		t._climb = Guard.CLIMB
		t.cool = 2.0
		turrets.append(t)
		world.robots.append(t)
	var yard := Rect2(base.yard[0], base.yard[1], base.yard[2], base.yard[3])
	for p: Array in base.workers:
		var w := Worker.new(Vector2(p[0], p[1]), yard)
		workers.append(w)
		world.robots.append(w)
	_walls = _sections(world).size()


func step(world: World, dt: float) -> void:
	_replace(world, dt)
	_send(world, dt)
	match stage:
		Stage.TURRETS:
			if _up(turrets) == 0:
				for b in _sections(world):
					b.locked = false
				_next(world)
		Stage.WALLS:
			if _sections(world).size() < _walls:
				_next(world)
		Stage.WORKERS:
			if _up(workers) == 0:
				_next(world)
		Stage.BOSSES:
			_muster -= dt
			if not _bosses_out and _muster <= 0.0:
				_bosses_out = true
				var ways: Array = _base.exits.map(func(p: Array) -> Vector2: return Vector2(p[0], p[1]))
				world.bring_both(ways[0], ways[1])
			elif _bosses_out and world.bosses.all(func(b: Object) -> bool: return b.hp <= 0):
				_fall(world)


## Every stage that you finish leaves a repair near you.
func _next(world: World) -> void:
	stage = (stage + 1) as Stage
	world.wave += 1
	world.exposed = false
	world._lock_at = world.time + World.LOCK
	world._drop_repair(world.you.pos + Vector2(0, 90))
	if stage == Stage.BOSSES:
		world._drop_repair(world.you.pos + Vector2(70, 90))
	world.event.emit("stage", world.you.pos, 1.0)


func _replace(world: World, dt: float) -> void:
	for i in turrets.size():
		if turrets[i].hp <= 0 and not _due.any(func(d: Array) -> bool: return d[0] == i):
			_due.append([i, REPLACE])
			if _due.size() == 2:       # halfway through the turrets
				world._drop_repair(world.you.pos + Vector2(0, 90))
	for d: Array in _due:
		if d[1] <= 0.0:
			continue
		d[1] -= dt
		if d[1] <= 0.0:
			var at := turrets[d[0]].post
			var g := Guard.new(at, at - Vector2(0, INSIDE), Troops.ROBOTS[_base.crew[d[0]]])
			guards.append(g)
			world.robots.append(g)


## The next group of helpers comes, unless there are still enough of them.
func _send(world: World, dt: float) -> void:
	_wait -= dt
	if _wait > 0.0:
		return
	var group: Dictionary = _base.sends[_sent % _base.sends.size()]
	var more := 0
	for id: String in group:
		more += int(group[id])
	if helpers(world) + more > int(_base.most) - (2 if stage == Stage.BOSSES else 0):
		_wait = 1.0
		return
	_wait = _base.every
	_sent += 1
	world._bring(group)


## How many of the enemies that came to help are left
func helpers(world: World) -> int:
	var n := world._coming.size()
	for c in world.crafts:
		n += int(c.team != world.you.team and c.hp > 0 and c not in world.bosses)
	for r in world.robots:
		n += int(r.hp > 0 and not r is Guard and not r is Worker and r not in world.bosses)
	return n


## Without its bosses the whole base stops.
func _fall(world: World) -> void:
	world._coming.clear()
	for r in world.robots:
		if r.hp > 0:
			r.hp = 0
			world.event.emit("boom", r.pos, r.radius / 16.0)
	for c in world.crafts:
		if c != world.you and c.hp > 0:
			c.hp = 0
			world.event.emit("boom", c.pos, 1.0)
	world._win()


func _up(who: Array) -> int:
	return who.filter(func(r: Robot) -> bool: return r.hp > 0).size()


func _sections(world: World) -> Array[World.Block]:
	return world.blocks.filter(func(b: World.Block) -> bool: return b.strong)


## Whether your nose points at a wall that you can hurt
func aimed_at(world: World, c: World.Craft) -> bool:
	if stage == Stage.TURRETS:
		return false
	var on := Vector2.UP.rotated(c.aim)
	var at := c.pos + on * (world.clear_run(c.pos, on, REACH) + 3.0)
	return at.distance_to(c.pos) < REACH and _sections(world).any(func(b: World.Block) -> bool: return b.rect.has_point(at))


# ---- What the screen says

## The nearest place on a wall that still stands
func wall_near(world: World, at: Vector2) -> Vector2:
	var best := Vector2.INF
	for b in _sections(world):
		var p := at.clamp(b.rect.position + Vector2(20, 0), b.rect.end - Vector2(20, 0))
		if p.distance_to(at) < best.distance_to(at):
			best = p
	return best


## Where the yellow arrows point
func goals(world: World) -> Array[Vector2]:
	var out: Array[Vector2] = []
	match stage:
		Stage.TURRETS:
			for t in turrets:
				if t.hp > 0:
					out.append(t.pos)
		Stage.WALLS: out.append(wall_near(world, world.you.pos))
		Stage.WORKERS:
			for w in workers:
				if w.hp > 0:
					out.append(w.pos)
	return out


func title() -> String:
	return ["The turrets", "Break a wall", "The workers", "The bosses"][stage]


func how_to() -> String:
	return ["Take out all of them", "The walls have lost their shield", "Get inside and stop them", "Here they come"][stage]


func left(world: World) -> String:
	match stage:
		Stage.TURRETS: return "Turrets %d" % _up(turrets)
		Stage.WALLS:
			var least := 1.0
			for b in _sections(world):
				least = minf(least, float(b.hp) / b.full)
			return "Weakest wall %d%%" % ceili(least * 100.0)
		Stage.WORKERS: return "Workers %d" % _up(workers)
	return ""


func how_far() -> String:
	return ["The turrets held.", "The walls held.", "You got inside the base.", "You reached the bosses."][stage]
