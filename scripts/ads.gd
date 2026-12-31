class_name Ads extends Node
## The ads: a full-screen one after an area, and one that you may watch to be revived. The IDs are in ads.cfg.
##
## Ads are only in the Android app. Everywhere else, without a connection, or when Google has no ad to show, ready()
## is false and the game goes on without them. Nothing in the game ever waits for an ad to load.
##
## It talks to the Android libraries in addons/admob_export. Their functions and signals are the ones of Poing
## Studios' AdMob plugin for Godot, which has an iPhone version with the same names.

signal privacy_changed           ## whether this player must be able to change their ad choices

enum {BREAK, REVIVE}

const CFG := "res://ads.cfg"
const TEST_IDS := {              ## Google's own, for anyone to test with
	"app_id": "ca-app-pub-3940256099942544~3347511713",
	"area_break": "ca-app-pub-3940256099942544/1033173712",
	"revive": "ca-app-pub-3940256099942544/5224354917",
}
const KEEP := 55.0 * 60.0        ## seconds that a loaded ad stays good. Google says an hour
const RETRY := 20.0              ## seconds before another try when none could be loaded. It doubles each time
const RETRY_MOST := 600.0
const LEAD := 1.2                ## seconds between the page that announces an ad and the ad, so that no thumb taps it by accident
const PATIENCE := 6.0            ## seconds for an ad to open before the game goes on without it
const LONGEST := 90.0            ## the same for one that opened but never says that it closed. The game stands still under an ad, so this rarely counts
const GRACE := 0.5               ## seconds after an ad closes in which its reward may still arrive
const REQUIRED := 2              ## what the libraries call a consent that is still needed, and one that isn't or was given
const SETTLED := [1, 3]

## One kind of ad
class Slot:
	var plugin: Object
	var word := ""                ## how its signals start
	var unit := ""
	var uid := -1                 ## the ad that is loading or loaded
	var loading := false
	var loaded := false
	var age := 0.0
	var wait := 0.0
	var delay := RETRY
	# The one on the screen
	var shown := -1               ## or the last one that was
	var busy := false
	var done := Callable()        ## called with true when the ad was watched, or false
	var lead := 0.0
	var patience := 0.0
	var grace := 0.0
	var closed := false
	var earned := false

static var stand_ins := {}       ## tests put objects here that act like the Android libraries

var idle := false                ## nobody is in the middle of a fight or an ad, so a question about privacy may come up
var muted := false:
	set(on):
		muted = on
		if _started:
			_mobile.set_app_muted(on)
var _slots: Array[Slot] = []
var _mobile: Object
var _consent: Object
var _forms: Object
var _form := -1                  ## the question about privacy that waits to be shown
var _started := false            ## the ads are switched on
var _asking := false
var _consent_wait := 0.0
var _consent_delay := RETRY


func _ready() -> void:
	_mobile = _library("PoingGodotAdMob")
	_consent = _library("PoingGodotAdMobConsentInformation")
	_forms = _library("PoingGodotAdMobUserMessagingPlatform")
	var parts: Array[Object] = [_library("PoingGodotAdMobInterstitialAd"), _library("PoingGodotAdMobRewardedAd")]
	if null in [_mobile, _consent, _forms] + parts:
		_mobile = null
		return
	for i in 2:
		var s := Slot.new()
		s.plugin = parts[i]
		s.word = ["on_interstitial_ad_", "on_rewarded_ad_"][i]
		s.unit = _id(["area_break", "revive"][i], OS.is_debug_build())
		_slots.append(s)
		_listen(s)
	# Deferred, so that everything happens between two frames of the game
	_mobile.connect("on_initialization_complete", _on_started, CONNECT_DEFERRED)
	_consent.connect("on_consent_info_updated_success", _on_consent_known, CONNECT_DEFERRED)
	_consent.connect("on_consent_info_updated_failure", _settle.unbind(1), CONNECT_DEFERRED)
	_forms.connect("on_consent_form_load_success_listener", func(uid: int) -> void: _form = uid, CONNECT_DEFERRED)
	_forms.connect("on_consent_form_load_failure_listener", _settle.unbind(1), CONNECT_DEFERRED)
	_forms.connect("on_consent_form_dismissed", _settle.unbind(2), CONNECT_DEFERRED)
	_ask()


func _library(n: String) -> Object:
	if stand_ins.has(n):
		return stand_ins[n]
	return Engine.get_singleton(n) if Engine.has_singleton(n) else null


# ---- The IDs

static func _setting(section: String, key: String, other: Variant) -> Variant:
	var cfg := ConfigFile.new()
	return cfg.get_value(section, key, other) if cfg.load(CFG) == OK else other


static func _id(key: String, practice: bool) -> String:
	var own: String = String(_setting("android", key, "")).strip_edges()
	return own if own != "" and not practice else TEST_IDS[key]


static func app_id() -> String:
	return _id("app_id", false)


## Whether the app shows test ads: a test build, or one without all of the IDs
static func is_practice(debug: bool) -> bool:
	return debug or TEST_IDS.keys().any(func(key: String) -> bool: return _id(key, false) == TEST_IDS[key])


