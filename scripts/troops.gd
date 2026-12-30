class_name Troops extends RefCounted
## The enemies that fight for each boss in the story: how they think, and what the briefing says about them.
## What each drone can do is in drones.gd. The words for how it thinks are explained in rivals.gd.

const DRONES := {
	"midge": {
		"about": "A tiny copy of Gnat. Weak alone, a problem in a swarm.",
		"range": 115.0, "weave": 1.0, "wits": 0.45, "miss": 0.3, "lead": 0.2, "dodge": 0.0, "flinch": 0,
	},
	"hive": {
		"about": "A slow carrier. It keeps launching Midges until you shoot it down.",
		"range": 230.0, "weave": 0.4, "wits": 0.4, "miss": 0.12, "lead": 0.4, "dodge": 0.0, "flinch": 0,
	},
	"buckler": {
		"about": "A small Bulwark. Its front plate stops half your bullets, so get beside it.",
		"range": 110.0, "weave": 0.3, "wits": 0.4, "miss": 0.1, "lead": 0.4, "dodge": 0.0, "flinch": 0,
	},
	"mender": {
		"about": "Repairs the others with a green beam. Shoot it first.",
		"range": 210.0, "weave": 0.7, "wits": 0.4, "miss": 0.15, "lead": 0.4, "dodge": 0.2, "flinch": 0,
	},
	"nymph": {
		"about": "A young Mantis. It hides, fires a short burst and slips away.",
		"range": 165.0, "weave": 0.6, "wits": 0.35, "miss": 0.18, "lead": 0.5, "dodge": 0.1, "flinch": 16, "hides": true,
	},
	"sower": {
		"about": "Leaves mines behind it. Shoot them, or fly around.",
		"range": 200.0, "weave": 0.8, "wits": 0.4, "miss": 0.16, "lead": 0.4, "dodge": 0.0, "flinch": 0,
	},
	"dart": {
		"about": "A light sniper. When its red beam turns bright, slide sideways.",
		"range": 330.0, "weave": 0.4, "wits": 0.4, "miss": 0.05, "lead": 0.7, "dodge": 0.0, "flinch": 0,
	},
	"hound": {
		"about": "Has no gun. It flies straight into you, so shoot it or step aside.",
		"range": 0.0, "weave": 0.0, "wits": 0.3, "miss": 0.0, "lead": 0.5, "dodge": 0.0, "flinch": 0,
	},
	"adder": {
		"about": "A young Viper. It leads its shots and dodges a little.",
		"range": 185.0, "weave": 0.85, "wits": 0.3, "miss": 0.15, "lead": 0.7, "dodge": 0.35, "flinch": 0,
	},
}

## The walking robots. What isn't said here is the same as the war robot in robot.gd.
##   size      compared with the war robot       pace      walking speed
##   range     how far it sees                   aim       seconds of red beams before it fires
##   volleys   shots in a burst                  rest      seconds between bursts
##   fan       the angle of each bullet          tint      its color
##   hides     it can't be seen under a tree until it takes aim
const ROBOTS := {
	"runner": {
		"name": "Runner", "about": "A light, quick robot with a stinging gun, like Gnat.",
		"size": 0.62, "hp": 55, "pace": 62.0, "range": 270.0, "aim": 0.7, "volleys": 4, "rest": 1.8,
		"bullet": 225.0, "power": 4, "reach": 330.0, "tint": Color(1.5, 1.35, 0.7),
	},
	"crusher": {
		"name": "Crusher", "about": "A heavy robot with a scatter gun, like Bulwark. Get behind it.",
		"size": 0.95, "hp": 150, "pace": 24.0, "range": 290.0, "aim": 1.0, "volleys": 3, "rest": 2.4,
		"bullet": 190.0, "power": 6, "reach": 340.0, "fan": [-0.2, 0.0, 0.2], "tint": Color(0.75, 0.95, 1.25),
	},
	"stalker": {
		"name": "Stalker", "about": "Waits under the trees, like Mantis. Its red beams give it away.",
		"size": 0.72, "hp": 85, "pace": 38.0, "range": 250.0, "aim": 0.8, "volleys": 4, "rest": 2.2,
		"bullet": 210.0, "power": 5, "reach": 320.0, "hides": true, "tint": Color(0.75, 1.25, 0.65),
	},
	"ranger": {
		"name": "Ranger", "about": "A walking sniper, like Longbow. Come close, or stay behind a rock.",
		"size": 0.78, "hp": 85, "pace": 30.0, "range": 540.0, "aim": 1.3, "volleys": 1, "rest": 2.4,
		"bullet": 600.0, "power": 9, "reach": 640.0, "tint": Color(1.15, 0.8, 1.45),
	},
	"warden": {
		"name": "Warden", "about": "The Grid's own guard. Quick to aim, and it fires long bursts.",
		"size": 0.7, "hp": 95, "pace": 46.0, "range": 330.0, "aim": 0.75, "volleys": 6, "rest": 1.9,
		"bullet": 235.0, "power": 4, "reach": 390.0, "tint": Color(1.35, 0.75, 0.75),
	},
}


static func about(id: String) -> Dictionary:
	if ROBOTS.has(id):
		return ROBOTS[id]
	if DRONES.has(id):
		return {"name": Drones.KINDS[id].name, "about": DRONES[id].about}
	return {"name": Drones.KINDS[id].name, "about": Rivals.find(id).about}


## The pilot for a drone of this type. A boss thinks as it does in a head-to-head battle.
static func pilot(type: String, rng: RandomNumberGenerator) -> Brain:
	if not DRONES.has(type):
		return Duelist.new(rng, Rivals.find(type))
	var kind: Dictionary = Drones.KINDS[type]
	if kind.has("ram"):
		return Crew.Rammer.new(rng, DRONES[type])
	if kind.has("mend"):
		return Crew.Mender.new(rng, DRONES[type])
	if kind.has("brood"):
		return Crew.Carrier.new(rng, DRONES[type])
	if kind.has("mine"):
		return Crew.Sower.new(rng, DRONES[type])
	return Duelist.new(rng, DRONES[type])
