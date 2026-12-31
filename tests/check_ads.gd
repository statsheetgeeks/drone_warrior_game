extends "res://tests/check_settings.gd"
## Checks the ads, with stand-ins for Google's libraries that answer the way the real ones do: the break after an
## area, the revive, and that the game goes on without ads, without a connection, or with an ad that goes wrong.
##   godot --path . --resolution 720x1560 --fixed-fps 60 --script res://tests/check_ads.gd -- /folder/for/pictures

class Mobile:
	signal on_initialization_complete(status: Dictionary)
	var config := {}
	var muted := false
	func initialize() -> void: on_initialization_complete.emit({})
	func set_request_configuration(c: Dictionary, _ids: PackedStringArray) -> void: config = c
	func set_app_muted(on: bool) -> void: muted = on

class Consent:
	signal on_consent_info_updated_success
	signal on_consent_info_updated_failure(error: Dictionary)
	var status := 1
	var offline := false
	func update(_request: Dictionary) -> void:
		if offline:
			on_consent_info_updated_failure.emit({})
		else:
			on_consent_info_updated_success.emit()
	func get_consent_status() -> int: return status
	func get_is_consent_form_available() -> bool: return status == 2
	func get_privacy_options_requirement_status() -> int: return 2 if status == 3 else 1

class Forms:
	signal on_consent_form_load_success_listener(uid: int)
	signal on_consent_form_load_failure_listener(error: Dictionary)
	signal on_consent_form_dismissed(uid: int, error: Dictionary)
	var shown := 0
	var options := 0
	func load_consent_form() -> void: on_consent_form_load_success_listener.emit(0)
	func show(_uid: int) -> void: shown += 1
	func show_privacy_options_form() -> void: options += 1

## how: what the next ad does. "ok", "skip" (closed before the end), "late" (the reward comes after it closes), "broken" or "silent"
class Format:
	signal on_interstitial_ad_loaded(uid: int)
	signal on_interstitial_ad_failed_to_load(uid: int, error: Dictionary)
	signal on_interstitial_ad_showed_full_screen_content(uid: int)
	signal on_interstitial_ad_failed_to_show_full_screen_content(uid: int, error: Dictionary)
	signal on_interstitial_ad_dismissed_full_screen_content(uid: int)
	signal on_rewarded_ad_loaded(uid: int)
	signal on_rewarded_ad_failed_to_load(uid: int, error: Dictionary)
	signal on_rewarded_ad_showed_full_screen_content(uid: int)
	signal on_rewarded_ad_failed_to_show_full_screen_content(uid: int, error: Dictionary)
	signal on_rewarded_ad_dismissed_full_screen_content(uid: int)
	signal on_rewarded_ad_user_earned_reward(uid: int, reward: Dictionary)
	var word := ""
	var how := "ok"
	var offline := false
	var made := 0
	var loads: Array[String] = []
	var shown: Array[int] = []
	func _init(w: String) -> void: word = w
	func say(what: String, args: Array) -> void: callv("emit_signal", ["on_%s_ad_%s" % [word, what]] + args)
	func create() -> int:
		made += 1
		return made - 1
	func load(unit: String, _request: Dictionary, _words: PackedStringArray, uid: int) -> void:
		loads.append(unit)
		if offline:
			say("failed_to_load", [uid, {}])
		else:
			say("loaded", [uid])
	func show(uid: int) -> void:
		shown.append(uid)
		if how == "broken":
			say("failed_to_show_full_screen_content", [uid, {}])
		if how in ["broken", "silent"]:
			return
		say("showed_full_screen_content", [uid])
		if word == "rewarded" and how == "ok":
			say("user_earned_reward", [uid, {}])
		say("dismissed_full_screen_content", [uid])
		if how == "late":
			say("user_earned_reward", [uid, {}])

var mobile: Mobile
var consent: Consent
var forms: Forms
var breaks: Format
var rewards: Format


func _restart(status := 1, offline := false) -> void:
	if main:
		main.free()
	mobile = Mobile.new()
	consent = Consent.new()
	consent.status = status
	consent.offline = offline
	forms = Forms.new()
	breaks = Format.new("interstitial")
	rewards = Format.new("rewarded")
	breaks.offline = offline
	rewards.offline = offline
	Ads.stand_ins = {"PoingGodotAdMob": mobile, "PoingGodotAdMobConsentInformation": consent, "PoingGodotAdMobUserMessagingPlatform": forms,
		"PoingGodotAdMobInterstitialAd": breaks, "PoingGodotAdMobRewardedAd": rewards}
	await _open()


func _fight(id: String) -> void:
	main.level_id = id
	main.start_level()
	await wait(170)
	assert(main.state == main.State.PLAY and main.world.time > 0.0)


func _win(id: String) -> void:
	await _fight(id)
	main.world._win()
	await wait(140)


func _lose(id: String) -> void:
	await _fight(id)
	await _fall()


func _fall() -> void:
	main.world.you.safe = 0.0
	main.world._hurt(main.world.you, 9999, main.world.you.pos)
	await wait(140)


func _revive_button() -> bool:
	return main.state == main.State.FAILED and find_button("failed", "Watch an ad to revive").is_visible_in_tree()


