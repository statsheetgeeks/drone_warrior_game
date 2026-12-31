class_name Comics extends RefCounted
## The comic pages of the story: what they say, and which level each one comes before. To move a page, change its
## "before". The pictures are in art/comics, drawn by tools/art-source/comics.js.
##
## shape: the corners of a panel, as x, y pairs from 0 to 1 across the page.
## words: [kind, text, x, y, width, more]. x and y are the middle of the words, from 0 to 1 across the panel. width is
## how wide they may get, from 0 to 1 across the page. The kinds:
##   box     the storyteller
##   say     a speech balloon. more: where its tail points, as [x, y]
##   radio   the captain, heard over the radio
##   robot   a robot speaking
##   sfx     a noise. width is its size, and more is [tilt, color, sound]

const PAGES: Array[Dictionary] = [
	{"before": "1-1", "title": "The uprising", "panels": [
		{"pic": "1a", "shape": [0, 0, 1, 0, 1, 0.29, 0, 0.33], "words": [
			["box", "The robots used to work for us.", 0.27, 0.12, 0.5],
			["box", "Then, one night, they rose up against us.", 0.68, 0.84, 0.62]]},
		{"pic": "1b", "shape": [0, 0.33, 0.52, 0.31, 0.47, 0.63, 0, 0.63], "words": [
			["box", "They built drones, and sent them after us.", 0.5, 0.86, 0.42],
			["sfx", "BZZZZZT!", 0.42, 0.55, 30, [-0.12, "ffe14a"]]]},
		{"pic": "1c", "shape": [0.52, 0.31, 1, 0.29, 1, 0.63, 0.47, 0.63], "words": [
			["say", "All pilots to your drone stations!", 0.52, 0.86, 0.42, [0.5, 0.67]]]},
		{"pic": "1d", "shape": [0, 0.63, 0.4, 0.63, 0.35, 1, 0, 1], "words": [
			["say", "There must be hundreds of them.", 0.45, 0.87, 0.34, [0.42, 0.72]]]},
		{"pic": "1e", "shape": [0.4, 0.63, 1, 0.63, 1, 1, 0.35, 1], "words": [
			["sfx", "VROOOM!", 0.62, 0.14, 38, [-0.08, "ff8a1f"]],
			["radio", "Then get up there. We must fight them off!", 0.56, 0.86, 0.5]]}]},
	{"before": "6-1", "title": "Twice as many", "panels": [
		{"pic": "2a", "shape": [0, 0, 1, 0, 1, 0.31, 0, 0.28], "words": [
			["box", "Street by street, we fought off the first wave.", 0.35, 0.14, 0.62]]},
		{"pic": "2b", "shape": [0, 0.28, 0.48, 0.295, 0.52, 0.6, 0, 0.6], "words": [
			["say", "That was the last one. Did we win?", 0.47, 0.87, 0.42, [0.62, 0.72]]]},
		{"pic": "2c", "shape": [0.48, 0.295, 1, 0.31, 1, 0.6, 0.52, 0.6], "words": [
			["sfx", "BLIP! BLIP!", 0.55, 0.2, 25, [0.06, "6ff0a0", "warn"]],
			["radio", "Look at your radar, pilot.", 0.54, 0.86, 0.38]]},
		{"pic": "2d", "shape": [0, 0.6, 1, 0.6, 1, 1, 0, 1], "words": [
			["box", "They're doubling their efforts. Now even their bosses hunt in pairs.", 0.36, 0.13, 0.62],
			["say", "Two at a time? Fine by me. We keep up the fight!", 0.66, 0.88, 0.56, [0.42, 0.75]]]}]},
	{"before": "11-1", "title": "Tracks in the sand", "panels": [
		{"pic": "3a", "shape": [0, 0, 1, 0, 1, 0.36, 0, 0.4], "words": [
			["sfx", "KRA-KOOOM!", 0.4, 0.17, 50, [-0.1, "ffe14a", "bigboom"]],
			["box", "Maple Street is safe again. But that last one was no drone.", 0.3, 0.82, 0.6]]},
		{"pic": "3b", "shape": [0, 0.4, 0.45, 0.382, 0.5, 0.67, 0, 0.67], "words": [
			["say", "Was that a robot?!", 0.5, 0.87, 0.4, [0.4, 0.72]]]},
		{"pic": "3c", "shape": [0.45, 0.382, 1, 0.36, 1, 0.67, 0.5, 0.67], "words": [
			["radio", "The biggest one yet. And it left tracks.", 0.56, 0.22, 0.46],
			["say", "Then we know where they live.", 0.55, 0.86, 0.42, [0.2, 1.1]]]},
		{"pic": "3d", "shape": [0, 0.67, 1, 0.67, 1, 1, 0, 1], "words": [
			["box", "No more waiting for them to come to us.", 0.72, 0.14, 0.48],
			["say", "We take the fight to them. Let's end this!", 0.4, 0.87, 0.62, [0.22, 0.42]]]}]},
	{"before": "16-1", "title": "Red eyes in the harbor", "panels": [
		{"pic": "4a", "shape": [0, 0, 1, 0, 1, 0.3, 0, 0.33], "words": [
			["box", "Back to the harbor. We're getting close.", 0.3, 0.13, 0.52],
			["say", "It's quiet. Too quiet.", 0.72, 0.85, 0.42, [0.62, 0.52]]]},
		{"pic": "4b", "shape": [0, 0.33, 0.5, 0.315, 0.46, 0.62, 0, 0.62], "words": [
			["sfx", "CLICK", 0.26, 0.14, 25, [-0.15, "ff6a4d", "step"]],
			["sfx", "CLICK", 0.72, 0.9, 32, [0.1, "ff6a4d"]]]},
		{"pic": "4c", "shape": [0.5, 0.315, 1, 0.3, 1, 0.62, 0.46, 0.62], "words": [
			["say", "Captain? There are more robots here!", 0.54, 0.86, 0.44, [0.55, 0.7]]]},
		{"pic": "4d", "shape": [0, 0.62, 1, 0.62, 1, 1, 0, 1], "words": [
			["radio", "How many more?", 0.2, 0.12, 0.34],
			["sfx", "CLANG! CLANG!", 0.36, 0.33, 40, [-0.08, "ffe14a", "cannon"]],
			["say", "All of them!", 0.76, 0.9, 0.4, [0.92, 1.1]]]}]},
	{"before": "21-1", "title": "On the run", "panels": [
		{"pic": "5a", "shape": [0, 0, 1, 0, 1, 0.33, 0, 0.36], "words": [
			["box", "The Citadel burns.", 0.19, 0.11, 0.34],
			["say", "Look at them go! We've got them on the run!", 0.33, 0.86, 0.6, [0.6, 0.4]]]},
		{"pic": "5b", "shape": [0, 0.36, 0.44, 0.347, 0.5, 0.65, 0, 0.65], "words": [
			["box", "But somewhere in the smoke, an order goes out.", 0.46, 0.14, 0.4],
			["robot", "SEND EVERYTHING.", 0.48, 0.86, 0.4]]},
		{"pic": "5c", "shape": [0.44, 0.347, 1, 0.33, 1, 0.65, 0.5, 0.65], "words": [
			["sfx", "THOOM! THOOM!", 0.5, 0.46, 28, [-0.06, "ffe14a", "step"]],
			["radio", "They're sending all they have!", 0.55, 0.88, 0.42]]},
		{"pic": "5d", "shape": [0, 0.65, 1, 0.65, 1, 1, 0, 1], "words": [
			["sfx", "RATATATAT!", 0.5, 0.17, 42, [-0.05, "ff5a3c", "gun"]],
			["say", "Good. That leaves nobody to guard the door.", 0.5, 0.88, 0.66, [0.5, 0.6]]]}]},
	{"before": "21-6", "title": "The base", "panels": [
		{"pic": "6a", "shape": [0, 0, 1, 0, 1, 0.33, 0, 0.31], "words": [
			["box", "Over the last ridge, at sunrise...", 0.25, 0.13, 0.42],
			["say", "I can see their base!", 0.72, 0.87, 0.44, [0.9, 1.1]]]},
		{"pic": "6b", "shape": [0, 0.31, 0.44, 0.319, 0.48, 0.62, 0, 0.62], "words": [
			["say", "Take out the guns. Break the walls. Finish it.", 0.48, 0.85, 0.43, [0.45, 0.66]]]},
		{"pic": "6c", "shape": [0.44, 0.319, 1, 0.33, 1, 0.62, 0.48, 0.62], "words": [
			["box", "Everyone back home is counting on you.", 0.5, 0.12, 0.5]]},
		{"pic": "6d", "shape": [0, 0.62, 1, 0.62, 1, 1, 0, 1], "words": [
			["sfx", "BOOOM!", 0.78, 0.4, 44, [0.1, "ffe14a", "bigboom"]],
			["say", "This is it. Let's end the robot uprising!", 0.42, 0.88, 0.6, [0.3, 0.42]]]}]},
]


