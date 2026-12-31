extends Node
## Plays the sounds, and makes the phone vibrate. Each sound is a WAV file in /audio.

## The shortest time allowed between two plays of the same sound, so that busy moments don't get harsh
const GAP := {"gun": 0.1, "hit": 0.05, "weak": 0.06, "cannon": 0.1, "step": 0.12, "boom": 0.04, "bigboom": 0.04, "hurt": 0.1, "good": 0.1, "warn": 0.3}

var buzz_on := true
var _players := {}
var _last := {}


func _ready() -> void:
	AudioServer.set_bus_volume_db(0, 6.0)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for n: String in GAP.keys() + ["rotor"]:
		var a := AudioStreamPlayer.new()
		var wav: AudioStreamWAV = load("res://audio/%s.wav" % n)
		if n == "rotor":
			wav = wav.duplicate()
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_end = roundi(wav.get_length() * wav.mix_rate)
		a.stream = wav
		a.max_polyphony = 1 if n == "rotor" else 4
		add_child(a)
		_players[n] = a


## quiet is 0 for a sound close by, up to 1 for one that is too far away to hear
func play(n: String, quiet := 0.0) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if quiet < 1.0 and now - _last.get(n, -1.0) >= GAP[n]:
		_last[n] = now
		_players[n].volume_db = -24.0 * quiet
		_players[n].play()


## Your rotors hum while you fly, and higher when you fly faster.
func rotor(on: bool, speed := 0.0) -> void:
	var a: AudioStreamPlayer = _players.rotor
	if on and not a.playing:
		a.play()
	a.stream_paused = not on
	a.pitch_scale = 0.9 + 0.35 * speed


func set_on(on: bool) -> void:
	AudioServer.set_bus_mute(0, not on)


## Vibrate for this many milliseconds, unless it is switched off in the settings.
func buzz(ms: int) -> void:
	if buzz_on:
		Input.vibrate_handheld(ms)