func _run() -> void:
	await process_frame
	RenderingServer.render_loop_enabled = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://drone_warrior.cfg"))
	assert(range(1, 21).all(func(a: int) -> bool: return Story.ends_area("%d-5" % a)))
	assert(Story.ids().filter(Story.ends_area).size() == 20)

	# A release uses our own IDs, and a test build never does
	var ours: Array = ["app_id", "area_break", "revive"].map(func(key: String) -> String: return Ads._id(key, false))
	assert(ours[0].count("~") == 1 and ours[1].count("/") == 1 and ours[2].count("/") == 1 and ours[1] != ours[2])
	assert(ours.all(func(id: String) -> bool: return id.begins_with(ours[0].get_slice("~", 0))) and not Ads.is_practice(false))
	assert(Ads._id("revive", true) == Ads.TEST_IDS.revive)

	# With ads: a break after an area and nowhere else
	await _restart()
	assert(mobile.config.max_ad_content_rating == "T" and mobile.config.tag_for_child_directed_treatment == 0)
	assert(breaks.loads == [Ads.TEST_IDS.area_break] and rewards.loads == [Ads.TEST_IDS.revive])
	await _win("1-4")
	assert(main.state == main.State.CLEARED and breaks.shown.is_empty())
	await _win("1-5")
	assert(main.state == main.State.AD and breaks.shown.is_empty() and main.times.has("1-5"))
	await shot("1-break")
	main._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert(main.state == main.State.AD)
	await wait(90)
	assert(main.state == main.State.CLEARED and breaks.shown == [0] and breaks.loads.size() == 2)
	await shot("2-after-break")
	await _win("21-6")
	assert(main.state == main.State.COMIC and breaks.shown.size() == 1)
	for how: String in ["broken", "silent"]:
		breaks.how = how
		await _win("2-5")
		await wait(90 if how == "broken" else 450)
		assert(main.state == main.State.CLEARED, how)
	assert(breaks.shown.size() == 3)

	# The revive: once in each try, with full health, in the same fight
	await _lose("1-5")
	assert(_revive_button())
	await shot("3-offer")
	var fight: World = main.world
	var wave := fight.wave
	await press("failed", "Watch an ad to revive")
	await shot("4-revive-ad")
	await wait(90)
	assert(main.state == main.State.PLAY and main.world == fight and not fight.lost and fight.wave == wave)
	assert(fight.you.hp == 100 and fight.crafts.count(fight.you) == 1 and fight.crafts[0] == fight.you)
	await shot("5-back")
	await wait(170)
	assert(fight.time > 0.0 and fight.you.safe > 0.0)
	# The thumbs still work
	var before := fight.you.pos
	touch(0, Vector2(80, 600), true)
	await wait(2)
	slide(0, Vector2(120, 600))
	await wait(40)
	touch(0, Vector2(120, 600), false)
	assert(fight.you.pos.distance_to(before) > 15.0)
	await _fall()
	assert(main.state == main.State.FAILED and not _revive_button())
	await shot("6-only-once")
	await press("failed", "Try again")
	await wait(170)
	await _fall()
	assert(_revive_button())   # a new try
	# A reward that comes just after the ad closes counts, an ad that is closed early or never opens doesn't
	rewards.how = "late"
	await press("failed", "Watch an ad to revive")
	await wait(90)
	assert(main.state == main.State.PLAY)
	for how: String in ["skip", "broken", "silent"]:
		rewards.how = how
		await _lose("1-2")
		await press("failed", "Watch an ad to revive")
		await wait(150 if how != "silent" else 480)
		assert(main.state == main.State.FAILED and main.world.lost, how)
		await shot("7-" + how)
		assert(not _revive_button(), how)   # the next ad needs time to load, so it is for the next try
	# The base can be won after a revive
	rewards.how = "ok"
	await _lose("21-6")
	await press("failed", "Watch an ad to revive")
	await wait(260)
	assert(main.state == main.State.PLAY and main.world.siege.stage == Siege.Stage.TURRETS)
	# An ad that got too old isn't offered, and a new one is loaded
	main.start_level()
	var had := rewards.made
	main.ads._slots[Ads.REVIVE].age = Ads.KEEP
	await wait(5)
	assert(rewards.made == had + 1)
	# The sound switch counts for the ads as well
	main._show(main.State.PAUSED)
	await wait(5)
	await press("paused", "Sound: on")
	assert(mobile.muted)
	await press("paused", "Sound: off")

	# No connection: no break, no offer, and it keeps trying, less and less often
	await _restart(1, true)
	await _win("1-5")
	assert(main.state == main.State.CLEARED and breaks.shown.is_empty())
	await _lose("1-5")
	assert(main.state == main.State.FAILED and not _revive_button())
	await wait(60 * 50)
	assert(rewards.loads.size() in [2, 3, 4])
	rewards.offline = false
	await wait(60 * 90)
	assert(not _revive_button())   # nothing moves on a page that is already open
	await _lose("1-5")
	assert(_revive_button())

	# Europe: the question comes first, and not in the middle of a fight. The ads start after the answer.
	await _restart(2)
	assert(forms.shown == 1 and rewards.loads.is_empty())
	consent.status = 3
	forms.on_consent_form_dismissed.emit(0, {})
	await wait(5)
	assert(rewards.loads.size() == 1)
	await press("title", "Settings")
	await shot("8-settings")
	await press("settings", "Ad privacy choices")
	assert(forms.options == 1)

	# A computer or a phone without the libraries
	main.free()
	Ads.stand_ins = {}
	await _open()
	await _win("1-5")
	assert(main.state == main.State.CLEARED)
	await _lose("1-5")
	assert(not _revive_button())
	print("The ads work")
	quit()
