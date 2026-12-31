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
	# The robots that hunt you in waves from area 11 on, and their bosses. machine.gd says what the words mean.
	"tusk": {
		"art": "tusk",
		"name": "Tusk", "about": "A small ram on tracks. It stops, then runs straight at you. Its horn stops half your bullets.",
		"size": 0.6, "hp": 34, "pace": 72.0, "turn": 1.5, "range": 330.0, "near": 190.0, "hold": 290.0, "wits": 0.4, "rest": 2.6,
		"attacks": ["ram"], "ram": 14, "run": 205.0, "dazed": 1.3, "plate": 0.5, "legs": 0, "body": 19.0, "tint": Color.WHITE,
	},
	"dozer": {
		"art": "dozer",
		"name": "Dozer", "title": "The breaker",
		"about": "Its blade stops every bullet from the front. Let it run into a wall, then hit its back while it's dazed.",
		"size": 1.0, "hp": 380, "pace": 78.0, "turn": 0.85, "range": 460.0, "near": 210.0, "hold": 210.0, "wits": 0.45, "rest": 1.5,
		"attacks": ["ram", "guns", "ram"], "ram": 24, "run": 210.0, "dazed": 2.6, "plate": 1.0, "rage": 1.4, "tramples": true,
		"volleys": 3, "gap": 0.32, "bullet": 195.0, "power": 4, "reach": 360.0, "fan": [-0.4, 0.0, 0.4], "barrels": [0.0],
		"legs": 0, "body": 36.0, "tint": Color.WHITE,
	},
	"scuttler": {
		"art": "scuttler",
		"gun": "scuttler_gun", "strafe": true,
		"name": "Scuttler", "about": "Walks in any direction, and the gun on its back turns to follow you. It circles you, so keep moving.",
		"size": 0.6, "hp": 52, "pace": 92.0, "turn": 1.9, "range": 330.0, "near": 180.0, "hold": 285.0, "wits": 0.4, "rest": 2.2,
		"attacks": ["guns"], "wide": PI, "volleys": 4, "gap": 0.18, "bullet": 215.0, "power": 4, "reach": 330.0,
		"barrels": [0.0], "legs": 6, "body": 19.0, "tint": Color.WHITE,
	},
	"broadside": {
		"art": "broadside", "strafe": true,
		"name": "Broadside", "title": "The crab",
		"about": "A walking warship with a row of guns on each side, and none in front. Stay ahead of it or behind it.",
		"size": 1.0, "hp": 450, "pace": 74.0, "turn": 0.75, "range": 470.0, "near": 215.0, "hold": 215.0, "wits": 0.45, "rest": 1.1,
		"attacks": ["guns"], "arcs": [-90.0, 90.0], "wide": 0.85, "volleys": 4, "gap": 0.34, "bullet": 205.0, "power": 5, "reach": 400.0,
		"barrels": [-22.0, 0.0, 22.0], "rage": 1.4, "tramples": true, "legs": 6, "body": 36.0, "tint": Color.WHITE,
	},
	"thumper": {
		"art": "thumper",
		"gun": "thumper_gun", "name": "Thumper", "about": "Lobs shells over the walls from far away. It has nothing to stop you up close.",
		"size": 0.65, "hp": 54, "pace": 54.0, "turn": 1.4, "range": 520.0, "near": 330.0, "hold": 360.0, "wits": 0.4, "rest": 2.0, "shy": 190.0,
		"attacks": ["lob"], "shells": 1, "flight": 1.3, "burst": 64.0, "shell": 16, "legs": 4, "body": 20.0, "tint": Color.WHITE,
	},
	"hailstorm": {
		"art": "hailstorm",
		"gun": "hailstorm_gun", "name": "Hailstorm", "title": "The big gun",
		"about": "Fills the air with shells, three at a time. It's slow and helpless up close, so go and get it.",
		"size": 1.0, "hp": 340, "pace": 50.0, "turn": 0.8, "range": 900.0, "near": 380.0, "hold": 380.0, "wits": 0.4, "rest": 1.9, "shy": 210.0,
		"attacks": ["lob"], "shells": 3, "flight": 1.45, "burst": 70.0, "shell": 15, "rage": 1.2, "tramples": true, "legs": 4, "body": 36.0, "tint": Color.WHITE,
	},
	"mite": {
		"art": "mite", "strafe": true, "fixed": true, "light": true, "wide": 0.35,
		"name": "Mite", "about": "A little spider that comes in numbers. One burst breaks it.",
		"size": 0.4, "hp": 16, "pace": 108.0, "turn": 3.0, "range": 300.0, "near": 150.0, "hold": 260.0, "wits": 0.4, "rest": 2.2,
		"attacks": ["guns"], "volleys": 2, "gap": 0.2, "bullet": 190.0, "power": 4, "reach": 290.0, "barrels": [0.0], "legs": 6, "body": 12.0, "tint": Color.WHITE,
	},
	"assembler": {
		"art": "assembler",
		"gun": "assembler_gun", "name": "Assembler", "title": "The factory",
		"about": "Builds Mites as fast as you shoot them. Keep hitting the hot vents at its back.",
		"size": 1.1, "hp": 450, "pace": 40.0, "turn": 0.65, "range": 460.0, "near": 230.0, "hold": 230.0, "wits": 0.5, "rest": 1.5,
		"attacks": ["build", "guns"], "brood": "mite", "build": 2, "most": 3, "volleys": 4, "gap": 0.26, "bullet": 195.0, "power": 4, "reach": 380.0,
		"fan": [-0.2, 0.0, 0.2], "barrels": [0.0], "rage": 1.3, "tramples": true, "legs": 8, "body": 38.0, "tint": Color.WHITE,
	},
	"lancer": {
		"art": "lancer",
		"gun": "lancer_gun", "name": "Lancer", "about": "A thin red line, and then a beam that turns after you. Get behind a wall, or outrun it.",
		"size": 0.65, "hp": 56, "pace": 60.0, "turn": 1.6, "range": 420.0, "near": 270.0, "hold": 330.0, "wits": 0.4, "rest": 2.8,
		"attacks": ["beam"], "sweep": 0.36, "beam": 1.1, "heat": 6, "reach": 420.0, "legs": 4, "body": 20.0, "tint": Color.WHITE,
	},
	"warlord": {
		"art": "warlord",
		"gun": "warlord_gun", "name": "Warlord", "title": "The machine king",
		"about": "Beam, guns and shells, one after the other, and faster when it's hurt. Walls stop its beam. Its back is weak.",
		"size": 1.15, "hp": 640, "pace": 80.0, "turn": 0.95, "range": 560.0, "near": 200.0, "hold": 200.0, "wits": 0.45, "rest": 1.1,
		"attacks": ["guns", "beam", "lob"], "sweep": 0.5, "beam": 1.5, "heat": 7, "volleys": 4, "gap": 0.18, "bullet": 230.0, "power": 5, "reach": 480.0,
		"shells": 3, "flight": 1.5, "burst": 62.0, "shell": 17, "rage": 1.6, "tramples": true, "legs": 4, "body": 38.0, "tint": Color.WHITE,
	},
	# The robots of the base in the last level (siege.gd)
	"gunpost": {
		"art": "gunpost",
		"gun": "gunpost_gun", "name": "Gun Post", "about": "A turret in front of the wall. Together they protect it. When one falls, a robot climbs out to defend it.",
		"size": 0.75, "hp": 50, "pace": 0.0, "turn": 0.0, "range": 340, "near": 340, "hold": 340, "wits": 0.45, "rest": 2.8,
		"attacks": ["guns"], "wide": PI, "volleys": 4, "gap": 0.2, "bullet": 210.0, "power": 3, "reach": 440.0,
		"barrels": [-7.0, 7.0], "legs": 0, "body": 24.0, "tint": Color.WHITE,
	},
	"worker": {
		"art": "worker",
		"name": "Worker", "about": "Rebuilds the turrets, one at a time. It has no gun, and inside the base it runs from you.",
		"size": 0.5, "hp": 22, "pace": 96.0, "turn": 4.0, "range": 230.0, "near": 0.0, "hold": 0.0, "wits": 0.4, "rest": 1.0,
		"attacks": [], "legs": 4, "body": 15.0, "tint": Color.WHITE,
	},
	# The Overseer walks on two legs, and walker.gd moves it.
	"overseer": {
		"name": "Overseer", "title": "The walker",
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


## How much shorter the pauses between attacks get. Every warning stays as long as it is, so that you can still get out
## of the way, and the pauses have to make up for that. Measured with one enemy at a time, most then fire as much
## faster as they should. The ones with a long warning have an extra "hurry", or a shorter rest.
static func hurry(harder: float) -> float:
	return pow(harder, 1.25)


## The numbers of a drone in the story. harder: how much more health it has and how much faster it fires.
## world.gd shortens the pauses between its attacks with pace.
static func kind(type: String, harder := 1.0) -> Dictionary:
	if not BOSSES.has(type) and harder == 1.0:
		return Drones.KINDS[type]
	var out: Dictionary = Drones.KINDS[type].duplicate()
	if BOSSES.has(type):
		out.merge(BOSSES[type].kind, true)
	if harder != 1.0:
		out.armor = roundi(out.armor * harder)
		out.reload /= harder
		if out.has("gap"):
			out.gap /= harder
		if out.has("charge"):
			out.hurry = harder
		if out.has("every") and not out.has("shield"):   # crew.gd uses pace for the Boa
			out.every /= harder
	return out


## The same for a robot
static func robot(type: String, harder := 1.0) -> Dictionary:
	if harder == 1.0:
		return ROBOTS[type]
	var out: Dictionary = ROBOTS[type].duplicate()
	out.hp = roundi(out.hp * harder)
	out.gap = out.get("gap", Robot.GAP) / harder
	if not out.has("attacks") and type != "overseer":   # the ones that patrol don't know about pace
		out.rest /= hurry(harder) * harder
	elif "beam" in out.get("attacks", []):
		out.rest /= harder
	if out.has("most"):
		out.most = roundi(out.most * harder)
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
