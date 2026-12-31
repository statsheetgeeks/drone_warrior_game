class_name Siege extends RefCounted
## The last level: an attack on the robots' base. It goes in four stages.
##   1. Turrets protect the walls. When one falls, a robot from inside comes out to defend the place, and after a
##      while a worker rebuilds the turret. Only one is rebuilt at a time, so you can get all of them down.
##   2. With every turret down at the same time, nobody rebuilds them, and the walls can be hurt. One of them has to fall.
##   3. The workers inside have to be beaten.
##   4. The base sends out both of its bosses, at the same time.
## All that time the enemy sends help. Only two repairs are left before the bosses come: one for the turrets, and
## one for the workers. The words in a level's "base":
##   posts    where the turrets stand            crew    the robot that takes each one's place
##   yard     the inside of the base             workers where they start
##   exits    where the bosses come out
##   sends    the groups that come to help, one after the other
##   every    seconds between them               most    how many helpers there may be at once
##   more     the posts, crew and workers that harder difficulties add (story.gd)
##   rebuild  seconds a worker needs             rest    seconds before the next worker comes out

enum Stage {TURRETS, WALLS, WORKERS, BOSSES}
const REPLACE := 1.0           ## seconds before a robot comes out to defend a fallen turret
const BESIDE := 62.0           ## how far beside the turret it stands
const HURRY := 2.5             ## seconds until the next helpers come when none are left
const LONELY := 3.0            ## the same when the ones that are left are nowhere near you
const NEAR := 500.0
const MUSTER := 2.5            ## seconds before the bosses come out
const INSIDE := 165.0          ## how far behind its post a robot climbs from
const REACH := 330.0           ## how near a wall has to be before your guns fire at it

var stage := Stage.TURRETS
var turrets: Array[Guard] = []
var guards: Array[Guard] = []
var workers: Array[Worker] = []
var builder: Builder           ## the worker that is rebuilding a turret, or null
var _free := 0.0               ## seconds until the next worker can come out
var _yard: Rect2
var _base: Dictionary
var _due: Array = []           ## turrets that are being replaced: [which, seconds left]
var _wait := 3.0
var _sent := 0
var _muster := MUSTER
var _bosses_out := false
var _walls := 0


func _init(world: World, base: Dictionary) -> void:
	_base = base
	world.wave = 1
	for p: Array in base.posts:
		var at := Vector2(p[0], p[1])
		var t := Guard.new(at, at, world.robot_kind("gunpost"))
		t._climb = Guard.CLIMB
		t.cool = 2.0
		turrets.append(t)
		world.robots.append(t)
	_free = base.rest
	_yard = Rect2(base.yard[0], base.yard[1], base.yard[2], base.yard[3])
	for p: Array in base.workers:
		var w := Worker.new(Vector2(p[0], p[1]), _yard, world.robot_kind("worker"))
		workers.append(w)
		world.robots.append(w)
	_walls = _sections(world).size()


func step(world: World, dt: float) -> void:
	_replace(world, dt)
	_rebuild(world, dt)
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


func _next(world: World) -> void:
	stage = (stage + 1) as Stage
	world.wave += 1
	world.exposed = false
	world._lock_at = world.time + World.LOCK
	if stage in [Stage.WALLS, Stage.BOSSES]:
		world._drop_repair(world.you.pos + Vector2(0, 90))
	world.event.emit("stage", world.you.pos, 1.0)


func _replace(world: World, dt: float) -> void:
	for i in turrets.size():
		if turrets[i].hp <= 0 and not _due.any(func(d: Array) -> bool: return d[0] == i):
			_due.append([i, REPLACE])
	for d: Array in _due:
		if d[1] <= 0.0:
			continue
		d[1] -= dt
		if d[1] <= 0.0:
			var post := turrets[d[0]].post
			var at := post + Vector2(-_inward(world, post) * BESIDE, 0)
			if guards.any(func(o: Guard) -> bool: return o.post == at):
				continue                   # each place has one defender
			var g := Guard.new(at, at - Vector2(0, INSIDE), world.robot_kind(_base.crew[d[0]]))
			guards.append(g)
			world.robots.append(g)


## Which way the middle of the map is
func _inward(world: World, at: Vector2) -> float:
	return 1.0 if at.x < world.size.x / 2.0 else -1.0


