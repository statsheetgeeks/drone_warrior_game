class_name Crew extends RefCounted
## Pilots for the drones in the story that do more than shoot. Each one is a Raider and adds its trick.

## Has no gun. In its turn it lines up, stops for a moment, and flies straight at where you are. Step aside and it misses.
class Rammer extends Raider:
	const STOP := 0.45             ## seconds it stands still before it goes
	const RUN := 1.5
	var _still := 0.0
	var _run := 0.0                ## seconds left of this run

	func think(world: World, me: World.Craft, dt: float) -> void:
		var prey := world.nearest_enemy(me.pos, me.team)
		if prey and not world.won and not world.lost and me.pos.distance_to(prey.pos) < me.kind.r + 14.0:
			world.ram(me)
			return
		if _run > 0.0:                 # all it can do now is lean a little toward you
			_run -= dt
			var to := prey.pos - me.pos if prey else Vector2.ZERO
			var face := Vector2.UP.rotated(me.aim)
			me.move = face
			me.turn = face.slerp(to.normalized(), 0.25).normalized() if to.normalized().dot(face) > 0.5 else face
			me.rush = true
			if _run <= 0.0:
				me.rush = false
				_rest = style.rest / world.pace
				_leave(world, me)
			return
		super(world, me, dt)

	func _close_in(world: World, me: World.Craft, prey: World.Craft, at: Vector2, sees: bool, dt: float) -> void:
		super(world, me, prey, at, sees, dt)
		me.trigger = false
		if mode != Mode.CLOSE_IN:
			_still = 0.0
			return
		var to := prey.pos - me.pos
		var ready: bool = sees and to.length() < style.range * 1.3 and world.open_line(me.pos, prey.pos, true) \
			and absf(angle_difference(me.aim, to.angle() + PI / 2.0)) < 0.3
		if _still > 0.0 or ready:
			_still += dt
			me.move = Vector2.ZERO
			if _still >= STOP:
				_still = 0.0
				_run = RUN
				world.event.emit("rush", me.pos, 1.0)


## Stays behind the ally that is hurt the most. It only fights when nobody else is left.
class Mender extends Raider:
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
		if worst == null or _hiding > 0.0:
			return
		var prey := world.nearest_enemy(me.pos, me.team)
		var behind := worst.pos + (worst.pos - prey.pos).normalized() * 80.0 if prey else worst.pos
		if me.pos.distance_to(behind) > 30.0:
			_go(world, me, nav.near(behind))
			me.move = (me.move + _dodge(world, me)).limit_length(1.0)
		if me.pos.distance_to(worst.pos) < REACH and world.open_line(me.pos, worst.pos):
			me.mending = worst
			me.trigger = false
			_give += me.kind.mend * dt
			worst.hp = mini(worst.full, worst.hp + int(_give))
			_give -= int(_give)


## Lobs its shot over the walls to where you are going to be. It only needs to know about where you are.
class Lobber extends Raider:
	func _close_in(world: World, me: World.Craft, prey: World.Craft, at: Vector2, sees: bool, dt: float) -> void:
		super(world, me, prey, at, sees, dt)
		me.trigger = false
		if mode != Mode.CLOSE_IN:
			return
		me.turn = (at - me.pos).normalized()
		var far := me.pos.distance_to(at)
		var lined := absf(angle_difference(me.aim, me.turn.angle() + PI / 2.0)) < 0.25
		if me.cool <= 0.0 and me.known_age < 1.5 and lined and far > 110.0 and far < me.kind.sight:
			world.lob(me, at + (prey.vel * me.kind.lob * style.lead if sees else Vector2.ZERO))
			me.cool = me.kind.reload

	func _strike(world: World, me: World.Craft, prey: World.Craft) -> void:
		super(world, me, prey)
		me.trigger = false


## Flies to a friend and hugs it. For a few seconds nothing can hurt that friend. Alone, it has only a weak gun.
class Hugger extends Raider:
	const REACH := 46.0
	var _next := 0.5

	func think(world: World, me: World.Craft, dt: float) -> void:
		super(world, me, dt)
		_next -= dt
		me.mending = null
		var best: World.Craft = null
		var best_score := INF
		for c in world.crafts:
			if c == me or c.team != me.team or c.hp <= 0 or c.kind.has("shield"):
				continue
			var score := me.pos.distance_to(c.pos) - (200.0 if c.attacking else 0.0) - 200.0 * (1.0 - float(c.hp) / c.full)
			if c.shield <= 0.0 and score < best_score:
				best = c
				best_score = score
			if c.shield > 0.0 and me.pos.distance_to(c.pos) < 90.0:   # it stays coiled around its friend
				_go(world, me, nav.near(c.pos))
				return
		if best == null or _next > 0.0:
			return
		me.trigger = false
		if me.pos.distance_to(best.pos) > REACH:
			_go(world, me, nav.near(best.pos))
			return
		best.shield = me.kind.shield
		_next = me.kind.shield + me.kind.every / world.pace
		world.event.emit("hug", best.pos, 1.0)


## Launches small drones, a few at a time, from as far away as it can.
class Carrier extends Raider:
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
class Sower extends Raider:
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
