class_name Duelist extends Brain
## Flies a drone in a head-to-head battle, in the style that rivals.gd describes. It knows only what you would
## know in its place: what is in plain sight, and what the radar last showed.

var style: Dictionary
var nav := Nav.new()
var _rng: RandomNumberGenerator
var _aware := 0.0              ## how long it has had you in sight
var _flip := 1.0               ## seconds until it changes direction
var _stuck := 0.0
var _hp := -1
var _pain := 0.0               ## health lost lately
var _away := 0.0               ## seconds left of taking cover
var _spot := Vector2.INF       ## where it is going to hide or look
var _wait := 0.0
var _path := PackedVector2Array()
var _path_age := 9.0
var _path_to := Vector2.INF
var _drift := 0.0


func _init(rng: RandomNumberGenerator, how: Dictionary) -> void:
	super(rng)
	_rng = rng
	style = how
	_drift = rng.randf() * TAU
	_wait = rng.randf_range(5.0, 8.0)


func think(world: World, me: World.Craft, dt: float) -> void:
	me.trigger = false
	me.move = Vector2.ZERO
	me.turn = Vector2.ZERO
	var prey := world.nearest_enemy(me.pos, me.team)
	if prey == null:
		return
	if world.nav:
		nav = world.nav
	nav.update(world)
	_path_age += dt
	_drift += dt
	_flip -= dt
	_away -= dt
	_pain = maxf(0.0, _pain - 20.0 * dt)
	if _hp > me.hp:
		_pain += _hp - me.hp
	_hp = me.hp
	if style.flinch > 0 and _pain > style.flinch and _away < -3.0:
		_away = 1.8
		_pain = 0.0
		_spot = _hiding_place(world, me)
	var sees := world.spots(me, prey)
	_aware = minf(_aware + dt, 1.0) if sees else maxf(0.0, _aware - dt)
	var ready: bool = sees and _aware >= style.wits
	if _away > 0.0:
		_go(world, me, _spot)
	elif ready and not _lurking(world, me, prey, dt):
		_fight(world, me, prey, dt)
	elif not ready:
		_search(world, me, dt)
	if ready:
		_aim(me, prey, world.hidden(me) and style.get("hides", false) and me.pos.distance_to(prey.pos) > 215.0)
		me.move += _dodge(world, me)
	if world.level:
		_keep_apart(world, me)
	me.move = me.move.limit_length(1.0)


## Keep the distance it likes, and move sideways so that it is hard to hit.
func _fight(world: World, me: World.Craft, prey: World.Craft, dt: float) -> void:
	var to := prey.pos - me.pos
	var way_in := to.normalized()
	_stuck = _stuck + dt if me.vel.length() < 25.0 else 0.0
	if _flip <= 0.0 or _stuck > 0.25:
		way = -way
		_flip = _rng.randf_range(0.7, 2.1)
		_stuck = 0.0
	var closer := clampf((to.length() - style.range) / 50.0, -1.0, 1.0)
	me.move = way_in * closer + way_in.orthogonal() * way * style.weave
	if closer > 0.9 and not world.open_line(me.pos, prey.pos, true):   # around a fence rather than into it
		_go(world, me, prey.pos)
	_spot = Vector2.INF
	_wait = _rng.randf_range(4.0, 7.0)


func _aim(me: World.Craft, prey: World.Craft, hold: bool) -> void:
	var to := prey.pos - me.pos
	var lead: Vector2 = prey.vel * (to.length() / me.kind.bullet) * style.lead
	var off: float = (sin(_drift * 1.7) + sin(_drift * 2.9 + 1.0)) * 0.5 * style.miss
	me.turn = (to + lead).normalized().rotated(off)
	if me.kind.has("charge") and me.charge > me.kind.charge - 0.3:   # the last moment is locked, so that you can slide away
		me.turn = Vector2.UP.rotated(me.aim)
	var off_target := absf(angle_difference(me.aim, me.turn.angle() + PI / 2.0))
	me.trigger = off_target < 0.16 and to.length() < me.kind.sight and not hold


## An ambusher under cover stays put until you are close, or until it has waited long enough.
func _lurking(world: World, me: World.Craft, prey: World.Craft, dt: float) -> bool:
	if not style.get("hides", false) or not world.hidden(me) or me.pos.distance_to(prey.pos) < 215.0:
		return false
	_wait -= dt
	return _wait > 0.0


## Nobody in sight: go where the enemy was last seen, or hide and wait for it.
func _search(world: World, me: World.Craft, dt: float) -> void:
	if style.get("hides", false) and not world.exposed:
		_wait -= dt
		if _wait > 0.0:
			if _spot == Vector2.INF:
				_spot = _hiding_place(world, me)
			if me.pos.distance_to(_spot) > 14.0:
				_go(world, me, _spot)
			elif me.known_age < 90.0:
				me.turn = (me.known - me.pos).normalized()
			return
		if _wait < -6.0:
			_wait = _rng.randf_range(4.0, 7.0)
			_spot = Vector2.INF
	if me.known_age < RECENT:
		_spot = me.known
	elif _spot == Vector2.INF or me.pos.distance_to(_spot) < 40.0:
		_spot = _anywhere(world)
	_go(world, me, _spot)


const RECENT := 6.0


func _anywhere(world: World) -> Vector2:
	return nav.near(Vector2(_rng.randf_range(60.0, world.size.x - 60.0), _rng.randf_range(60.0, world.size.y - 60.0)))


## Somewhere near that the enemy can't see, and best of all under cover.
func _hiding_place(world: World, me: World.Craft) -> Vector2:
	var tries: Array[Vector2] = []
	for v in world.covers:
		tries.append(nav.near(v.pos))
	for i in 14:
		tries.append(nav.near(me.pos + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(70.0, 380.0)))
	var best := me.pos
	var best_score := INF
	for at in tries:
		var score := me.pos.distance_to(at) + absf(at.distance_to(me.known) - 260.0) * 0.6 + _rng.randf() * 80.0
		if world.in_cover(at):
			score -= 160.0
		elif world.open_line(at, me.known):
			score += 400.0
		if score < best_score:
			best_score = score
			best = at
	return best


func _go(_world: World, me: World.Craft, to: Vector2) -> void:
	if _path_age > 0.3 or _path_to.distance_to(to) > 60.0:
		_path = nav.path(me.pos, to)
		_path_age = 0.0
		_path_to = to
	while _path.size() > 1 and me.pos.distance_to(_path[0]) < Nav.CELL * 0.9:
		_path.remove_at(0)
	var at := _path[0] if _path.size() > 0 else to
	me.move = ((at - me.pos) / 12.0).limit_length(1.0)


## Slip sideways out of the way of bullets that are about to hit.
func _dodge(world: World, me: World.Craft) -> Vector2:
	var out := Vector2.ZERO
	if style.dodge == 0.0:
		return out
	for s in world.shots:
		if s.team == me.team:
			continue
		var off := me.pos - s.pos
		var way_on := s.vel.normalized()
		var ahead := off.dot(way_on)
		var side := off - way_on * ahead
		if ahead > 0.0 and ahead < 170.0 and side.length() < 30.0:
			out += side.normalized() if side.length() > 2.0 else way_on.orthogonal() * way
	return out.limit_length(1.0) * 1.4 * style.dodge


## Drones on the same side don't sit on top of each other.
func _keep_apart(world: World, me: World.Craft) -> void:
	for o in world.crafts:
		if o != me and o.team == me.team and o.pos.distance_to(me.pos) < 46.0:
			me.move += (me.pos - o.pos).normalized() * 0.6