## A worker comes out for the turret that fell first, and builds a new one if you let it.
func _rebuild(world: World, dt: float) -> void:
	if builder:
		if builder.hp <= 0:
			builder = null
			_free = _base.rest
			_recruit(world)
		elif builder.inside():
			world.robots.erase(builder)
			builder = null
			_free = _base.rest
			_recruit(world)
		elif stage != Stage.TURRETS:
			builder.leave()
		elif builder.done >= 1.0 and not builder.going:
			_renew(world, builder.which)
			builder.leave()
		return
	_free -= dt
	if stage != Stage.TURRETS or _free > 0.0:
		return
	for d: Array in _due:              # the one that fell first
		if d[1] <= 0.0:
			var post := turrets[d[0]].post
			builder = Builder.new(post + Vector2(_inward(world, post) * 46.0, 8), post - Vector2(0, INSIDE), d[0], _base.rebuild, world.robot_kind("worker"))
			world.robots.append(builder)
			for w in workers:          # one fewer inside for now
				if w.hp > 0:
					world.robots.erase(w)
					workers.erase(w)
					break
			world.event.emit("rebuild", post, 1.0)
			return


## The base always has the same number of workers inside.
func _recruit(world: World) -> void:
	if stage == Stage.BOSSES:
		return
	var at: Array = _base.exits[world.rng.randi() % _base.exits.size()]
	var w := Worker.new(Vector2(at[0], at[1]), _yard, world.robot_kind("worker"))
	workers.append(w)
	world.robots.append(w)


func _renew(world: World, i: int) -> void:
	var at := turrets[i].post
	var t := Guard.new(at, at, world.robot_kind("gunpost"))
	t._climb = Guard.CLIMB
	t.cool = 1.5
	turrets[i] = t
	world.robots.append(t)
	world.wrecks = world.wrecks.filter(func(w: Dictionary) -> bool: return w.pos != at)
	_due = _due.filter(func(d: Array) -> bool: return d[0] != i)
	world.event.emit("rebuilt", at, 1.0)


## The next group of helpers comes, unless there are still enough of them.
func _send(world: World, dt: float) -> void:
	_wait -= dt
	var many := helpers(world)
	if many == 0:
		_wait = minf(_wait, HURRY)
	elif not _near(world):
		_wait = minf(_wait, LONELY)
	if _wait > 0.0:
		return
	var group: Dictionary = _base.sends[_sent % _base.sends.size()]
	var more := 0
	for id: String in group:
		more += int(group[id])
	if many > 0 and many + more > int(_base.most):
		_wait = 1.0
		return
	_wait = _base.every
	_sent += 1
	world._bring(group, _ways(world))


## The nearest doors that you can't see, so that help is there soon. Once the base is open, it also comes from inside.
func _ways(world: World) -> Array[Vector2]:
	var out := world._ways_in()
	if stage >= Stage.WORKERS:
		for p: Array in _base.exits:
			var at := Vector2(p[0], p[1])
			if at.distance_to(world.you.pos) > 480.0:
				out.append(at)
	out.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(world.you.pos) < b.distance_squared_to(world.you.pos))
	return out


## How many of the enemies that came to help are left
func helpers(world: World) -> int:
	var n := world._coming.size()
	for c in world.crafts:
		n += int(c.team != world.you.team and c.hp > 0 and c not in world.bosses)
	for r in world.robots:
		n += int(r.hp > 0 and not r is Guard and not r is Worker and r not in world.bosses)
	return n


## Whether any of them is close to you
func _near(world: World) -> bool:
	for c in world.crafts:
		if c.team != world.you.team and c.hp > 0 and c.pos.distance_to(world.you.pos) < NEAR:
			return true
	return world.robots.any(func(r: Robot) -> bool: return r.hp > 0 and not r is Guard and not r is Worker and r.pos.distance_to(world.you.pos) < NEAR)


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
	return ["The turrets", "Focus on the walls", "The workers", "The bosses"][stage]


## The same for the top of the screen, where there is less room
func short() -> String:
	return ["THE TURRETS", "THE WALLS", "THE WORKERS", "THE BOSSES"][stage]


func how_to() -> String:
	return ["Take out all of them", "Every turret is destroyed. Break through!", "Get inside and stop them", "Here they come"][stage]


func left(world: World) -> String:
	match stage:
		Stage.TURRETS: return "Turrets %d%s" % [_up(turrets), ", rebuilding" if builder and not builder.going else ""]
		Stage.WALLS:
			var least := 1.0
			for b in _sections(world):
				least = minf(least, float(b.hp) / b.full)
			return "Weakest wall %d%%" % ceili(least * 100.0)
		Stage.WORKERS: return "Workers %d" % _up(workers)
	return ""


func how_far() -> String:
	return ["The turrets held.", "The walls held.", "You got inside the base.", "You reached the bosses."][stage]
