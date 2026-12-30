class_name Story extends RefCounted
## The story: twenty areas with five levels each. The last level of an area ends with its boss, who is one of the
## head-to-head opponents. In areas 6 to 10 two bosses share an area, and from area 11 on the bosses are robots, two in each area from 16 on. Every level is a file in maps/levels, named by its area and its number.

const AREAS: Array[Dictionary] = [
	{"name": "Maple Street", "kind": "Suburban", "boss": "gnat"},
	{"name": "Downtown", "kind": "Urban", "boss": "bulwark"},
	{"name": "Deepwood", "kind": "Forest", "boss": "mantis"},
	{"name": "Red Mesa", "kind": "Desert", "boss": "longbow"},
	{"name": "The Grid", "kind": "Maze", "boss": "viper"},
	{"name": "Red Mesa", "kind": "Desert", "boss": "gnat", "boss2": "bulwark"},
	{"name": "The Grid", "kind": "Maze", "boss": "mantis", "boss2": "gnat"},
	{"name": "Downtown", "kind": "Urban", "boss": "longbow", "boss2": "mantis"},
	{"name": "Deepwood", "kind": "Forest", "boss": "bulwark", "boss2": "longbow"},
	{"name": "Maple Street", "kind": "Suburban", "boss": "viper", "boss2": "overseer"},
	{"name": "Scrapyard", "kind": "Wasteland", "boss": "dozer"},
	{"name": "Harbor", "kind": "Docks", "boss": "broadside"},
	{"name": "Frostline", "kind": "Snow", "boss": "hailstorm"},
	{"name": "Foundry", "kind": "Factory", "boss": "assembler"},
	{"name": "Citadel", "kind": "Fortress", "boss": "warlord"},
	{"name": "Harbor", "kind": "Docks", "boss": "dozer", "boss2": "hailstorm"},
	{"name": "Foundry", "kind": "Factory", "boss": "broadside", "boss2": "dozer"},
	{"name": "Scrapyard", "kind": "Wasteland", "boss": "hailstorm", "boss2": "assembler"},
	{"name": "Frostline", "kind": "Snow", "boss": "assembler", "boss2": "broadside"},
	{"name": "Citadel", "kind": "Fortress", "boss": "warlord", "boss2": "dozer"},
]
const LEVELS := 5              ## in each area


static func load_level(id: String) -> Dictionary:
	return World.load_map("res://maps/levels/%s.json" % id)


static func ids() -> Array[String]:
	var out: Array[String] = []
	for a in AREAS.size():
		for n in LEVELS:
			out.append("%d-%d" % [a + 1, n + 1])
	return out


## The level after this one, or "" after the last
static func after(id: String) -> String:
	var all := ids()
	var i := all.find(id) + 1
	return all[i] if i < all.size() else ""


static func area_of(id: String) -> Dictionary:
	return AREAS[int(id.get_slice("-", 0)) - 1]


## The bosses of an area or a level, in the order in which they come
static func bosses(what: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for key: String in ["boss", "boss2"]:
		if what.has(key):
			out.append(what[key])
	return out


## "Gnat", or "Gnat and Bulwark"
static func boss_names(what: Dictionary) -> String:
	return " and ".join(bosses(what).map(func(id: String) -> String: return Troops.about(id).name))


## How a level is written on the screen: 1.1
static func label(id: String) -> String:
	return id.replace("-", ".")


## Every kind of enemy in a level, robots first and the bosses last
static func enemies(level: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var add := func(id: String) -> void:
		if id not in out:
			out.append(id)
	for r: Dictionary in level.robots:
		add.call(r.kind)
	for w: Dictionary in level.waves:
		for id: String in w:
			add.call(id)
	for id: String in level.get("calls", {}):
		add.call(id)
	for id in bosses(level):
		out.erase(id)
		out.append(id)
	return out


## Whether a level brings an enemy that no level before it had
static func is_new(enemy: String, id: String) -> bool:
	for before in ids():
		if before == id:
			return true
		if enemy in enemies(load_level(before)):
			return false
	return true
