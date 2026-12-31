class_name Worker extends Machine
## A robot that works inside the base. It has no gun. It walks from place to place, and runs when you come near.

var yard: Rect2
var _to := Vector2.INF
var _stay := 0.0


func _init(at: Vector2, inside: Rect2, what: Dictionary) -> void:
	var path: Array[Vector2] = [at, at + Vector2.DOWN]
	super(path, what)
	yard = inside
	_to = at


func step(world: World, dt: float) -> void:
	flash = maxf(0.0, flash - dt)
	_path_age += dt
	_stay -= dt
	_nav = world.nav_for(radius + 6.0, false)
	var before := pos
	var scared: bool = world.you.pos.distance_to(pos) < kind.range and world.open_line(pos, world.you.pos)
	if pos.distance_to(_to) < 30.0 or (scared and _stay < -1.2):
		if _stay < -1.2 and not scared:
			_stay = world.rng.randf_range(0.8, 2.0)    # it works here for a moment
		elif _stay <= 0.0:
			_stay = 0.0
			_to = _somewhere(world, scared)
	var speed := _follow(_to, dt) * (1.0 if scared else 0.6)
	pos += Vector2.UP.rotated(heading) * speed * dt
	for r in world.robots:
		if r != self and r.hp > 0 and r.pos.distance_to(pos) < r.radius + radius + 6.0:
			pos += (pos - r.pos).normalized() * 50.0 * dt
	pos = world.clear_of(pos, radius).clamp(yard.position, yard.end)
	_step_legs(world, (pos - before) / dt, dt)


func _somewhere(world: World, away: bool) -> Vector2:
	var best := pos
	var far := -1.0
	for i in (6 if away else 1):
		var at := _nav.near(yard.position + Vector2(world.rng.randf(), world.rng.randf()) * yard.size)
		if at.distance_to(world.you.pos) > far:
			far = at.distance_to(world.you.pos)
			best = at
	return best
