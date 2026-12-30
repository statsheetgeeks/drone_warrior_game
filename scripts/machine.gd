class_name Machine extends Robot
## A robot that hunts you: the ones that come in waves from area 11 on, and their bosses. It finds its own way
## around walls, waits at a distance until it may attack, and then does one of the things on its list. All of it is
## data in troops.gd. The words that only a machine knows:
##   attacks   what it does, in turn: guns, ram, lob, beam or build
##   near      how far from you it attacks        hold     how far away it waits for its turn
##   turn      how fast it turns                  wits     seconds before it reacts to seeing you
##   arcs      the directions it can fire in, measured from its face: 0 is ahead, 90 is to the right
##   wide      how far to each side of those directions its guns reach
##   strafe    it walks in any direction, whichever way it faces, and circles around you
##   fixed     its gun is part of its face, so it only fires straight ahead
##   light     it is small, and doesn't use up the turns of the others: two of these may attack besides them
##   plate     the part of the bullets from the front that its armor stops: 1 is all of them, 0.5 every other one
##   shy       it backs away when you come closer than this
##   rage      how much faster a boss attacks below half its health
##   legs      how many it has, or 0 for tracks   body     its size to bullets and walls
##   ram       health it takes when it runs into you, run how fast, dazed how long after it hits a wall
##   shells    how many it lobs at once, flight seconds in the air, burst how wide, shell the health each takes
##   sweep     how fast its beam turns, beam the seconds it burns, heat the health it takes each time
##   brood     what it builds, build how many at a time, most how many there may be

const CHARGE := 0.6            ## seconds it stands still before it runs at you
const RUN := 1.7
const WARM := 1.1              ## seconds of thin red line before a beam burns
const PULSE := 0.3             ## seconds between the times a beam hurts you
const BUILD := 0.9
const PATIENCE := 4.0         ## seconds it may take to get into place before somebody else gets the turn
const STEADY := 0.35           ## seconds it takes to aim before the first shot

var attacking := false
var wants := false             ## it is ready and waits for its turn
var hunts := true              ## it is part of a wave, not a boss
var last_turn := -99.0
var act := ""                  ## what it is doing now
var time := 0.0                ## how long it has been doing it
var dazed := 0.0
var beam := 0.0                ## how far its beam reaches while it burns, or 0
var _done := 0                 ## shots or shells so far
var _next := 0
var _fires := 0.0              ## the direction of fire it uses now, from its face
var _pulse := 0.0
var _block := false
var _side := 1.0
var _flip := 0.0               ## seconds until it may change direction again
var _drift := Vector2.ZERO     ## how a robot that strafes moves
var _waiting := 0.0            ## how long it has had the turn without attacking
var _nav: Nav
var _aware := 0.0
var _known := Vector2.INF
var _known_age := 0.0
var _path := PackedVector2Array()
var _path_age := 9.0
var _angry := false


func _init(path: Array[Vector2], what: Dictionary) -> void:
	super(path, what)
	awake = true
	radius = kind.body
	cool = 1.4
	legs.resize(0)
	for i: int in kind.legs:
		var l := Leg.new()
		l.foot = pos + home(i).rotated(heading)
		legs.append(l)


## Where a foot stands when the body is still. The legs are spread along both sides.
func home(i: int) -> Vector2:
	var row: int = i / 2
	var rows: int = maxi(1, int(kind.legs) / 2)
	var along := 0.0 if rows == 1 else lerpf(-1.0, 1.0, float(row) / (rows - 1))
	return Vector2((-1.0 if i % 2 == 0 else 1.0) * radius * (1.45 if row % 2 or rows < 3 else 1.3), along * radius * 1.1)


