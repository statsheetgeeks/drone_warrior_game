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
## Some enemies in the story have a trick of their own:
##   plate     its front stops every other bullet    ram      health it takes when it flies into you
##   mend      health it repairs per second          mine     health one of its mines takes
##   lob       seconds its shot is in the air. It flies over walls and bursts where it lands
##   burst_r   how wide it bursts
##   shield    seconds that the shield it gives a friend lasts
##   brood     what it launches, how many at once    every    seconds between launches, or between mines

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
	# The enemies of the story. Each boss brings one drone that copies it and one that fills its gaps.
	# Gnat's: a small copy that comes in swarms, and a slow carrier that launches more of them
	"midge": {
		"name": "Midge", "hp": 1, "r": 10.0,
		"ahead": 182.0, "sideways": 150.0, "backward": 130.0, "push": 720.0, "turn": 6.0,
		"sight": 270.0, "reload": 1.6, "bullet": 190.0, "guns": [0.0], "nose": 12.0,
		"rotors": [[-10, 0, 7], [10, 0, 7]],
		"armor": 15, "power": 4, "reach": 300.0, "burst": 3, "gap": 0.16,
	},
	"hive": {
		"name": "Hive", "hp": 5, "r": 21.0,
		"ahead": 78.0, "sideways": 70.0, "backward": 70.0, "push": 260.0, "turn": 2.4,
		"sight": 330.0, "reload": 1.8, "bullet": 165.0, "guns": [0.0], "nose": 22.0,
		"rotors": [[0, -22, 9], [19, -11, 9], [19, 11, 9], [0, 22, 9], [-19, 11, 9], [-19, -11, 9]],
		"armor": 62, "power": 6, "reach": 360.0, "brood": "midge", "most": 2, "every": 7.0, "burst": 2, "gap": 0.3,
	},
	# Bulwark's: a smaller wall with a front plate, and a repair drone that stays behind it
	"buckler": {
		"name": "Buckler", "hp": 4, "r": 17.0,
		"ahead": 122.0, "sideways": 100.0, "backward": 85.0, "push": 340.0, "turn": 2.5,
		"sight": 260.0, "reload": 1.8, "bullet": 185.0, "guns": [0.0], "nose": 19.0,
		"rotors": [[-17, 3, 9], [17, 3, 9], [0, 19, 8]],
		"armor": 34, "power": 5, "reach": 275.0, "fan": [-0.3, 0.0, 0.3], "noise": "cannon", "plate": true,
	},
	"mender": {
		"name": "Mender", "hp": 2, "r": 14.0,
		"ahead": 165.0, "sideways": 145.0, "backward": 140.0, "push": 520.0, "turn": 5.0,
		"sight": 290.0, "reload": 1.7, "bullet": 190.0, "guns": [0.0], "nose": 14.0,
		"rotors": [[-14, -9, 8], [14, -9, 8], [-14, 11, 8], [14, 11, 8]],
		"armor": 28, "power": 4, "reach": 300.0, "mend": 6.0, "burst": 2, "gap": 0.25,
	},
	# Mantis's: a young ambusher, and a drone that sows mines where you want to go
	"nymph": {
		"name": "Nymph", "hp": 2, "r": 13.0,
		"ahead": 175.0, "sideways": 145.0, "backward": 115.0, "push": 600.0, "turn": 4.6,
		"sight": 290.0, "reload": 1.8, "bullet": 220.0, "guns": [0.0], "nose": 17.0,
		"rotors": [[-14, 3, 8], [14, 3, 8], [0, 16, 7]],
		"armor": 34, "power": 5, "reach": 360.0, "burst": 3, "gap": 0.15,
	},
	"sower": {
		"name": "Sower", "hp": 3, "r": 17.0,
		"ahead": 150.0, "sideways": 120.0, "backward": 110.0, "push": 420.0, "turn": 3.6,
		"sight": 290.0, "reload": 1.8, "bullet": 200.0, "guns": [0.0], "nose": 17.0,
		"rotors": [[-18, -10, 9], [18, -10, 9], [-13, 16, 8], [13, 16, 8]],
		"armor": 44, "power": 5, "reach": 310.0, "mine": 16, "most": 5, "every": 3.2, "burst": 2, "gap": 0.25,
	},
	# Longbow's: a light sniper, and a drone that charges, because a sniper wants you to keep your distance
	"dart": {
		"name": "Dart", "hp": 2, "r": 13.0,
		"ahead": 155.0, "sideways": 130.0, "backward": 125.0, "push": 440.0, "turn": 3.2,
		"sight": 520.0, "reload": 1.8, "bullet": 560.0, "guns": [0.0], "nose": 26.0,
		"rotors": [[-16, 4, 8], [16, 4, 8], [0, 16, 7]],
		"armor": 30, "power": 13, "reach": 640.0, "charge": 1.2, "noise": "cannon",
	},
	"hound": {
		"name": "Hound", "hp": 2, "r": 14.0,
		"ahead": 200.0, "sideways": 90.0, "backward": 80.0, "push": 380.0, "turn": 2.7,
		"sight": 0.0, "reload": 9.0, "bullet": 100.0, "guns": [0.0], "nose": 20.0,
		"rotors": [[-15, 8, 9], [15, 8, 9]],
		"armor": 22, "power": 0, "ram": 16,
	},
	# Viper's: a young ace, a heavy one that lobs its shots, and one that shields the others by hugging them
	"adder": {
		"name": "Adder", "hp": 3, "r": 14.0,
		"ahead": 188.0, "sideways": 150.0, "backward": 120.0, "push": 700.0, "turn": 6.0,
		"sight": 320.0, "reload": 1.6, "bullet": 255.0, "guns": [-4.5, 4.5], "nose": 18.0,
		"rotors": [[-15, -7, 8], [15, -7, 8], [0, 16, 7]],
		"armor": 42, "power": 2, "reach": 380.0, "burst": 3, "gap": 0.14,
	},
	"cobra": {
		"name": "Cobra", "hp": 5, "r": 22.0,
		"ahead": 118.0, "sideways": 95.0, "backward": 90.0, "push": 320.0, "turn": 2.6,
		"sight": 420.0, "reload": 2.2, "bullet": 220.0, "guns": [0.0], "nose": 24.0,
		"rotors": [[-22, -8, 10], [22, -8, 10], [-15, 19, 9], [15, 19, 9]],
		"armor": 64, "power": 18, "lob": 1.5, "burst_r": 66.0, "noise": "cannon",
	},
	"boa": {
		"name": "Boa", "hp": 3, "r": 17.0,
		"ahead": 170.0, "sideways": 145.0, "backward": 135.0, "push": 520.0, "turn": 5.0,
		"sight": 290.0, "reload": 1.7, "bullet": 200.0, "guns": [0.0], "nose": 16.0,
		"rotors": [[-16, -10, 8], [16, -10, 8], [0, 18, 8]],
		"armor": 40, "power": 4, "reach": 310.0, "burst": 2, "gap": 0.25, "shield": 4.0, "every": 5.0,
	},
}
