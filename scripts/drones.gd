class_name Drones extends RefCounted
## Every drone in the game, yours and the enemy's. They all fly by the same rules, so a new drone to collect
## is a new entry here plus a picture with the same name in /art/sprites. An upgrade changes one of the numbers.
##   hp        hits it can take                    r         its size, as a radius
##   ahead, sideways, backward                     top speed in each direction, in units per second
##   push      how quickly it speeds up and stops  turn      how fast the nose turns, in radians per second
##   sight     how close an enemy must be to fire  reload    seconds between shots
##   bullet    how fast its bullets fly            guns      how far each gun is from the middle
##   rotors    where the blades spin: [x, y, length]
## Head-to-head battles count health instead of hits:
##   armor     its health                          power     how much health each bullet takes
##   reach     how far its bullets fly             fan       the angle of each bullet in a shot
##   burst     shots in a row                      gap       seconds between the shots of a burst
##   charge    seconds of red beam before it fires

const KINDS := {
	# The flying numbers are the ones from US Air's Open Sky
	"kestrel": {
		"name": "Kestrel", "hp": 4, "r": 16.0,
		"ahead": 215.0, "sideways": 150.0, "backward": 95.0, "push": 640.0, "turn": 7.5,
		"sight": 430.0, "reload": 1.0 / 9.0, "bullet": 520.0, "guns": [-5.6, 5.6], "nose": 25.0,
		"rotors": [[-18, -13, 10], [18, -13, 10], [-17, 16, 10], [17, 16, 10]],
		"armor": 100, "power": 1,
	},
	"stinger": {
		"name": "Stinger", "hp": 4, "r": 16.0,
		"ahead": 150.0, "sideways": 150.0, "backward": 150.0, "push": 450.0, "turn": 5.0,
		"sight": 250.0, "reload": 2.3, "bullet": 118.0, "guns": [0.0], "nose": 16.0,
		"rotors": [[-15, -5, 8], [15, -5, 8], [0, 17, 8]],
	},
	# The head-to-head opponents. How each one thinks is in rivals.gd.
	"gnat": {
		"name": "Gnat", "hp": 3, "r": 13.0,
		"ahead": 250.0, "sideways": 215.0, "backward": 170.0, "push": 820.0, "turn": 6.5,
		"sight": 240.0, "reload": 0.34, "bullet": 270.0, "guns": [0.0], "nose": 16.0,
		"rotors": [[-13, -8, 7], [13, -8, 7], [-9, 13, 6], [9, 13, 6]],
		"armor": 60, "power": 9, "reach": 330.0,
	},
	"bulwark": {
		"name": "Bulwark", "hp": 10, "r": 23.0,
		"ahead": 128.0, "sideways": 105.0, "backward": 90.0, "push": 320.0, "turn": 2.6,
		"sight": 250.0, "reload": 1.25, "bullet": 235.0, "guns": [0.0], "nose": 26.0,
		"rotors": [[-23, -17, 11], [23, -17, 11], [-23, 17, 11], [23, 17, 11]],
		"armor": 165, "power": 9, "reach": 330.0, "fan": [-0.36, -0.18, 0.0, 0.18, 0.36], "noise": "cannon",
	},
	"mantis": {
		"name": "Mantis", "hp": 4, "r": 16.0,
		"ahead": 205.0, "sideways": 160.0, "backward": 120.0, "push": 640.0, "turn": 5.0,
		"sight": 290.0, "reload": 1.7, "bullet": 330.0, "guns": [-9.0, 9.0], "nose": 20.0,
		"rotors": [[-17, 2, 10], [17, 2, 10], [0, 20, 8]],
		"armor": 90, "power": 7, "reach": 400.0, "burst": 4, "gap": 0.1,
	},
	"longbow": {
		"name": "Longbow", "hp": 3, "r": 15.0,
		"ahead": 170.0, "sideways": 140.0, "backward": 130.0, "push": 480.0, "turn": 3.4,
		"sight": 620.0, "reload": 1.2, "bullet": 680.0, "guns": [0.0], "nose": 34.0,
		"rotors": [[-20, 4, 10], [20, 4, 10], [0, 20, 8]],
		"armor": 85, "power": 34, "reach": 760.0, "charge": 0.95, "noise": "cannon",
	},
	"viper": {
		"name": "Viper", "hp": 4, "r": 16.0,
		"ahead": 225.0, "sideways": 175.0, "backward": 125.0, "push": 760.0, "turn": 7.0,
		"sight": 380.0, "reload": 0.24, "bullet": 360.0, "guns": [-6.0, 6.0], "nose": 22.0,
		"rotors": [[-18, -9, 9], [18, -9, 9], [-15, 14, 9], [15, 14, 9]],
		"armor": 110, "power": 2, "reach": 430.0,
	},
}