func step(world: World, dt: float) -> void:
	flash = maxf(0.0, flash - dt)
	cool -= dt
	loud -= dt
	dazed -= dt
	_known_age += dt
	_path_age += dt
	_flip -= dt
	_nav = world.nav_for(radius + 6.0, kind.get("tramples", false))
	var before := pos
	var prey := world.nearest_enemy(pos, team)
	if prey == null:
		return
	if kind.has("rage") and not _angry and hp * 2 <= full:
		_angry = true
		cool = minf(cool, 0.6)
	var sees: bool = pos.distance_to(prey.pos) < kind.range and _sees(world, prey)
	if sees or _known == Vector2.INF or (_known_age > World.RADAR and not world.hidden(prey)):
		_known = prey.pos
		_known_age = 0.0
	_aware = minf(_aware + dt, 1.0) if sees else maxf(0.0, _aware - dt)
	var speed := 0.0
	wants = false
	if dazed > 0.0:
		pass
	elif act != "":
		time += dt
		speed = call("_" + act, world, prey, sees, dt)
	else:
		if kind.has("strafe"):
			guns = rotate_toward(guns, (_known - pos).angle() + PI / 2.0 if sees else heading, TURRET * dt)
			_strafe(world, sees, 1.0, dt)
		else:
			speed = _move(world, sees, dt)
		_choose(world)
		_waiting = _waiting + dt if attacking and act == "" else 0.0
		if _waiting > (PATIENCE if sees else 1.5):   # it can't get at you, so somebody else may
			world.end_robot_turn(self)
			cool = 0.8
	if kind.has("fixed"):
		guns = heading
	busy = attacking or act != ""
	pos += (_drift if kind.has("strafe") else Vector2.UP.rotated(heading) * speed) * dt
	for r in world.robots:       # they don't walk through each other
		if r != self and r.hp > 0 and r.pos.distance_to(pos) < r.radius + radius + 8.0:
			pos += (pos - r.pos).normalized() * 60.0 * dt
	if act == "ram" and time > CHARGE:
		_smash(world)
	elif kind.get("tramples", false):
		_smash(world)
	var free := world.clear_of(pos, radius).clamp(Vector2.ONE * (radius + 8.0), world.size - Vector2.ONE * (radius + 8.0))
	if act == "ram" and time > CHARGE + 0.1 and free.distance_to(pos) > absf(speed) * dt * 0.6:
		_finish(world)
		dazed = kind.dazed
		world.event.emit("boom", pos + Vector2(0, -radius).rotated(heading), 0.7)
	elif free.distance_to(pos) > 0.5 and _flip <= 0.0:
		_side = -_side
		_flip = 0.8
	pos = free
	_step_legs(world, (pos - before) / dt, dt)


# ---- Moving

func _off(at: Vector2) -> float:
	return angle_difference(heading, (at - pos).angle() + PI / 2.0)


func _turn(off: float, part: float, dt: float) -> void:
	heading += clampf(off, -kind.turn * part * dt, kind.turn * part * dt)


## Returns how fast it walks the way it faces.
func _move(world: World, sees: bool, dt: float) -> float:
	guns = rotate_toward(guns, (_known - pos).angle() + PI / 2.0 if sees else heading, TURRET * dt)
	var far := pos.distance_to(_known)
	var place: float = kind.near if attacking or not hunts else kind.hold
	if far < kind.get("shy", 0.0):
		var away := _nav.near((pos + (pos - _known).normalized() * 190.0).clamp(Vector2(60, 60), world.size - Vector2(60, 60)))
		return _follow(away, dt)
	if far > place + 50.0 or (not sees and far > 60.0 and (hunts or not kind.has("shy"))):
		return _follow(_known, dt)
	_turn(_off(_known), 1.0, dt)
	return 0.0


## Walks in any direction: up to you, back when you are too close, and otherwise around you. It looks ahead, so
## it turns around before it meets a wall. Its body turns to you, or shows you the side that its guns are on.
func _strafe(world: World, sees: bool, part: float, dt: float) -> void:
	var to := _known - pos
	var far := to.length()
	var on := to.normalized() if far > 1.0 else Vector2.UP
	var place: float = kind.near if attacking or not hunts else kind.hold
	var way := Vector2.ZERO
	if far > place + 50.0 or (not sees and far > 90.0):
		way = _toward(_known)
	else:
		var closer := clampf((far - place) / 60.0, -1.0, 1.0)
		for side: float in [_side, -_side, 0.0]:
			for lean: float in [closer, 0.0, -signf(closer)]:
				var out := (on.orthogonal() * side + on * lean).limit_length(1.0)
				if way == Vector2.ZERO and out.length() > 0.4 and _clear(world, out):
					way = out
					if side == -_side and _flip <= 0.0:
						_side = side
						_flip = 0.8
		if way == Vector2.ZERO:
			way = _toward(_nav.near(pos + on * 60.0))
	_drift = _drift.move_toward(way * kind.pace * part, kind.pace * 5.0 * dt)
	var face := (_drift if far > place + 160.0 or not sees else to).angle() + PI / 2.0
	if kind.has("arcs") and sees:
		var best := INF
		for a: float in kind.arcs:
			var off := angle_difference(heading, to.angle() + PI / 2.0 - deg_to_rad(a))
			if absf(off) < absf(best):
				best = off
		face = heading + best
	_turn(angle_difference(heading, face), 1.0, dt)


