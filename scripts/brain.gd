class_name Brain extends RefCounted
## Flies a drone that no person is flying. It works the same controls as your thumbs: move, turn and trigger.
## This one circles its target and shoots, like the small fighters in Open Sky. Write a new brain by
## extending this file and replacing think().

var look := 0.0            ## where on the circle around its target it wants to be
var way := 1.0             ## clockwise or the other way


func _init(rng: RandomNumberGenerator) -> void:
	look = rng.randf() * TAU
	way = 1.0 if rng.randf() < 0.5 else -1.0


func think(world: World, me: World.Craft, dt: float) -> void:
	me.trigger = false
	me.move = Vector2.ZERO
	var prey := world.nearest_enemy(me.pos, me.team)
	if prey == null:
		return
	look += way * 0.8 * dt
	var spot := prey.pos + Vector2.from_angle(look) * 135.0
	me.move = ((spot - me.pos) / 60.0).limit_length(1.0)
	for o in world.crafts:   # they don't sit on top of each other
		if o != me and o.team == me.team and o.pos.distance_to(me.pos) < 40.0:
			me.move += (me.pos - o.pos).normalized() * 0.6
	me.turn = (prey.pos - me.pos).normalized()
	me.trigger = world.can_see(me.pos, prey.pos)
