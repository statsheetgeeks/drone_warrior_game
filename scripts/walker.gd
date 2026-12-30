class_name Walker extends Robot
## The Overseer: a war robot on two legs. Unlike the others it has no route. It hunts you, faster than any robot,
## and it tramples fences and cars. But it turns slowly, and it can only fire at what is in front of its face, in
## a quarter of a circle. Get beside it or behind it, where the vents are.
## Its numbers are in troops.gd. The words that only a walker knows:
##   turn      how fast it turns, in radians per second      wits    seconds before it fires at you
##   near      how far from you it likes to stand

const FACE := PI / 4.0         ## how far to each side of its face it can fire
const STEP := 0.2              ## seconds a foot is in the air
const HIP := 15.0
const STANCE := 27.0            ## how far to the side each foot stands
const WIDE := 32.0             ## its size to bullets and walls
const STRIDE := 1.4            ## seconds it runs on to make room when you are behind it
const SWEEP := 0.55            ## how fast its guns follow you during a burst

var ways := Nav.new()
var _aware := 0.0              ## how long it has had you in front of it
var _known := Vector2.INF      ## where it last saw you
var _known_age := 0.0
var _stride := 0.0
var _path := PackedVector2Array()
var _path_age := 9.0


func _init(path: Array[Vector2], what := {}) -> void:
	super(path, what)
	awake = true
	radius = WIDE
	cool = 1.5
	ways.room = radius + 6.0
	ways.tramples = true
	legs.resize(2)
	for i in 2:
		legs[i].foot = _home(i)


func step(world: World, dt: float) -> void:
	flash = maxf(0.0, flash - dt)
	cool -= dt
	loud -= dt
	_stride -= dt
	_known_age += dt
	_path_age += dt
	ways.update(world)
	var before := pos
	var prey := world.nearest_enemy(pos, team)
	var sees: bool = prey != null and pos.distance_to(prey.pos) < kind.range and _sees(world, prey)
	if prey and (sees or _known == Vector2.INF or (_known_age > World.RADAR and not world.hidden(prey))):
		_known = prey.pos
		_known_age = 0.0
	var to := _known - pos
	var off := angle_difference(heading, to.angle() + PI / 2.0)
	busy = sees and absf(off) < FACE
	_shoot(world, prey, dt)
	var speed := 0.0
	if volleys > 0:                                       # it slows down to fire
		speed = 0.35 if to.length() > kind.near else 0.0
		_turn(off, 0.3, dt)
	elif _stride > 0.0:
		speed = 1.0
	elif not sees or to.length() > kind.near + 60.0:
		speed = _follow(world, dt)
	elif absf(off) > 1.2 and to.length() < 175.0 and _stride < -2.5:   # you are behind it, so it makes room
		_stride = STRIDE
	else:
		_turn(off, 1.0, dt)
		speed = clampf((to.length() - kind.near) / 60.0, -0.5, 1.0) if absf(off) < 0.8 else 0.0
	pos += Vector2.UP.rotated(heading) * speed * kind.pace * dt
	_trample(world)
	var free := world.clear_of(pos, radius).clamp(Vector2.ONE * (radius + 8.0), world.size - Vector2.ONE * (radius + 8.0))
	if free != pos:
		_stride = minf(_stride, 0.0)
	pos = free
	_walk(world, (pos - before) / dt, dt)


## One burst when you have been in front of it for a moment. The guns follow you slowly, and never past its face.
func _shoot(world: World, prey: World.Craft, dt: float) -> void:
	_aware = minf(_aware + dt, 1.0) if busy else maxf(0.0, _aware - 2.0 * dt)
	if busy:
		var want := (prey.pos - pos).angle() + PI / 2.0
		guns = rotate_toward(guns, want, (SWEEP if volleys > 0 else TURRET) * dt)
	elif volleys <= 0:
		guns = rotate_toward(guns, heading, TURRET * dt)
	guns = heading + clampf(angle_difference(heading, guns), -FACE, FACE)
	if volleys > 0:
		if cool > 0.0:
			return
		volleys -= 1
		cool = kind.gap if volleys else kind.rest / world.pace
		loud = World.LOUD
		for side: float in [-9.0, 9.0]:
			world.shoot(pos + Vector2(side, -40).rotated(guns) * size, guns, kind.bullet, team, "robot", kind.power, kind.reach)
		world.event.emit("cannon", pos + Vector2(0, -40).rotated(guns), 1.0)
	elif cool <= 0.0 and _aware >= kind.wits and absf(angle_difference(guns, (prey.pos - pos).angle() + PI / 2.0)) < 0.15:
		volleys = kind.volleys


func _turn(off: float, part: float, dt: float) -> void:
	heading += clampf(off, -kind.turn * part * dt, kind.turn * part * dt)


## Walk toward where you were last seen. It slows down in corners, because it only walks the way it faces.
func _follow(_world: World, dt: float) -> float:
	if _path_age > 0.4:
		_path = ways.path(pos, _known)
		_path_age = 0.0
	while _path.size() > 1 and pos.distance_to(_path[0]) < 40.0:
		_path.remove_at(0)
	var to := (_path[0] if _path.size() > 0 else _known) - pos
	if to.length() < 12.0:
		return 0.0
	var off := angle_difference(heading, to.angle() + PI / 2.0)
	_turn(off, 1.0, dt)
	return maxf(0.0, cos(off * 1.6)) if absf(off) < 0.95 else 0.0


## Nothing that you can break stops it.
func _trample(world: World) -> void:
	for i in range(world.walls.size() - 1, -1, -1):
		if world.blocks[i].hp > 0 and not world.blocks[i].strong and world.walls[i].grow(radius).has_point(pos):
			world._hurt_block(i, 9999)


func _home(i: int) -> Vector2:
	return pos + Vector2(-STANCE if i == 0 else STANCE, -6).rotated(heading) * size


## One foot at a time, with long steps when it runs
func _walk(world: World, speed: Vector2, dt: float) -> void:
	for i in 2:
		var l := legs[i]
		var home := _home(i)
		if l.swing < 1.0:
			l.swing = minf(1.0, l.swing + dt / STEP)
			l.foot = l.from.lerp(home + speed * STEP * 1.1, smoothstep(0.0, 1.0, l.swing))
			if l.swing == 1.0:
				world.event.emit("step", l.foot, 1.0)
		elif l.foot.distance_to(home) > (22.0 if speed.length() > 20.0 else 9.0) and legs[1 - i].swing == 1.0 \
				and l.foot.distance_to(home) >= legs[1 - i].foot.distance_to(_home(1 - i)):
			l.from = l.foot
			l.swing = 0.0
