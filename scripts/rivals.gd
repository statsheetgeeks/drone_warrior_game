class_name Rivals extends RefCounted
## The opponents you can pick for a head-to-head battle, easiest first. What each drone can do is in drones.gd.
## Here is what the list says about it, and how it thinks:
##   range     how far from you it likes to fight       weave     how much it moves sideways while it fights
##   wits      seconds before it reacts to seeing you   miss      how far off its aim wanders, in radians
##   lead      0 aims where you are, 1 where you'll be  dodge     how well it slips away from bullets
##   flinch    health lost in a moment that makes it take cover, or 0 to never back off
##   hides     it waits in hiding for you to come close
##   drone     what is different here from its numbers in drones.gd
## The bosses of the robots have "robot" instead: what is different here from their numbers in troops.gd. Their
## "pace" is how often they attack: 2 is twice as often.
## "level" is a promise about whole matches: you win 5 or 6 of 10 against an easy opponent, 3 or 4 against a medium
## one, and 2 against a hard one. After you change a number, tests/check_balance.gd tells you if it still holds.
## A new opponent is an entry here, one in drones.gd, and a picture in /art/sprites.

const LIST: Array[Dictionary] = [
	{
		"id": "gnat", "title": "The pest", "level": "Easy",
		"about": "Never sits still. Buzzes around you and stings in short bursts.",
		"strong": "Always moving, so it's hard to hit", "weak": "Thin armor, and it pauses to reload",
		"bars": {"Speed": 5, "Armor": 1, "Power": 2, "Range": 2},
		"range": 185.0, "weave": 1.0, "wits": 0.35, "miss": 0.24, "lead": 0.35, "dodge": 0.0, "flinch": 0,
		"drone": {"ahead": 210.0, "sideways": 190.0, "backward": 160.0, "bullet": 235.0, "sight": 290.0, "burst": 4, "gap": 0.16, "reload": 1.2, "power": 6},
	},
	{
		"id": "bulwark", "title": "The wall", "level": "Easy",
		"about": "Comes straight at you with a wide scatter gun and shrugs off your fire.",
		"strong": "Heavy armor, deadly up close", "weak": "Slow to move and slow to turn",
		"bars": {"Speed": 1, "Armor": 5, "Power": 4, "Range": 2},
		"range": 105.0, "weave": 0.35, "wits": 0.3, "miss": 0.08, "lead": 0.5, "dodge": 0.0, "flinch": 0,
		"drone": {"reload": 1.6},
	},
	{
		"id": "mantis", "title": "The ambusher", "level": "Medium",
		"about": "Waits out of sight, fires a burst when you come close, then slips away.",
		"strong": "Hides under cover and behind corners", "weak": "Long pause between bursts",
		"bars": {"Speed": 4, "Armor": 3, "Power": 3, "Range": 2},
		"range": 195.0, "weave": 0.6, "wits": 0.25, "miss": 0.2, "lead": 0.65, "dodge": 0.15, "flinch": 28, "hides": true,
		"drone": {"ahead": 190.0, "bullet": 270.0, "burst": 3, "gap": 0.13, "reload": 2.6, "power": 5},
	},
	{
		"id": "longbow", "title": "The sniper", "level": "Medium",
		"about": "One shot takes nearly a third of your health. A red beam shows where it will go.",
		"strong": "Hits from across the arena", "weak": "Helpless when you get close",
		"bars": {"Speed": 2, "Armor": 2, "Power": 5, "Range": 5},
		"range": 380.0, "weave": 0.45, "wits": 0.3, "miss": 0.03, "lead": 0.8, "dodge": 0.1, "flinch": 24,
		"drone": {"charge": 1.2, "reload": 1.8, "power": 30},
	},
	{
		"id": "viper", "title": "The ace", "level": "Hard",
		"about": "Flies like you do. Dodges, leads its shots and takes cover when it's hurt.",
		"strong": "Good at everything", "weak": "No tricks: outfly it",
		"bars": {"Speed": 4, "Armor": 3, "Power": 3, "Range": 4},
		"range": 215.0, "weave": 0.8, "wits": 0.25, "miss": 0.14, "lead": 0.85, "dodge": 0.2, "flinch": 30,
		"drone": {"ahead": 205.0, "sideways": 165.0, "bullet": 290.0, "burst": 5, "gap": 0.14, "reload": 1.95},
	},
	{
		"id": "overseer", "title": "The walker", "level": "Easy",
		"about": "Runs after you on two legs and tramples fences and cars.",
		"strong": "The fastest robot", "weak": "Turns slowly and only fires forward",
		"bars": {"Speed": 4, "Armor": 3, "Power": 3, "Range": 4},
		"robot": {"hp": 330, "power": 8, "turn": 1.35, "wits": 0.3}, "pace": 2.2,
	},
	{
		"id": "dozer", "title": "The breaker", "level": "Easy",
		"about": "Charges at you behind a blade that stops every bullet. A wall leaves it dazed.",
		"strong": "Can't be hurt from the front", "weak": "Its back, while it's dazed",
		"bars": {"Speed": 3, "Armor": 4, "Power": 4, "Range": 3},
		"robot": {"hp": 330, "turn": 1.6, "run": 265.0}, "pace": 2.6,
	},
	{
		"id": "hailstorm", "title": "The big gun", "level": "Medium",
		"about": "Lobs three shells at a time over the walls. Red circles show where they land.",
		"strong": "Walls don't stop its shells", "weak": "Helpless when you get close",
		"bars": {"Speed": 1, "Armor": 4, "Power": 4, "Range": 5},
		"robot": {"hp": 380, "turn": 1.2, "flight": 1.2, "burst": 85.0, "shell": 22}, "pace": 2.9,
	},
	{
		"id": "assembler", "title": "The factory", "level": "Medium",
		"about": "Builds little Mites that swarm you while it fires a wide gun.",
		"strong": "Never fights alone", "weak": "Slow, with hot vents at its back",
		"bars": {"Speed": 1, "Armor": 5, "Power": 3, "Range": 4},
		"robot": {"hp": 370, "most": 2}, "pace": 1.8,
	},
	{
		"id": "broadside", "title": "The crab", "level": "Medium",
		"about": "Walks in any direction and fires three guns at once from either side.",
		"strong": "A wall of bullets to its left and right", "weak": "No guns in front or behind",
		"bars": {"Speed": 2, "Armor": 4, "Power": 5, "Range": 4},
		"robot": {"hp": 400, "power": 6, "turn": 1.4, "bullet": 230.0}, "pace": 2.5,
	},
	{
		"id": "warlord", "title": "The machine king", "level": "Hard",
		"about": "Guns, then a sweeping beam, then shells. It gets faster at half its health.",
		"strong": "Every weapon the robots have", "weak": "Walls stop its beam, and its back is weak",
		"bars": {"Speed": 2, "Armor": 5, "Power": 5, "Range": 5},
		"robot": {"hp": 700, "turn": 1.6, "bullet": 250.0, "power": 13, "sweep": 0.6, "heat": 14, "shell": 28, "rage": 2.0}, "pace": 3.4,
	},
]


## The numbers of a robot in head-to-head
static func robot(rival: Dictionary) -> Dictionary:
	var out: Dictionary = Troops.ROBOTS[rival.id].duplicate()
	out.merge(rival.robot, true)
	return out


## The same for a drone
static func drone(rival: Dictionary) -> Dictionary:
	var out: Dictionary = Drones.KINDS[rival.id].duplicate()
	out.merge(rival.get("drone", {}), true)
	return out


static func find(id: String) -> Dictionary:
	for r in LIST:
		if r.id == id:
			return r
	return {}
