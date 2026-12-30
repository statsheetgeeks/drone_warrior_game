class_name Troops extends RefCounted
## The enemies that fight for each boss in the story: how they think, and what the briefing says about them.
## What each drone can do is in drones.gd. The words for how it thinks are explained in rivals.gd
## and raider.gd.

const DRONES := {
	"midge": {
		"about": "A tiny copy of Gnat. It darts in, stings and darts away.",
		"range": 190.0, "hold": 300.0, "rest": 2.4, "weave": 1.0, "wits": 0.4, "miss": 0.14, "lead": 0.2, "dodge": 0.0, "breaks": 0,
	},
	"hive": {
		"about": "A slow carrier. It keeps its distance and launches Midges until you shoot it down.",
		"range": 235.0, "hold": 330.0, "rest": 3.0, "weave": 0.4, "wits": 0.4, "miss": 0.1, "lead": 0.4, "dodge": 0.0, "breaks": 0, "support": true,
	},
	"buckler": {
		"about": "A small Bulwark. It pushes forward behind a plate that stops half your bullets. Get beside it.",
		"range": 150.0, "hold": 205.0, "rest": 1.3, "weave": 0.25, "wits": 0.3, "miss": 0.06, "lead": 0.3, "dodge": 0.0, "breaks": 0, "steady": true,
	},
	"mender": {
		"about": "Repairs the others with a green beam, and hurt ones run to it. Shoot it first.",
		"range": 210.0, "hold": 310.0, "rest": 2.6, "weave": 0.7, "wits": 0.4, "miss": 0.12, "lead": 0.3, "dodge": 0.2, "support": true,
	},
	"nymph": {
		"about": "A young Mantis. It hides, comes out for one burst and hides again.",
		"range": 200.0, "hold": 300.0, "rest": 2.8, "weave": 0.6, "wits": 0.4, "miss": 0.1, "lead": 0.4, "dodge": 0.1, "hides": true,
	},
	"sower": {
		"about": "Leaves mines behind it. Shoot them, or fly around.",
		"range": 210.0, "hold": 310.0, "rest": 2.8, "weave": 0.8, "wits": 0.4, "miss": 0.1, "lead": 0.3, "dodge": 0.0,
	},
	"dart": {
		"about": "A light sniper. When its red beam turns bright, slide sideways.",
		"range": 320.0, "hold": 390.0, "rest": 2.4, "weave": 0.4, "wits": 0.4, "miss": 0.05, "lead": 0.5, "dodge": 0.0,
	},
	"hound": {
		"about": "Has no gun. It stops for a moment, then flies straight at you. Step aside and shoot it as it passes.",
		"range": 230.0, "hold": 320.0, "rest": 3.0, "weave": 0.5, "wits": 0.3, "miss": 0.0, "lead": 0.0, "dodge": 0.0, "breaks": 0,
	},
	"adder": {
		"about": "A young Viper. It works with the others: one in front, one from the side.",
		"range": 215.0, "hold": 310.0, "rest": 2.3, "weave": 0.85, "wits": 0.35, "miss": 0.1, "lead": 0.5, "dodge": 0.25,
	},
	"cobra": {
		"about": "Big and slow. Its shot flies over walls and bursts wide. Leave the red circle before it lands.",
		"range": 290.0, "hold": 340.0, "rest": 2.2, "weave": 0.3, "wits": 0.4, "miss": 0.0, "lead": 0.35, "dodge": 0.0, "breaks": 0,
	},
	"boa": {
		"about": "Hugs a friend, and nothing can hurt that friend for 4 seconds. Shoot the Boa first.",
		"range": 210.0, "hold": 300.0, "rest": 2.4, "weave": 0.7, "wits": 0.4, "miss": 0.12, "lead": 0.3, "dodge": 0.2, "breaks": 0, "support": true,
	},
}

