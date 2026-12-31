class_name ExpertPilot extends Brain
## The best stand-in player, to find out whether a hard level can be won at all. Ten times a second it tries out every
## direction in its head, and takes the one that keeps it clear of bullets, shells, beams, rams and crowds, while
## it still has something to shoot at. It only knows what is on the map, and it flies by the same rules as you.

const AHEAD: Array[float] = [0.12, 0.25, 0.4, 0.6, 0.85, 1.1]
var _wait := 0.0
var _move := Vector2.ZERO
var _path := PackedVector2Array()
var _path_age := 9.0


func think(world: World, me: World.Craft, dt: float) -> void:
	world.nav.update(world)
	_path_age += dt
	var foes := _foes(world)
	var target: Variant = _target(world, me, foes)
	me.trigger = target != null
	me.turn = Vector2.ZERO
	if target != null:
		var to: Vector2 = target.at - me.pos
		me.turn = (to + target.vel * to.length() / me.kind.bullet).normalized()
	_wait -= dt
	if _wait <= 0.0:
		_wait = 0.1
		_move = _best(world, me, foes, target)
	me.move = _move


## Everybody who can hurt you: where, how fast, how near is too near
func _foes(world: World) -> Array:
	var out := []
	for c in world.crafts:
		if c != world.you and c.hp > 0:
			out.append({"at": c.pos, "vel": c.vel, "who": c, "near": 210.0 if c.kind.has("ram") else 170.0, "hp": c.hp, "ok": c.shield <= 0.0 and world.spots(world.you, c)})
	for r in world.robots:
		if r.hp > 0:
			var ram: bool = r is Machine and r.act == "ram"
			var stopped: bool = r.kind.get("plate", 0.0) >= 1.0 and r.dazed <= 0.0 and Vector2.UP.rotated(r.heading).dot((world.you.pos - r.pos).normalized()) > 0.5
			out.append({"at": r.pos, "vel": Vector2.UP.rotated(r.heading) * r.kind.run if ram else Vector2.ZERO, "who": r,
				"near": 60.0 if r is Worker else r.radius + 150.0, "hp": r.hp, "ok": not stopped and world.spots_robot(world.you, r)})
	return out


func _target(world: World, me: World.Craft, foes: Array) -> Variant:
	var best: Variant = null
	var most := INF
	for f: Dictionary in foes:
		var far: float = me.pos.distance_to(f.at)
		if not f.ok or far > 430.0:
			continue
		var score: float = far + f.hp * 1.5
		if f.who is World.Craft and f.who.kind.has("mend"):      # or it repairs the others faster than you hurt them
			score -= 200.0
		if world.siege and world.siege.stage == Siege.Stage.TURRETS and (f.who is Builder or f.who is Guard and f.who.kind.art == "gunpost"):
			score -= 300.0
		if score < most:
			most = score
			best = f
	if world.siege and world.siege.stage == Siege.Stage.WALLS:
		var wall := world.siege.wall_near(world, me.pos)
		if (best == null or most > 300.0) and wall.distance_to(me.pos) < 310.0:
			return {"at": wall, "vel": Vector2.ZERO, "who": null}
	return best


## Where it wants to go when nothing is dangerous
func _goal(world: World, me: World.Craft, foes: Array, target: Variant) -> Vector2:
	if me.hp < me.full * 0.75 and not world.repairs.is_empty():
		return world.repairs[0]
	if world.siege:
		match world.siege.stage:
			Siege.Stage.WALLS: return world.nav.near(world.siege.wall_near(world, me.pos) + Vector2(0, 230))
			Siege.Stage.TURRETS, Siege.Stage.WORKERS:
				var all := world.siege.goals(world)
				all.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(me.pos) < b.distance_to(me.pos))
				if not all.is_empty() and all[0].distance_to(me.pos) > 300.0:
					return world.nav.near(all[0] + Vector2(0, 200 if world.siege.stage == Siege.Stage.TURRETS else 0))
	if target != null:
		return Vector2.INF
	var best := Vector2.INF
	for f: Dictionary in foes:
		if f.at.distance_to(me.pos) < best.distance_to(me.pos):
			best = f.at
	return best


