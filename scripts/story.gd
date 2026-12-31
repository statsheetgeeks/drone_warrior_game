class_name Story extends RefCounted
## The story: twenty areas with five levels each, and a last one with six. The last level of an area ends with its boss, who is one of the
## head-to-head opponents. In areas 6 to 10 two bosses share an area, and from area 11 on the bosses are robots, two in each area from 16 on. In area 21 every level has a drone boss and a robot boss at the same time. Every level is a file in maps/levels, named by its area and its number.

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
	{"name": "The Last Stand", "kind": "Finale", "boss": "warlord", "boss2": "viper", "levels": 6, "note": "Every level: two bosses at once"},
]
## How hard the story is. Everything about the harder ones comes from this one number: how many enemies there are,
## how much health they have and how fast they fire, compared with Normal. Bosses don't come in greater numbers.
const DIFFICULTIES: Array[Dictionary] = [
	{"name": "Normal", "harder": 1.0},
	{"name": "Difficult", "harder": 1.25},
	{"name": "Impossible", "harder": 1.5},
]
const LEVELS := 5              ## in each area that doesn't say otherwise


static func load_level(id: String, difficulty := 0) -> Dictionary:
	var level := World.load_map("res://maps/levels/%s.json" % id)
	if difficulty > 0:
		_harden(level, difficulty)
	return level


## Adds the extra enemies. The world does the rest, from "harder". Waves are small, so the extra ones are spread
## evenly over the whole level: its total is right, but one wave may get more of them than another. Robots that patrol
## have no room for a second one on their route, so the extra ones for them join the waves.
static func _harden(level: Dictionary, difficulty: int) -> void:
	var harder: float = DIFFICULTIES[difficulty].harder
	level.harder = harder
	var groups: Array = level.waves + ([level.calls] if level.has("calls") else [])
	_add_more(groups, harder, level.robots.size())
	if level.has("base"):
		var base: Dictionary = level.base
		_add_more(base.sends, harder, 0)
		base.most = roundi(base.most * harder)
		for key: String in ["posts", "crew", "workers"]:
			base[key].append_array(base.more[difficulty - 1][key])


## before: how many enemies there are already that these groups have to make up for
static func _add_more(groups: Array, harder: float, before: int) -> void:
	var was := before          # how many there are on Normal up to here, and how many there are now
	var now := before
	for g: Dictionary in groups:
		for id: String in g:
			var many := 0
			for i: int in int(g[id]):
				was += 1
				many += clampi(roundi(was * harder) - now - many, 1, 2)
			g[id] = many
			now += many


static func ids() -> Array[String]:
	var out: Array[String] = []
	for a in AREAS.size():
		for n in count(a):
			out.append("%d-%d" % [a + 1, n + 1])
	return out


static func count(area: int) -> int:
	return AREAS[area].get("levels", LEVELS)


## The level after this one, or "" after the last
static func after(id: String) -> String:
	var all := ids()
	var i := all.find(id) + 1
	return all[i] if i < all.size() else ""


## Whether this is the last level of an area, with another area after it
static func ends_area(id: String) -> bool:
	var next := after(id)
	return next != "" and next.get_slice("-", 0) != id.get_slice("-", 0)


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


## How many enemies a level brings, without its bosses and what they build. In the base, one round of its helpers.
static func how_many(level: Dictionary) -> int:
	var n: int = level.robots.size()
	for g: Dictionary in level.waves + [level.get("calls", {})] + (level.base.sends if level.has("base") else []):
		for id: String in g:
			n += int(g[id])
	return n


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
	if level.has("base"):
		add.call("gunpost")
		add.call("worker")
		for id: String in level.base.crew:
			add.call(id)
		for w: Dictionary in level.base.sends:
			for id: String in w:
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
