class_name Raider extends Duelist
## Flies an enemy in the story. Unlike a duelist, it is part of a group with a plan:
##   1. It holds its distance until world.gd gives it a turn. Only a few enemies have a turn at the same time.
##   2. It takes up a place at its own range, and backs off if you come closer.
##   3. It fires one burst, and hardly turns while it does, so that you can slide away.
##   4. It pulls back to reload, and the turn goes to another one.
## When it is badly hurt it breaks off and hides, or goes to a Mender. In levels with "roles", one attacker keeps
## you busy from the front while the next one comes in from the side.
## The words in troops.gd that only a raider knows:
##   hold      how far away it waits          rest      seconds between its attacks
##   breaks    how often it runs when hurt    support   it leaves the attacking to others while it can
##   steady    it comes straight at you and keeps its front to you, even while it waits

enum Mode {HOLD, CLOSE_IN, STRIKE}
const TURN := 7.0              ## seconds it may take to line up before the turn goes to someone else
const HURT := 0.45             ## the part of its health at which it breaks off
const HIDE := 3.5              ## seconds it stays away after that
const TRACK := 0.3             ## how much of its turning it keeps while it fires
const SIDE := 195.0            ## it attacks from no farther to the side than you can see on a phone

var mode := Mode.HOLD
var _rest := 0.0
var _turn_left := 0.0
var _bursts := 0               ## how many more bursts it fires in this turn
var _count := 0                ## how often it had fired when it began to line up
var _around := false           ## it is flying around to your side before it fires
var _broke := 0                ## how often it has run away
var _hiding := 0.0
var _cramped := 0.0            ## how long you have been too close for it to take aim
var _stay := Vector2.INF       ## where it is hiding


func _init(rng: RandomNumberGenerator, how: Dictionary) -> void:
	super(rng, how)
	_rest = rng.randf_range(0.0, 0.8)


func think(world: World, me: World.Craft, dt: float) -> void:
	me.trigger = false
	me.move = Vector2.ZERO
	me.turn = Vector2.ZERO
	me.wants = false
	var prey := world.nearest_enemy(me.pos, me.team)
	if prey == null:
		return
	nav = world.nav
	nav.update(world)
	_path_age += dt
	_drift += dt
	_flip -= dt
	_rest -= dt
	_hiding -= dt
	var sees := world.spots(me, prey)
	_aware = minf(_aware + dt, 1.0) if sees else maxf(0.0, _aware - dt)
	var at := prey.pos if sees else me.known
	_maybe_break_off(world, me)
	match mode:
		Mode.HOLD: _hold(world, me, at, sees)
		Mode.CLOSE_IN: _close_in(world, me, prey, at, sees, dt)
		Mode.STRIKE: _strike(world, me, prey)
	if sees and mode != Mode.STRIKE:
		me.move += _dodge(world, me)
	_keep_apart(world, me)
	me.move = me.move.limit_length(1.0)


## Nobody is left to help it, so there is no point in hiding.
func _alone(world: World) -> bool:
	return world.foes_left() <= 1


func _maybe_break_off(world: World, me: World.Craft) -> void:
	if _broke >= style.get("breaks", 1) or me.hp > me.full * HURT or world.exposed or _alone(world):
		return
	_broke += 1
	_hiding = HIDE
	_rest = maxf(_rest, HIDE)
	_stay = Vector2.INF
	_leave(world, me)


func _leave(world: World, me: World.Craft) -> void:
	mode = Mode.HOLD
	me.burst = 0
	me.charge = 0.0
	_stay = Vector2.INF
	world.end_turn(me)


