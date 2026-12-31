class_name Builder extends Guard
## A worker that climbs out of the base to rebuild a turret, and goes back in when it is done. It has no gun, and if
## you beat it, its work is lost.

var which := 0                 ## the turret it rebuilds
var done := 0.0                ## how far it is, from 0 to 1
var going := false             ## it is on its way back
var _long := 1.0


func _init(at: Vector2, out_of: Vector2, turret: int, seconds: float, what: Dictionary) -> void:
	super(at, out_of, what)
	which = turret
	_long = seconds


func step(world: World, dt: float) -> void:
	if not going and _climb >= CLIMB:
		flash = maxf(0.0, flash - dt)
		done = minf(1.0, done + dt / _long)
		_turn(angle_difference(heading, (world.siege.turrets[which].post - pos).angle() + PI / 2.0), 1.0, dt)
		_step_legs(world, Vector2.ZERO, dt)
		return
	super(world, dt)


func leave() -> void:
	if going:
		return
	going = true
	var part := 1.0 - minf(1.0, _climb / CLIMB)
	var home_ := _out_of
	_out_of = post
	post = home_
	_climb = part * CLIMB


func inside() -> bool:
	return going and _climb >= CLIMB
