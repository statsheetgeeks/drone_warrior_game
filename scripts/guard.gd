class_name Guard extends Machine
## A robot that stays in one place in front of a wall of the base: a turret, or the robot that climbs out from behind
## the wall and takes its place.

const CLIMB := 1.6             ## seconds it takes to come out

var post := Vector2.ZERO
var _out_of := Vector2.ZERO
var _climb := 0.0


func _init(at: Vector2, out_of: Vector2, what: Dictionary) -> void:
	var fixed := what.duplicate()
	fixed.pace = 0.0
	fixed.near = what.range
	fixed.hold = what.range
	fixed.erase("strafe")
	fixed.erase("shy")
	var path: Array[Vector2] = [out_of, at + Vector2(0, 1)]
	super(path, fixed)
	post = at
	_out_of = out_of


func step(world: World, dt: float) -> void:
	if _climb >= CLIMB:
		super(world, dt)
		pos = post
		return
	_climb += dt
	flash = maxf(0.0, flash - dt)
	var before := pos
	pos = _out_of.lerp(post, smoothstep(0.0, 1.0, _climb / CLIMB))
	_step_legs(world, (pos - before) / dt, dt)
