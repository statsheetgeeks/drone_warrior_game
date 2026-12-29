class_name Duel extends RefCounted
## One head-to-head battle: you against one opponent in one arena, and the first to two kills wins.
## Each round is a new World, so the arena is whole again and both drones are fresh.

const KILLS := 2               ## best of three
const ARENAS := ["urban", "forest", "desert", "suburb", "maze"]

var rival: Dictionary
var arena: Dictionary
var yours := 0
var theirs := 0
var round_number := 0
var time := 0.0
var world: World
var foe: World.Craft


func _init(rival_id: String, arena_map: Dictionary) -> void:
	rival = Rivals.find(rival_id)
	arena = arena_map


static func load_arena(id: String) -> Dictionary:
	return World.load_map("res://maps/arenas/%s.json" % id)


## The two sides swap ends each round.
func next_round(random_seed := 0) -> World:
	round_number += 1
	world = World.new(arena, [], random_seed)
	foe = world.add_craft(rival.id, 2, world.size - world.start, Duelist.new(world.rng, rival))
	if round_number % 2 == 0:
		foe.pos = world.start
		world.you.pos = world.size - world.start
	foe.known = world.you.pos
	foe.known_age = 0.0
	world.you.known = foe.pos
	world.you.known_age = 0.0
	for c in world.crafts:
		c.aim = 0.0 if c.pos.y > world.size.y / 2.0 else PI
	return world


## Call once when a round is over.
func score() -> void:
	time += world.time
	if world.won:
		yours += 1
	else:
		theirs += 1


func over() -> bool:
	return yours >= KILLS or theirs >= KILLS