# ---- Asking for consent, which Europe and some other places require before the first ad

func _ask() -> void:
	_asking = true
	_consent.update({"tag_for_under_age_of_consent": false, "consent_debug_settings": null})


func _on_consent_known() -> void:
	if _consent.get_consent_status() == REQUIRED and _consent.get_is_consent_form_available():
		_forms.load_consent_form()
	else:
		_settle()


## The answer is in, or there is no way to get one now. An answer from an earlier day still counts.
func _settle() -> void:
	_asking = false
	privacy_changed.emit()
	if _started:
		return
	if _consent.get_consent_status() in SETTLED or is_practice(OS.is_debug_build()):
		_mobile.initialize()
	else:
		_consent_wait = _consent_delay
		_consent_delay = minf(RETRY_MOST, _consent_delay * 2.0)


func has_privacy_choices() -> bool:
	return _mobile != null and _consent.get_privacy_options_requirement_status() == REQUIRED


func open_privacy_choices() -> void:
	if _mobile:
		_forms.show_privacy_options_form()


func _on_started(_status: Dictionary) -> void:
	if _started:
		return
	_mobile.set_request_configuration({
		"max_ad_content_rating": _setting("audience", "max_rating", "T"),
		"tag_for_child_directed_treatment": int(_setting("audience", "for_children", false)),
		"tag_for_under_age_of_consent": -1,
	}, PackedStringArray())
	_started = true
	_mobile.set_app_muted(muted)


# ---- Loading and showing

func _listen(s: Slot) -> void:
	var on := func(what: String, act: Callable) -> void: s.plugin.connect(s.word + what, act, CONNECT_DEFERRED)
	on.call("loaded", func(uid: int) -> void:
		if uid == s.uid:
			s.loading = false
			s.loaded = true
			s.age = 0.0
			s.delay = RETRY)
	on.call("failed_to_load", func(uid: int, _error: Dictionary) -> void:
		if uid == s.uid:
			s.loading = false
			s.wait = s.delay
			s.delay = minf(RETRY_MOST, s.delay * 2.0))
	on.call("showed_full_screen_content", func(uid: int) -> void:
		if uid == s.shown:
			s.patience = LONGEST)
	on.call("failed_to_show_full_screen_content", func(uid: int, _error: Dictionary) -> void:
		if uid == s.shown:
			_finish(s, false))
	on.call("dismissed_full_screen_content", func(uid: int) -> void:
		if uid == s.shown:
			s.closed = true
			s.grace = GRACE
			if s.earned or s == _slots[BREAK]:
				_finish(s, true))
	if s.word == "on_rewarded_ad_":
		on.call("user_earned_reward", func(uid: int, _reward: Dictionary) -> void:
			if uid == s.shown:
				s.earned = true
				if s.closed:
					_finish(s, true))


func ready_for(kind: int) -> bool:
	return kind < _slots.size() and _slots[kind].loaded and not _slots[kind].busy


## Show an ad that is ready. done is called with true once it was watched, and with false if it wasn't or couldn't be
## shown. After a false, a true can still follow, if the ad was only very slow.
func play(kind: int, done: Callable) -> void:
	if not ready_for(kind):
		done.call(false)
		return
	var s := _slots[kind]
	s.shown = s.uid
	s.loaded = false
	s.busy = true
	s.done = done
	s.lead = LEAD
	s.patience = PATIENCE
	s.grace = 0.0
	s.closed = false
	s.earned = false


func _finish(s: Slot, watched: bool) -> void:
	s.busy = false
	s.lead = 0.0
	s.patience = 0.0
	s.grace = 0.0
	var done := s.done
	if watched:
		s.done = Callable()
	if done.is_valid():
		done.call(watched)


func _process(dt: float) -> void:
	if _mobile == null:
		return
	dt = minf(dt, 0.1)   # the time under an ad doesn't count, because the game stood still
	if _form >= 0 and idle:
		_forms.show(_form)
		_form = -1
	if not _started:
		if not _asking and _consent_wait > 0.0:
			_consent_wait -= dt
			if _consent_wait <= 0.0:
				_ask()
		return
	for s in _slots:
		_step(s, dt)


func _step(s: Slot, dt: float) -> void:
	if s.lead > 0.0:
		s.lead -= dt
		if s.lead <= 0.0:
			s.plugin.show(s.shown)
		return
	if s.grace > 0.0:
		s.grace -= dt
		if s.grace <= 0.0:
			_finish(s, false)
		return
	if s.patience > 0.0:
		s.patience -= dt
		if s.patience <= 0.0:
			_finish(s, false)
		return
	s.age += dt
	if s.loaded and s.age > KEEP:
		s.loaded = false
	if s.loaded or s.loading:
		return
	s.wait -= dt
	if s.wait <= 0.0:
		s.loading = true
		s.uid = s.plugin.create()
		s.plugin.load(s.unit, {"mediation_extras": {}, "extras": {}, "google_request_agent": "Godot-PoingStudios-5.1.0"}, PackedStringArray(), s.uid)