func _clear(world: World, way: Vector2) -> bool:
	for far: float in [0.5, 1.0]:
		var at := pos + way.normalized() * (radius + 26.0) * far
		if world.clear_of(at, radius) != at or at.clamp(Vector2.ONE * (radius + 10.0), world.size - Vector2.ONE * (radius + 10.0)) != at:
			return false
	return true


## The first step of the way there
func _toward(to: Vector2) -> Vector2:
	var at := _step_to(to)
	return Vector2.ZERO if pos.distance_to(at) < 8.0 else (at - pos).normalized()


func _step_to(to: Vector2) -> Vector2:
	if _path_age > 0.4:
		_path = _nav.path(pos, to)
		_path_age = 0.0
	while _path.size() > 1 and pos.distance_to(_path[0]) < 36.0:
		_path.remove_at(0)
	return _path[0] if _path.size() > 0 else to


func _follow(to: Vector2, dt: float) -> float:
	var at := _step_to(to)
	if pos.distance_to(at) < 12.0:
		return 0.0
	var off := _off(at)
	_turn(off, 1.4, dt)
	return kind.pace * maxf(0.0, cos(off * 1.5)) if absf(off) < 1.0 else 0.0


func _smash(world: World) -> void:
	for i in range(world.walls.size() - 1, -1, -1):
		if world.blocks[i].hp > 0 and not world.blocks[i].strong and world.walls[i].grow(radius).has_point(pos):
			world._hurt_block(i, 9999)


# ---- Attacking

func _choose(world: World) -> void:
	if cool > 0.0:
		return
	wants = _aware > 0.0 or (kind.attacks[0] == "lob" and _known_age < 1.5)
	if hunts and (not (wants or attacking) or not world.may_attack(self)):
		return
	var what: String = kind.attacks[_next % kind.attacks.size()]
	var far := pos.distance_to(_known)
	var ready := false
	match what:
		"guns", "beam": ready = _aware >= kind.wits and far < kind.near + 90.0 and _arc(_known) != INF and absf(angle_difference(guns, (_known - pos).angle() + PI / 2.0)) < 0.3
		"ram": ready = _aware >= kind.wits and far < kind.near + 90.0
		"lob": ready = _known_age < 1.5 and far < kind.range and far > 100.0
		"build": ready = _brood(world) < kind.most
	if what == "build" and not ready:
		_next += 1
	if not hunts and what != "build" and not world.boss_may_attack(self):
		return
	if ready:
		act = what
		time = 0.0
		_done = 0
		_pulse = 0.0
		_fires = _arc(_known) if what == "guns" else 0.0
		if what == "beam":
			world.event.emit("aim", pos, 1.0)
		if what == "ram":
			world.event.emit("rush", pos, 1.0)


func _finish(world: World) -> void:
	act = ""
	beam = 0.0
	_next += 1
	_side = -_side
	cool = kind.rest / world.pace / (kind.rage if _angry else 1.0)
	world.end_robot_turn(self)
	if not hunts:
		last_turn = world.time


## The direction of fire that has this place in reach, from its face, or INF
func _arc(at: Vector2) -> float:
	var off := _off(at)
	for a: float in kind.get("arcs", [0.0]):
		if absf(angle_difference(deg_to_rad(a), off)) < kind.get("wide", PI / 4.0):
			return deg_to_rad(a)
	return INF


func _guns(world: World, prey: World.Craft, sees: bool, dt: float) -> float:
	if sees:
		guns = rotate_toward(guns, (prey.pos - pos).angle() + PI / 2.0, 0.6 * dt)
	var wide: float = kind.get("wide", PI / 4.0)
	guns = heading if kind.has("fixed") else heading + _fires + clampf(angle_difference(heading + _fires, guns), -wide, wide)
	if time >= STEADY + _done * kind.gap:
		_done += 1
		loud = World.LOUD
		for side: float in kind.get("barrels", [-9.0, 9.0]):
			for fan: float in kind.get("fan", [0.0]):
				world.shoot(pos + Vector2(side, -radius - 6.0).rotated(guns), guns + fan, kind.bullet, team, "robot", kind.power, kind.reach)
		world.event.emit("cannon", pos, 1.0)
		if _done >= kind.volleys:
			_finish(world)
	if kind.has("strafe"):
		_strafe(world, sees, 0.5, dt)
	return 0.0


## It stops, turns to you, and runs. Once it runs it hardly turns.
func _ram(world: World, prey: World.Craft, _sees_you: bool, dt: float) -> float:
	guns = heading
	if time < CHARGE:
		_turn(_off(_known), 1.6, dt)
		return 0.0
	_turn(_off(prey.pos) if absf(_off(prey.pos)) < 0.6 else 0.0, 0.12, dt)
	if prey.pos.distance_to(pos) < radius + 14.0:
		world._hurt(prey, kind.ram, prey.pos)
		world.event.emit("boom", prey.pos, 0.9)
		_finish(world)
	elif time > CHARGE + RUN:
		_finish(world)
	return kind.run