## The bosses as you meet them in the story. They fight in turns and bursts like their armies, so their numbers
## are their own here. In a head-to-head battle they are still the drones in drones.gd and rivals.gd.
const BOSSES := {
	"gnat": {
		"kind": {"armor": 110, "ahead": 205.0, "sideways": 175.0, "backward": 150.0, "push": 700.0, "sight": 290.0,
			"bullet": 225.0, "power": 5, "reach": 330.0, "burst": 4, "gap": 0.14, "reload": 1.5},
		"range": 205.0, "hold": 320.0, "rest": 1.9, "weave": 1.0, "wits": 0.35, "miss": 0.12, "lead": 0.3, "dodge": 0.1,
	},
	"bulwark": {
		"kind": {"armor": 185, "sight": 270.0, "bullet": 200.0, "power": 8, "reach": 320.0, "reload": 1.7,
			"fan": [-0.52, -0.26, 0.0, 0.26, 0.52]},
		"range": 180.0, "hold": 250.0, "rest": 1.7, "weave": 0.35, "wits": 0.35, "miss": 0.05, "lead": 0.3, "dodge": 0.0,
	},
	"mantis": {
		"kind": {"armor": 90, "ahead": 190.0, "bullet": 270.0, "power": 5, "burst": 3, "gap": 0.13},
		"range": 210.0, "hold": 310.0, "rest": 2.4, "weave": 0.7, "wits": 0.35, "miss": 0.1, "lead": 0.5, "dodge": 0.25, "hides": true, "breaks": 2,
	},
	"longbow": {
		"kind": {"armor": 115, "power": 24, "charge": 1.2, "reload": 1.6},
		"range": 360.0, "hold": 420.0, "rest": 1.6, "weave": 0.45, "wits": 0.35, "miss": 0.03, "lead": 0.6, "dodge": 0.15,
	},
	"viper": {
		"kind": {"armor": 145, "ahead": 200.0, "sideways": 165.0, "bullet": 285.0, "power": 2, "burst": 5, "gap": 0.14, "reload": 1.5},
		"range": 225.0, "hold": 320.0, "rest": 1.7, "weave": 0.9, "wits": 0.3, "miss": 0.09, "lead": 0.6, "dodge": 0.45, "breaks": 2,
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
		"size": 0.62, "hp": 55, "pace": 62.0, "range": 270.0, "aim": 0.9, "volleys": 3, "rest": 2.4,
		"bullet": 200.0, "power": 3, "reach": 330.0, "tint": Color(1.5, 1.35, 0.7),
	},
	"crusher": {
		"name": "Crusher", "about": "A heavy robot with a scatter gun, like Bulwark. Get behind it.",
		"size": 0.95, "hp": 150, "pace": 24.0, "range": 290.0, "aim": 1.1, "volleys": 3, "rest": 2.8,
		"bullet": 190.0, "power": 5, "reach": 340.0, "fan": [-0.28, 0.0, 0.28], "tint": Color(0.75, 0.95, 1.25),
	},
	"stalker": {
		"name": "Stalker", "about": "Waits under the trees, like Mantis. Its red beams give it away.",
		"size": 0.72, "hp": 85, "pace": 38.0, "range": 250.0, "aim": 1.0, "volleys": 3, "rest": 2.6,
		"bullet": 210.0, "power": 4, "reach": 320.0, "hides": true, "tint": Color(0.75, 1.25, 0.65),
	},
	"ranger": {
		"name": "Ranger", "about": "A walking sniper, like Longbow. Come close, or stay behind a rock.",
		"size": 0.78, "hp": 85, "pace": 30.0, "range": 540.0, "aim": 1.4, "volleys": 1, "rest": 2.8,
		"bullet": 600.0, "power": 8, "reach": 640.0, "tint": Color(1.15, 0.8, 1.45),
	},
	"warden": {
		"name": "Warden", "about": "The Grid's own guard. Quick to aim, and it fires long bursts.",
		"size": 0.7, "hp": 95, "pace": 46.0, "range": 330.0, "aim": 0.95, "volleys": 4, "rest": 2.5,
		"bullet": 215.0, "power": 3, "reach": 390.0, "tint": Color(1.35, 0.75, 0.75),
	},
	# The last boss walks on two legs, and walker.gd moves it.
	"overseer": {
		"name": "Overseer", "title": "The last walker",
		"about": "Runs on two legs and tramples fences. It turns slowly and only fires forward. Get behind it.",
		"size": 1.15, "hp": 150, "pace": 128.0, "turn": 0.8, "range": 400.0, "near": 185.0, "wits": 0.5,
		"volleys": 4, "gap": 0.17, "rest": 2.0, "bullet": 235.0, "power": 3, "reach": 420.0, "tint": Color.WHITE,
	},
}


static func about(id: String) -> Dictionary:
	if ROBOTS.has(id):
		return ROBOTS[id]
	if DRONES.has(id):
		return {"name": Drones.KINDS[id].name, "about": DRONES[id].about}
	return {"name": Drones.KINDS[id].name, "about": Rivals.find(id).about, "title": Rivals.find(id).title}


## The numbers of a drone in the story
static func kind(type: String) -> Dictionary:
	if not BOSSES.has(type):
		return Drones.KINDS[type]
	var out: Dictionary = Drones.KINDS[type].duplicate()
	out.merge(BOSSES[type].kind, true)
	return out


static func style(type: String) -> Dictionary:
	return BOSSES[type] if BOSSES.has(type) else DRONES[type]


## Whether it leaves the attacking to others
static func supports(type: String) -> bool:
	return style(type).get("support", false)


static func pilot(type: String, rng: RandomNumberGenerator) -> Brain:
	var what: Dictionary = Drones.KINDS[type]
	if what.has("ram"):
		return Crew.Rammer.new(rng, style(type))
	if what.has("mend"):
		return Crew.Mender.new(rng, style(type))
	if what.has("shield"):
		return Crew.Hugger.new(rng, style(type))
	if what.has("lob"):
		return Crew.Lobber.new(rng, style(type))
	if what.has("brood"):
		return Crew.Carrier.new(rng, style(type))
	if what.has("mine"):
		return Crew.Sower.new(rng, style(type))
	return Raider.new(rng, style(type))
