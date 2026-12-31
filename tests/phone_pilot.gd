class_name PhonePilot extends LevelPilot
## The stand-in player that head-to-head is balanced with. It is the newcomer of the story, closer to how a person
## plays a duel on a phone. In version 1.7 the owner lost every match against
## the five drones and found the robots easy, and this player does too, except that it lost to Assembler. The plain newcomer beat Gnat and Bulwark, because its aim followed them without delay.
##   - Its aim is always a moment late, so something small and fast is hard to hit, and something big and slow isn't.
##   - It steps out of what is marked on the ground: the red circles, and the line of a beam.

const LATE := 0.3              ## seconds between seeing something move and the thumb following
const NOTICE := 0.4            ## seconds before it reacts to a mark on the ground
const BOTHER := 130.0          ## how close a Mite must be to draw its attention away from its opponent

var _seen: Array[Vector2] = []   ## where its target was, the oldest first
var _target: Object


func _init(rng: RandomNumberGenerator) -> void:
	super(rng, NEWCOMER)
	stray = 1.8
	style = NEWCOMER.duplicate()
	style.miss = 0.4


func think(world: World, me: World.Craft, dt: float) -> void:
	super(world, me, dt)
	_aim_late(world, me, dt)
	me.trigger = true              # your guns fire on their own when an enemy is in sight
	var out := marks(world, me)
	if out != Vector2.ZERO:
		thumb = thumb.lerp(out, 1.0 - exp(-dt / 0.15))
		me.move = thumb


## The opponent itself, and only a Mite that comes really close keeps it from that.
func _nearest_robot(world: World, me: World.Craft) -> Robot:
	var near := super(world, me)
	return near if near == null or near.pos.distance_to(me.pos) < BOTHER else world.boss


## It points at where its target was a moment ago. It does know where it is itself.
func _aim_late(world: World, me: World.Craft, dt: float) -> void:
	var target: Object = world.nearest_enemy(me.pos, me.team)
	if target == null:
		target = _nearest_robot(world, me)
	if target == null:
		return
	if target != _target:
		_target = target
		_seen.clear()
	_seen.append(target.pos)
	if _seen.size() > roundi(LATE / dt):
		_seen.pop_front()
	if me.turn != Vector2.ZERO:
		me.turn = me.turn.rotated((target.pos - me.pos).angle_to(_seen[0] - me.pos))


## The way out of the marks on the ground, or zero
static func marks(world: World, me: World.Craft) -> Vector2:
	var out := Vector2.ZERO
	for l in world.lobs:
		var off := me.pos - l.to
		if l.age > NOTICE and off.length() < l.r + 16.0:
			out += off.normalized() if off.length() > 1.0 else Vector2.RIGHT
	for r in world.robots:
		if r is Machine and r.hp > 0 and r.act == "beam" and r.time > NOTICE:
			var on := Vector2.UP.rotated(r.guns)
			var off: Vector2 = me.pos - r.pos
			var side := off.dot(on.orthogonal())
			if off.dot(on) > 0.0 and absf(side) < 60.0:
				out += on.orthogonal() * (1.0 if side >= 0.0 else -1.0)
	return out.limit_length(1.0)