func _best(world: World, me: World.Craft, foes: Array, target: Variant) -> Vector2:
	var goal := _goal(world, me, foes, target)
	var on := Vector2.ZERO
	if goal != Vector2.INF:
		if _path_age > 0.4:
			_path = world.nav.path(me.pos, goal)
			_path_age = 0.0
		while _path.size() > 1 and me.pos.distance_to(_path[0]) < 34.0:
			_path.remove_at(0)
		on = ((_path[0] if _path.size() > 0 else goal) - me.pos).normalized()
	var best := Vector2.ZERO
	var least := INF
	for i in 17:
		var way := Vector2.ZERO if i == 16 else Vector2.from_angle(i * TAU / 16.0)
		var cost := _cost(world, me, foes, target, way) - 14.0 * way.dot(on) - 1.5 * way.dot(_move)
		if cost < least:
			least = cost
			best = way
	return best


func _cost(world: World, me: World.Craft, foes: Array, target: Variant, way: Vector2) -> float:
	var top := World.top_speed(me.kind, angle_difference(me.aim, way.angle() + PI / 2.0))
	var cost := 0.0
	var at := me.pos
	var vel := me.vel
	var was := 0.0
	for t: float in AHEAD:
		var dt := t - was
		vel = vel.move_toward(way * top, me.kind.push * dt)
		var next := world.clear_of(at + vel * dt, 20.0).clamp(Vector2(24, 24), world.size - Vector2(24, 24))
		for s in world.shots:
			if s.team == me.team or s.pos.distance_to(at) > s.vel.length() * (t + 0.1) + 60.0:
				continue
			var rel := Geometry2D.get_closest_point_to_segment(Vector2.ZERO, s.pos + s.vel * was - at, s.pos + s.vel * t - next)
			if rel.length() < 24.0 and s.left > s.vel.length() * was:
				cost += s.power * (12.0 if rel.length() < 16.0 else 3.0)
		for l in world.lobs:       # where it is when the shell lands
			var left: float = l.flight - l.age
			if left > was - 0.05 and (left <= t + 0.05 or t == AHEAD[-1]) and next.distance_to(l.to) < l.r + 18.0:
				cost += l.power * 6.0 * (1.3 - next.distance_to(l.to) / (l.r + 18.0))
		at = next
		was = t
		for f: Dictionary in foes:
			var far: float = at.distance_to(f.at + f.vel * t)
			if far < f.near:
				cost += (f.near - far) / f.near * 9.0 * dt * 6.0
			if f.who is Machine and f.who.act == "ram" and far < f.who.radius + 34.0 or f.who is World.Craft and f.who.rush and far < 44.0:
				cost += 200.0
			if f.who is Machine and f.who.act == "beam" and t > Machine.WARM - f.who.time:
				var turned := rotate_toward(f.who.guns, (at - f.at).angle() + PI / 2.0, f.who.kind.sweep * t)
				var end: Vector2 = f.at + Vector2.UP.rotated(turned) * f.who.kind.reach
				if Geometry2D.get_closest_point_to_segment(at, f.at, end).distance_to(at) < 26.0 and world.open_line(f.at, at):
					cost += 60.0
	for m in world.mines:
		if at.distance_to(m.pos) < World.MINE_REACH + 14.0:
			cost += 80.0
	for c in world.crafts:      # a sniper that is taking aim
		if c != me and c.charge > 0.0 and world.open_line(c.pos, at):
			cost += 10.0 - 8.0 * absf(way.dot((me.pos - c.pos).normalized().orthogonal()))
	var edge := minf(minf(at.x, world.size.x - at.x), minf(at.y, world.size.y - at.y))
	cost += maxf(0.0, 90.0 - edge) * 0.08
	# The fewer of them see you at once, the better, but one has to
	var seen := 0
	for f: Dictionary in foes:
		if not f.who is Worker and f.at.distance_to(at) < 420.0 and world.open_line(at, f.at):
			seen += 1
	cost += 5.0 * maxi(0, seen - 1)
	if target != null:
		var far: float = at.distance_to(target.at)
		cost += absf(far - 290.0) * 0.03 + (0.0 if world.open_line(at, target.at) else 7.0)
	return cost
