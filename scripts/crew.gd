class_name Crew extends RefCounted
## Pilots for the drones in the story that do more than shoot. Each one fights like a Duelist and adds its trick.

## Chases you, and flies into you when it has a clear line. It turns slowly, so stepping aside works.
class Rammer extends Duelist:
	const FROM := 270.0            ## how far away it starts its run
	var _run := 0.0                ## seconds left of this run

	func think(world: World, me: World.Craft, dt: float) -> void:
		super(world, me, dt)
		me.trigger = false
		var prey := world.nearest_enemy(me.pos, me.team)
		if prey == null or world.won or world.lost:
			return
		var to := prey.pos - me.pos
		if to.length() < me.kind.r + 15.0:
			world.ram(me)
			return
		var sees := world.spots(me, prey) and world.open_line(me.pos, prey.pos, true)
		_run -= dt
		if _run <= 0.0 and sees and to.length() < FROM and absf(angle_difference(me.aim, to.angle() + PI / 2.0)) < 0.35:
			_run = 1.5
			world.event.emit("aim", me.pos, 1.0)
		if _run > 0.0:                 # all it can do now is lean a little toward you
			me.turn = to.normalized() if to.length() > 70.0 else Vector2.UP.rotated(me.aim)
			me.move = Vector2.UP.rotated(me.aim)
		elif sees:
			me.turn = to.normalized()
			me.move = to.normalized() * 0.55
		me.charge = maxf(0.0, _run) * 0.001   # view.gd shows that it is on a run


## Stays with the ally that is hurt the most. Alone, it has only a weak gun.
class Mender extends Duelist:
	const REACH := 150.0
	var _give := 0.0

	func think(world: World, me: World.Craft, dt: float) -> void:
		super(world, me, dt)
		var worst: World.Craft = null
		for c in world.crafts:
			if c != me and c.team == me.team and c.hp > 0 and c.hp < c.full \
					and (worst == null or float(c.hp) / c.full < float(worst.hp) / worst.full):
				worst = c
		me.mending = null
		if worst == null:
			return
		var prey := world.nearest_enemy(me.pos, me.team)
		var behind := worst.pos + (worst.pos - prey.pos).normalized() * 70.0 if prey else worst.pos
		if me.pos.distance_to(behind) > 30.0:
			_go(world, me, behind)
			me.move = (me.move + _dodge(world, me)).limit_length(1.0)
		if me.pos.distance_to(worst.pos) < REACH and world.open_line(me.pos, worst.pos):
			me.mending = worst
			me.trigger = false
			_give += me.kind.mend * dt
			worst.hp = mini(worst.full, worst.hp + int(_give))
			_give -= int(_give)


## Launches small drones, a few at a time.
class Carrier extends Duelist:
	var _next := 3.0

	func think(world: World, me: World.Craft, dt: float) -> void:
		super(world, me, dt)
		_next -= dt
		if _next > 0.0:
			return
		_next = me.kind.every
		var out := world.crafts.filter(func(c: World.Craft) -> bool: return c.type == me.kind.brood and c.hp > 0).size()
		if out < me.kind.most:
			world.hatch(me.kind.brood, me.pos)


## Leaves a mine behind it every few seconds while it is anywhere near you.
class Sower extends Duelist:
	var _next := 1.5

	func think(world: World, me: World.Craft, dt: float) -> void:
		super(world, me, dt)
		_next -= dt
		if _next > 0.0 or me.known_age > 8.0 or me.pos.distance_to(me.known) > 420.0:
			return
		_next = me.kind.every
		var clear := world.mines.all(func(m: World.Mine) -> bool: return m.pos.distance_to(me.pos) > 70.0)
		if clear and world.mines.size() < me.kind.most * 2:
			world.lay_mine(me.pos, me.kind.mine)
