class_name LevelPilot extends Duelist
## A stand-in player for the levels of the story: a bit slow to react, and its aim wanders. It fights drones like
## a duelist, goes around behind robots, picks up repairs when it needs them, and steers clear of mines.

## Someone new to the game on a phone: slow to see things, a wandering aim, no dodging, and a habit of backing up
const NEWCOMER := {"range": 230.0, "weave": 0.35, "wits": 0.55, "miss": 0.3, "lead": 0.2, "dodge": 0.0, "flinch": 0}
const PLAYER := {"range": 200.0, "weave": 0.8, "wits": 0.3, "miss": 0.16, "lead": 0.6, "dodge": 0.35, "flinch": 45}


var stray := 2.2               ## how far from a robot's back a newcomer may end up, in radians
var clumsy := false            ## it flies like a newcomer
var thumb := Vector2.ZERO      ## a newcomer's left thumb takes a moment to follow
var _astray := 0.0             ## how far from a robot's back a newcomer goes
var _astray_age := 9.0


func _init(rng: RandomNumberGenerator, how := PLAYER) -> void:
	super(rng, how)
	clumsy = how == NEWCOMER


func think(world: World, me: World.Craft, dt: float) -> void:
	super(world, me, dt)
	if world.nav:
		nav = world.nav
	nav.update(world)
	var foe := world.nearest_enemy(me.pos, me.team)
	if foe == null:                    # a duelist does nothing at all without an enemy
		_path_age += dt
		_drift += dt
	# In the base help never stops coming, so only what is really close keeps it from what it came for
	var foe_near := foe != null and world.spots(me, foe) and foe.pos.distance_to(me.pos) < (190.0 if world.siege else 330.0)
	var goal := _nearest_robot(world, me)
	if world.siege:
		goal = _siege_goal(world, me)
	var hurt := me.hp < me.full * 0.6
	if hurt and not world.repairs.is_empty() and not foe_near:
		_go(world, me, world.repairs[0])
	elif goal and not foe_near and (foe == null or world.siege or goal.pos.distance_to(me.pos) < 300.0):
		var back := goal.pos - Vector2.UP.rotated(goal.heading) * 150.0
		if goal is Guard:                # there is a wall behind it
			back = goal.pos + Vector2(170.0 * sin(_drift * 0.5), 175.0)
		elif goal is Worker:
			back = goal.pos
		elif (goal is Machine or (goal is Walker and not world.level)) and clumsy:     # someone new knows it's best behind a robot, but isn't always there
			_astray_age += dt
			if _astray_age > 2.5:
				_astray_age = 0.0
				_astray = world.rng.randf_range(-stray, stray)
			back = (goal.pos - Vector2.UP.rotated(goal.heading + _astray) * 170.0).clamp(Vector2(50, 50), world.size - Vector2(50, 50))
		if me.pos.distance_to(back) > 30.0:
			_go(world, me, nav.near(back))
	if goal and not foe_near and world.spots_robot(me, goal) and goal.pos.distance_to(me.pos) < 420.0:
		me.turn = (goal.pos - me.pos).normalized()
		me.trigger = true
	if world.siege and world.siege.stage == Siege.Stage.WALLS and goal == null and not foe_near:
		var wall := world.siege.wall_near(world, me.pos)
		if not (hurt and not world.repairs.is_empty()):
			_go(world, me, nav.near(wall + Vector2(60.0 * sin(_drift * 0.7), 170.0)))
		if wall.distance_to(me.pos) < 300.0:
			me.turn = (wall - me.pos).normalized()
			me.trigger = true
	if foe == null or foe_near or goal:
		me.move += _dodge(world, me)
	for m in world.mines:
		var off := me.pos - m.pos
		if off.length() < 85.0:
			me.move += off.normalized() * 1.3
		if off.length() < 170.0 and not foe_near and me.turn == Vector2.ZERO:
			me.turn = -off.normalized()
			me.trigger = true
	me.move = me.move.limit_length(1.0)
	if clumsy:
		thumb = thumb.lerp(me.move, 1.0 - exp(-dt / 0.3))
		me.move = thumb


func _nearest_robot(world: World, me: World.Craft) -> Robot:
	var goal: Robot = null
	for r in world.robots:
		if r.hp > 0 and (goal == null or r.pos.distance_to(me.pos) < goal.pos.distance_to(me.pos)):
			goal = r
	return goal


## What to go for in the base: whoever is close and in sight, or else what this stage asks for
func _siege_goal(world: World, me: World.Craft) -> Robot:
	var best: Robot = null
	if world.siege.stage == Siege.Stage.TURRETS:
		for t in world.siege.turrets:
			if t.hp > 0 and t.pos.distance_to(me.pos) < 270.0 and world.open_line(me.pos, t.pos):
				return t
	for r in world.robots:
		if r.hp > 0 and r.pos.distance_to(me.pos) < (270.0 if world.siege.stage == Siege.Stage.BOSSES else 200.0) and world.open_line(me.pos, r.pos) and (best == null or r.pos.distance_to(me.pos) < best.pos.distance_to(me.pos)):
			best = r
	if best and not (best is Worker and world.siege.stage != Siege.Stage.WORKERS):
		return best
	match world.siege.stage:
		Siege.Stage.WALLS: return null
		Siege.Stage.BOSSES:
			for b: Object in world.bosses:
				if b is Robot and b.hp > 0:
					return b
			return null
	var aims: Array = world.siege.turrets if world.siege.stage == Siege.Stage.TURRETS else world.siege.workers
	best = null
	for r: Robot in aims:
		if r.hp > 0 and (best == null or r.pos.distance_to(me.pos) < best.pos.distance_to(me.pos)):
			best = r
	return best
