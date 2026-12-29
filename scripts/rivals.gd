class_name Rivals extends RefCounted
## The opponents you can pick for a head-to-head battle, easiest first. What each drone can do is in drones.gd.
## Here is what the list says about it, and how it thinks:
##   range     how far from you it likes to fight       weave     how much it moves sideways while it fights
##   wits      seconds before it reacts to seeing you   miss      how far off its aim wanders, in radians
##   lead      0 aims where you are, 1 where you'll be  dodge     how well it slips away from bullets
##   flinch    health lost in a moment that makes it take cover, or 0 to never back off
##   hides     it waits in hiding for you to come close
## A new opponent is an entry here, one in drones.gd, and a picture in /art/sprites.

const LIST: Array[Dictionary] = [
	{
		"id": "gnat", "title": "The pest", "level": "Easy",
		"about": "Never sits still. Buzzes around you and stings with a light gun.",
		"strong": "The fastest drone there is", "weak": "Thin armor and a short range",
		"bars": {"Speed": 5, "Armor": 1, "Power": 2, "Range": 1},
		"range": 125.0, "weave": 1.0, "wits": 0.35, "miss": 0.24, "lead": 0.35, "dodge": 0.0, "flinch": 0,
	},
	{
		"id": "bulwark", "title": "The wall", "level": "Easy",
		"about": "Comes straight at you with a wide scatter gun and shrugs off your fire.",
		"strong": "Heavy armor, deadly up close", "weak": "Slow to move and slow to turn",
		"bars": {"Speed": 1, "Armor": 5, "Power": 4, "Range": 2},
		"range": 105.0, "weave": 0.35, "wits": 0.3, "miss": 0.08, "lead": 0.5, "dodge": 0.0, "flinch": 0,
	},
	{
		"id": "mantis", "title": "The ambusher", "level": "Medium",
		"about": "Waits out of sight, fires a burst when you come close, then slips away.",
		"strong": "Hides under cover and behind corners", "weak": "Long pause between bursts",
		"bars": {"Speed": 4, "Armor": 3, "Power": 4, "Range": 2},
		"range": 170.0, "weave": 0.7, "wits": 0.25, "miss": 0.17, "lead": 0.65, "dodge": 0.3, "flinch": 28, "hides": true,
	},
	{
		"id": "longbow", "title": "The sniper", "level": "Medium",
		"about": "One shot takes a third of your health. A red beam shows where it will go.",
		"strong": "Hits from across the arena", "weak": "Helpless when you get close",
		"bars": {"Speed": 2, "Armor": 2, "Power": 5, "Range": 5},
		"range": 380.0, "weave": 0.45, "wits": 0.3, "miss": 0.03, "lead": 0.8, "dodge": 0.2, "flinch": 24,
	},
	{
		"id": "viper", "title": "The ace", "level": "Hard",
		"about": "Flies like you do. Dodges, leads its shots and takes cover when it's hurt.",
		"strong": "Good at everything", "weak": "No tricks: outfly it",
		"bars": {"Speed": 4, "Armor": 3, "Power": 3, "Range": 4},
		"range": 195.0, "weave": 0.9, "wits": 0.18, "miss": 0.1, "lead": 0.85, "dodge": 0.75, "flinch": 30,
	},
]


static func find(id: String) -> Dictionary:
	for r in LIST:
		if r.id == id:
			return r
	return {}
