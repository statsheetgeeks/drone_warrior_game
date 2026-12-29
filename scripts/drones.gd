class_name Drones extends RefCounted
## Every drone in the game, yours and the enemy's. They all fly by the same rules, so a new drone to collect
## is a new entry here plus a picture with the same name in /art/sprites. An upgrade changes one of the numbers.
##   hp        hits it can take                    r         its size, as a radius
##   ahead, sideways, backward                     top speed in each direction, in units per second
##   push      how quickly it speeds up and stops  turn      how fast the nose turns, in radians per second
##   sight     how close an enemy must be to fire  reload    seconds between shots
##   bullet    how fast its bullets fly            guns      how far each gun is from the middle
##   rotors    where the blades spin: [x, y, length]

const KINDS := {
	# The flying numbers are the ones from US Air's Open Sky
	"kestrel": {
		"name": "Kestrel", "hp": 4, "r": 16.0,
		"ahead": 215.0, "sideways": 150.0, "backward": 95.0, "push": 640.0, "turn": 7.5,
		"sight": 430.0, "reload": 1.0 / 9.0, "bullet": 520.0, "guns": [-5.6, 5.6], "nose": 25.0,
		"rotors": [[-18, -13, 10], [18, -13, 10], [-17, 16, 10], [17, 16, 10]],
	},
	"stinger": {
		"name": "Stinger", "hp": 4, "r": 16.0,
		"ahead": 150.0, "sideways": 150.0, "backward": 150.0, "push": 450.0, "turn": 5.0,
		"sight": 250.0, "reload": 2.3, "bullet": 118.0, "guns": [0.0], "nose": 16.0,
		"rotors": [[-15, -5, 8], [15, -5, 8], [0, 17, 8]],
	},
}