## The first shell goes to where you will be, and the others around it.
func _lob(world: World, prey: World.Craft, sees: bool, dt: float) -> float:
	_turn(_off(_known), 0.6, dt)
	guns = rotate_toward(guns, (_known - pos).angle() + PI / 2.0, TURRET * dt)
	if time >= 0.25 + _done * 0.2:
		var to: Vector2 = _known + (prey.vel * kind.flight * 0.35 if sees else Vector2.ZERO)
		if _done > 0:
			to += Vector2.from_angle(world.rng.randf() * TAU) * world.rng.randf_range(95.0, 165.0)
		world.launch(pos + Vector2(0, -radius).rotated(guns), to, kind.flight, kind.burst, kind.shell)
		loud = World.LOUD
		_done += 1
		if _done >= int(kind.shells) + (2 if _angry else 0):
			_finish(world)
	return 0.0


## A thin red line while it takes aim, and then a beam that turns after you. Walls stop it.
func _beam(world: World, prey: World.Craft, sees: bool, dt: float) -> float:
	loud = World.LOUD
	var burning := time > WARM
	var pace: float = 0.0 if not sees or (time > WARM - 0.3 and not burning) else float(kind.sweep) if burning else 0.9
	guns = rotate_toward(guns, (prey.pos - pos).angle() + PI / 2.0, pace * dt)
	_turn(angle_difference(heading, guns), 1.0, dt)
	if not burning:
		return 0.0
	if beam == 0.0:
		world.event.emit("cannon", pos, 1.0)
	var on := Vector2.UP.rotated(guns)
	beam = world.clear_run(pos + on * radius, on, kind.reach)
	_pulse -= dt
	var near_ := Geometry2D.get_closest_point_to_segment(prey.pos, pos + on * radius, pos + on * (radius + beam))
	if _pulse <= 0.0 and near_.distance_to(prey.pos) < 17.0:
		_pulse = PULSE
		world._hurt(prey, kind.heat, prey.pos)
	if time > WARM + kind.beam:
		_finish(world)
	return 0.0


func _brood(world: World) -> int:
	return world.robots.filter(func(r: Robot) -> bool: return r.hp > 0 and r.kind == Troops.ROBOTS[kind.brood]).size()


func _build(world: World, _prey: World.Craft, _sees_you: bool, _dt: float) -> float:
	if time >= BUILD:
		for i: int in mini(kind.build, kind.most - _brood(world)):
			world.hatch(kind.brood, pos + Vector2(0, radius + 30.0).rotated(heading + (i - 0.5) * 0.9))
		_finish(world)
	return 0.0


## Its armor in front stops bullets, all of them or every other one.
func stops(way: Vector2) -> bool:
	if not kind.has("plate") or dazed > 0.0 or way.normalized().dot(Vector2.UP.rotated(heading)) > -0.55:
		return false
	_block = not _block
	return kind.plate >= 1.0 or _block


## A foot steps when the body has moved on. The one that is furthest behind goes first, and it waits while the ones
## next to it are in the air, unless it is stretched. No foot ever stays further behind than its leg is long.
func _step_legs(world: World, speed: Vector2, dt: float) -> void:
	var reach := radius * 0.9 + 6.0
	var quick := clampf(radius * 0.7 / maxf(speed.length(), 1.0), 0.07, 0.18)
	var late := -1
	var most := maxf(5.0, radius * 0.4)
	for i in legs.size():
		var l := legs[i]
		var at := pos + home(i).rotated(heading)
		if l.swing < 1.0:
			l.swing = minf(1.0, l.swing + dt / quick)
			l.foot = l.from.lerp(at + (speed * 0.1).limit_length(reach * 0.5), smoothstep(0.0, 1.0, l.swing))
			if l.swing == 1.0 and radius > 24.0:
				world.event.emit("step", l.foot, 1.0)
		elif l.foot.distance_to(at) > most:
			var free := true
			for o: int in [i - 2, i + 2, i + (1 if i % 2 == 0 else -1)]:
				if o >= 0 and o < legs.size() and legs[o].swing < 1.0:
					free = false
			if free or l.foot.distance_to(at) > reach * 0.7:
				late = i
				most = l.foot.distance_to(at)
		l.foot = at + (l.foot - at).limit_length(reach)
	if late >= 0:
		legs[late].from = legs[late].foot
		legs[late].swing = 0.0
