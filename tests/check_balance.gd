extends SceneTree
## How often a stand-in player wins whole head-to-head matches, against what the rating of each opponent promises:
## about 5 or 6 of 10 against an easy one, 3 or 4 against a medium one, and 2 against a hard one.
##   godot --headless --path . --script res://tests/check_balance.gd
## Add  -- gnat  for one opponent, 20  for that many matches in every arena, or  reload=0.5  to try out another number.

const TICK := 1.0 / 60.0
const PROMISE := {"Easy": [0.46, 0.64], "Medium": [0.27, 0.45], "Hard": [0.13, 0.27]}
var bad := 0


func _init() -> void:
	var only: Array[String] = []
	var tries := {}
	var each := 10
	for a in OS.get_cmdline_user_args():
		if a.is_valid_int():
			each = int(a)
		elif "=" in a:
			tries[a.get_slice("=", 0)] = str_to_var(a.get_slice("=", 1))
		else:
			only.append(a)
	for r in Rivals.LIST:
		if only.is_empty() or r.id in only:
			_matches(r.id, each, tries)
	print("ALL GOOD" if bad == 0 else "%d PROBLEMS" % bad)
	quit(bad)


func _matches(id: String, each: int, tries: Dictionary) -> void:
	var won := 0
	var rounds := 0
	var kills := 0
	var time := 0.0
	var line := ""
	for arena: String in Duel.ARENAS:
		var here := 0
		for n in each:
			var duel := Duel.new(id, Duel.load_arena(arena))
			duel.rival = _with(duel.rival, tries)
			while not duel.over():
				var w := duel.next_round(n * 97 + duel.round_number * 31 + 7)
				w.you.brain = PhonePilot.new(w.rng)
				while not w.won and not w.lost and w.time < 180.0:
					w.step(TICK)
				duel.score()
				rounds += 1
			here += int(duel.yours > duel.theirs)
			kills += duel.yours
			time += duel.time
		won += here
		line += " %s %d" % [arena, here]
	var part := float(won) / (each * Duel.ARENAS.size())
	var level: String = Rivals.find(id).level
	var good: bool = part >= PROMISE[level][0] and part <= PROMISE[level][1]
	print("%s %s (%s): wins %.1f of 10 matches, %d%% of rounds, %d s a round. Of %d:%s" % ["ok    " if good else "WRONG ", id, level, part * 10.0, 100.0 * kills / rounds, time / rounds, each, line])
	bad += int(not good)


## The same opponent with some numbers changed
func _with(rival: Dictionary, tries: Dictionary) -> Dictionary:
	var out := rival.duplicate(true)
	var body := "robot" if rival.has("robot") else "drone"
	for k: String in tries:
		if rival.has(k):
			out[k] = tries[k]
		else:
			if not out.has(body):
				out[body] = {}
			out[body][k] = tries[k]
	return out
