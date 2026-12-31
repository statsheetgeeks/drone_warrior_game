class_name Robot extends RefCounted
## A walking war robot. It patrols a route, stops when it sees an enemy, shows red beams while it takes aim,
## then fires a burst. Hits on the glowing vents at its back count double.
## The constants are the war robot of Proving Ground. The robots of the story levels change some of them (troops.gd).

const HP := 220
const RADIUS := 34.0
const PACE := 30.0             ## walking speed
const RANGE := 340.0           ## how far it can see
const TURRET := 1.7            ## how fast its guns turn, in radians per second
const AIM_TIME := 0.95         ## seconds of red beams before it fires
const VOLLEYS := 5
const GAP := 0.17             ## seconds between the shots of a burst
const REST := 2.2              ## seconds between bursts
const BULLET := 165.0
const HIPS: Array[Vector2] = [Vector2(-25, -19), Vector2(25, 19), Vector2(25, -19), Vector2(-25, 19)]
const FEET: Array[Vector2] = [Vector2(-56, -42), Vector2(56, 42), Vector2(56, -42), Vector2(-56, 42)]

class Leg:
	var foot := Vector2.ZERO   ## where the foot stands
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var swing := 1.0           ## 0 to 1 while it steps, 1 when it stands

var kind := {}
var size := 1.0
var radius := RADIUS
var full := HP                 ## its health when it is whole
var aim_time := AIM_TIME
var loud := 0.0                ## seconds left during which cover doesn't hide it
var pos := Vector2.ZERO
var heading := 0.0             ## 0 is up the map, clockwise
var guns := 0.0                ## where the guns point
var team := 2
var hp := HP
var flash := 0.0
var route: Array[Vector2] = []
var next := 1
var aiming := 0.0              ## seconds of taking aim left
var volleys := 0               ## volleys left in this burst
var cool := 1.0
var busy := false              ## it has an enemy in its sights
var awake := false             ## it has been attacked, or has seen you
var legs: Array[Leg] = []


func _init(path: Array[Vector2], what := {}) -> void:
	kind = what
	size = kind.get("size", 1.0)
	radius = RADIUS * size
	full = kind.get("hp", HP)
	hp = full
	aim_time = kind.get("aim", AIM_TIME)
	route = path
	pos = path[0]
	heading = (path[1] - pos).angle() + PI / 2.0
	guns = heading
	for f in FEET:
		var l := Leg.new()
		l.foot = pos + f.rotated(heading) * size
		legs.append(l)


func step(world: World, dt: float) -> void:
	flash = maxf(0.0, flash - dt)
	cool -= dt
	loud -= dt
	var prey := world.nearest_enemy(pos, team)
	if prey and (prey.pos.distance_to(pos) > kind.get("range", RANGE) or not _sees(world, prey)):
		prey = null
	busy = prey != null
	var walk := true
	if aiming > 0.0:
		walk = false
		aiming -= dt
		if prey and aiming > 0.35:   # the last moment is locked, so that a quick slide gets out of the way
			_turn_guns(prey.pos, dt * 0.6)
		if aiming <= 0.0:
			volleys = kind.get("volleys", VOLLEYS)
			cool = 0.0
	elif volleys > 0:
		walk = false
		if cool <= 0.0:
			volleys -= 1
			cool = kind.get("gap", GAP) if volleys else kind.get("rest", REST)
			loud = World.LOUD
			for side: float in [-14.5, 14.5]:
				for fan: float in kind.get("fan", [0.0]):
					world.shoot(pos + Vector2(side, -40).rotated(guns) * size, guns + fan, kind.get("bullet", BULLET), team, "robot", kind.get("power", 1), kind.get("reach", 0.0))
			world.event.emit("cannon", pos + Vector2(0, -40).rotated(guns), 1.0)
	elif prey:
		if not awake:
			world.wake(self)
		if _turn_guns(prey.pos, dt) < 0.12 and cool <= 0.0:
			aiming = aim_time
			loud = World.LOUD
			world.event.emit("aim", pos, 1.0)
	else:
		guns = rotate_toward(guns, heading, TURRET * 0.5 * dt)
	var speed := Vector2.ZERO
	if walk:
		var to := route[next] - pos
		var face := to.angle() + PI / 2.0
		heading = rotate_toward(heading, face, 0.7 * dt)
		if absf(angle_difference(heading, face)) < 0.3:
			speed = to.normalized() * kind.get("pace", PACE)
			pos += speed * dt
		if to.length() < 4.0:
			next = (next + 1) % route.size()
	_walk(world, speed, dt)


func _sees(world: World, prey: World.Craft) -> bool:
	if not world.duel:
		return world.can_see(pos, prey.pos)
	return world.open_line(pos, prey.pos) and (not world.hidden(prey) or prey.pos.distance_to(pos) < World.CLOSE)


func _turn_guns(at: Vector2, dt: float) -> float:
	var face := (at - pos).angle() + PI / 2.0
	guns = rotate_toward(guns, face, TURRET * dt)
	return absf(angle_difference(guns, face))


## Feet stay where they stand until the body has moved on. Two opposite legs step together.
func _walk(world: World, speed: Vector2, dt: float) -> void:
	for i in 4:
		var l := legs[i]
		var home := pos + FEET[i].rotated(heading) * size
		if l.swing < 1.0:
			l.swing = minf(1.0, l.swing + dt / 0.32)
			l.foot = l.from.lerp(l.to, smoothstep(0.0, 1.0, l.swing))
			if l.swing == 1.0:
				world.event.emit("step", l.foot, 1.0)
		elif l.foot.distance_to(home) > 15.0:
			var other := 2 if i < 2 else 0
			if legs[other].swing == 1.0 and legs[other + 1].swing == 1.0:
				l.from = l.foot
				l.to = home + speed.normalized() * 13.0
				l.swing = 0.0


## Whether its armor stops a bullet flying this way
func stops(_way: Vector2) -> bool:
	return false


## Whether a bullet flying this way hits the vents at the back
func from_behind(way: Vector2) -> bool:
	return way.normalized().dot(Vector2.UP.rotated(heading)) > 0.55