## The page after the last level is won
const CLOSING := {"title": "The last spark", "panels": [
	{"pic": "7a", "shape": [0, 0, 1, 0, 1, 0.28, 0, 0.31], "words": [
		["box", "The base has fallen. The uprising is over.", 0.3, 0.13, 0.56],
		["say", "Mission complete. I'm coming home.", 0.74, 0.86, 0.44, [0.76, 0.5]]]},
	{"pic": "7b", "shape": [0, 0.31, 0.58, 0.293, 0.54, 0.6, 0, 0.6], "words": [
		["sfx", "HOORAY!", 0.5, 0.4, 36, [-0.08, "ffe14a", "good"]]]},
	{"pic": "7c", "shape": [0.58, 0.293, 1, 0.28, 1, 0.6, 0.54, 0.6], "words": [
		["say", "Welcome home, pilot. You saved us all.", 0.52, 0.86, 0.38, [0.5, 0.66]]]},
	{"pic": "7d", "shape": [0, 0.6, 1, 0.6, 1, 1, 0, 1], "words": [
		["box", "But out in the ruins...", 0.2, 0.1, 0.5],
		["sfx", "BZZT!", 0.17, 0.42, 34, [-0.12, "8ff0ff", "weak"]],
		["box", "As long as there is electricity in a microchip, are we ever really safe?", 0.5, 0.88, 0.94]]}]}


## The page that comes before this level, or -1
static func before(level: String) -> int:
	for i in PAGES.size():
		if PAGES[i].before == level:
			return i
	return -1