## Wait out of reach. Some circle, and some wait out of sight.
func _hold(world: World, me: World.Craft, at: Vector2, sees: bool) -> void:
	var support: bool = style.get("support", false) and world.fighters_left() > 0
	me.wants = _rest <= 0.0 and not support
	if me.attacking:
		mode = Mode.CLOSE_IN
		_turn_left = TURN
		_count = me.fired
		_cramped = 0.0
		_bursts = 2 if world.roles and world.attackers_now() == 1 and world.fighters_left() > 1 else 1
		look = _way_in(world, me, at)
		return
	if sees:
		me.turn = (at - me.pos).normalized()
	if (_hiding > 0.0 or style.get("hides", false)) and not world.exposed:
		var medic := world.medic_for(me) if _hiding > 0.0 else null
		if medic:
			_stay = medic.pos
		elif _stay == Vector2.INF or (sees and not world.hidden(me) and me.pos.distance_to(_stay) < 30.0):
			_stay = _hiding_place(world, me)
		if me.pos.distance_to(_stay) > (60.0 if medic else 14.0):
			_go(world, me, _stay)
		return
	if _flip <= 0.0 or (me.vel.length() < 20.0 and _flip < 1.5):
		way = -way
		_flip = _rng.randf_range(2.5, 5.0)
	var steady: bool = style.get("steady", false)
	var out := (me.pos - at).angle() + way * (0.12 if steady else 0.35)
	_head_for(world, me, _place(world, at, out, style.hold), 0.75)


## The side to attack from: its own, or well away from the one who is already attacking
func _way_in(world: World, me: World.Craft, at: Vector2) -> float:
	_around = false
	var own := (me.pos - at).angle()
	if world.roles:
		for o in world.crafts:
			if o != me and o.attacking and o.hp > 0:
				_around = true
				var front := (o.pos - at).angle()
				return front + (1.9 if angle_difference(front, own) > 0.0 else -1.9)
	return own


func _close_in(world: World, me: World.Craft, prey: World.Craft, at: Vector2, sees: bool, dt: float) -> void:
	_turn_left -= dt
	if not me.attacking or _turn_left <= 0.0:
		_rest = 1.0
		_leave(world, me)
		return
	if not sees and me.known_age > RECENT:   # you got away, so it looks for you
		_search(world, me, dt)
		return
	look += way * 0.25 * style.weave * dt
	var far := me.pos.distance_to(at)
	var spot := _place(world, at, look, style.range)
	_head_for(world, me, spot, 1.0)
	if _around and (me.pos.distance_to(spot) < 70.0 or _turn_left < TURN - 4.5):
		_around = false
	if not sees:
		return
	_aim(me, prey, false)
	var off := prey.pos - me.pos
	_cramped = _cramped + dt if far < style.range * 0.6 else 0.0
	var room: bool = far > style.range * 0.6 or _cramped > 1.2
	var in_view: bool = absf(off.x) < SIDE + 25.0 or me.kind.has("charge")
	me.trigger = me.trigger and not _around and room and in_view and far < style.range * 1.3 and _aware >= style.wits
	if me.fired > _count or me.charge > 0.0:
		mode = Mode.STRIKE


## One burst. What it aims at is nearly settled when it starts.
func _strike(world: World, me: World.Craft, prey: World.Craft) -> void:
	var busy := me.charge > 0.0 or me.burst > 0
	if busy:
		_aim(me, prey, false)
		if not me.kind.has("charge"):
			var face := Vector2.UP.rotated(me.aim)
			me.turn = face.slerp(me.turn, TRACK).normalized() if face.dot(me.turn) > -0.9 else face
		me.trigger = true
		me.move = (prey.pos - me.pos).normalized().orthogonal() * way * style.weave * 0.4
		return
	_bursts -= 1
	if _bursts > 0 and me.attacking:
		mode = Mode.CLOSE_IN
		_turn_left = TURN
		_count = me.fired
		return
	_rest = style.rest / world.pace / me.kind.get("hurry", 1.0) * _rng.randf_range(0.85, 1.2)
	_leave(world, me)


## A place this far from you, inside the map, and not off the side of a phone's screen when it is near enough to fire
func _place(world: World, at: Vector2, angle: float, far: float) -> Vector2:
	var off := Vector2.from_angle(angle) * far
	if far < style.hold and absf(off.x) > SIDE:
		off = Vector2(signf(off.x) * SIDE, signf(off.y if off.y != 0.0 else 1.0) * sqrt(maxf(0.0, far * far - SIDE * SIDE)))
	return (at + off).clamp(Vector2(40, 40), world.size - Vector2(40, 40))


func _head_for(world: World, me: World.Craft, spot: Vector2, pace: float) -> void:
	if me.pos.distance_to(spot) < 70.0 and world.open_line(me.pos, spot, true):
		me.move = ((spot - me.pos) / 40.0).limit_length(1.0)
	else:
		_go(world, me, spot)
	me.move *= pace
