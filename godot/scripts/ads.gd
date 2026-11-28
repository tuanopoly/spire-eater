## The game's one ad: a rewarded video on the out-of-hearts card, on the iPhone only, through
## Google AdMob and the Poing Studios plugin in addons/admob. Tuan chose it on 2026-10-29.
## The web, Windows and Steam builds have no ads, and there `is_offered()` is false, so the
## card gives the three hearts for free as it did in 1.0.0.
##
## At start the game asks Google's consent tool first. It shows the EU form where the law
## needs it, and Apple's tracking prompt once AdMob's IDFA message is turned on under
## Privacy & messaging. Since 2.0.1 the ad SDK starts, and ads load, only once the consent
## tool says ads may be requested (`may_request`): after a consent error, with no form to
## show, or while the answer is still missing, there is no ad, and the out-of-hearts card
## offers only the free step back, as it does offline (security audit 2026-11-04).
class_name Ads
extends Node

## Google's own test unit for rewarded ads on iOS. It is safe to tap during development.
## Tapping real ads during testing breaks AdMob's rules, so set USE_TEST_ADS to true for any
## build that is only for testing, and to false for a release build. The 1.1 release build
## (2026-10-29) has real ads. This branch, `overhaul`, stays false; `overhaul-tf` is the same game with one commit setting it true, and every TestFlight build for Tuan comes from there.
const TEST_AD_UNIT := "ca-app-pub-3940256099942544/1712485313"
## The public copy has no real ad unit. The released game uses its own id here
const AD_UNIT := TEST_AD_UNIT
const USE_TEST_ADS := false
## After a failed load, the next try waits this long, so a phone with no signal does not ask
## over and over
const RETRY_SECONDS := 60.0

## The calls into Google's SDK, `GoogleSdk` on the iPhone. tools/check_saves.gd puts a fake in
## its place to play the consent steps headless.
var _sdk = null
var _ad = null
var _loading := false
## The SDK has been started. It starts once and is never stopped.
var _started := false
## The consent tool's last answer allows ad requests. A load that ends after it stops
## allowing them throws its ad away.
var _allowed := false
## A consent update is on its way, so a second one waits for it
var _updating := false
## Test option "ad": "ready" fakes a loaded ad with a two-second stand-in, "close" fakes one
## the player closes early, "fail" one that cannot show, and "none" a phone with no ad loaded. Only debug and Web test builds read options.
var _fake := ""
## A fake "close" or "fail" has used its ad, as a real one has, so the card shows why
var _fake_used := false


func _init(fake := "", sdk: Object = null) -> void:
	_fake = fake
	_sdk = sdk


func _ready() -> void:
	if _fake != "":
		return
	if _sdk == null:
		if OS.get_name() != "iOS":
			return
		_sdk = GoogleSdk.new()
	# A returning player whose answer the SDK kept from an earlier session gets ads at once,
	# offline too, as Google's own start-up does; everyone else waits for the update
	_settle()
	_update_consent()


## Asks Google's consent tool for the player's current answer, then settles the ads. It runs
## at start, and again while the answer is still UNKNOWN (a first launch with no signal):
## when the app comes back to the front and when the card looks for an ad (QA 2026-11-04).
func _update_consent() -> void:
	if _updating:
		return
	_updating = true
	_sdk.update_consent(
		func() -> void:
			# A form only shows where it is needed: the EU form in Europe, the tracking
			# message once per phone. The answer decides the ads after it closes
			if _sdk.form_available() and _sdk.consent_status() == ConsentInformation.ConsentStatus.REQUIRED:
				_sdk.show_consent_form(_updated)
			else:
				_updated(),
		# The status after an error is the one kept from the last session, or UNKNOWN
		_updated)


func _updated() -> void:
	_updating = false
	_settle()


## The answer is still missing, so asking again may find it.
func _answer_missing() -> bool:
	return _fake == "" and _sdk != null and not _allowed 		and _sdk.consent_status() == ConsentInformation.ConsentStatus.UNKNOWN


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and _answer_missing():
		_update_consent()


## Whether a consent status lets the game ask Google for ads: the player has answered the
## form, or lives where no answer is needed. It is the test Google's canRequestAds() makes;
## the plugin (Poing Studios, addons/admob) does not expose that call, only the status.
static func may_request(status: int) -> bool:
	return status == ConsentInformation.ConsentStatus.OBTAINED \
		or status == ConsentInformation.ConsentStatus.NOT_REQUIRED


## Reads the consent status again and starts or stops the ads to match.
func _settle() -> void:
	_allowed = may_request(_sdk.consent_status())
	if not _allowed:
		_drop_ad()
	elif not _started:
		_start()
	else:
		load_ad()


## Starts the ad SDK once ads may be requested, then loads the first ad.
func _start() -> void:
	if _started:
		return
	_started = true
	_sdk.start(load_ad)


## Throws away a loaded ad that has not been shown.
func _drop_ad() -> void:
	if _ad != null:
		_ad.destroy()
		_ad = null


## Whether this build has ads at all: the iPhone app, or a test with the "ad" option.
func is_offered() -> bool:
	return _fake != "" or _sdk != null or OS.get_name() == "iOS"


## Whether the card can offer "Watch ad" right now.
func is_ready() -> bool:
	if _fake != "":
		return _fake != "none" and not _fake_used
	return _ad != null


## Loads the next ad if ads may be requested and none is loaded or loading. The card calls
## it too, in case the last try failed while the phone had no signal.
func load_ad() -> void:
	if _answer_missing():
		_update_consent()
		return
	if _fake != "" or not _started or not _allowed or _ad != null or _loading:
		return
	_loading = true
	_sdk.load_ad(TEST_AD_UNIT if USE_TEST_ADS else AD_UNIT,
		func(ad) -> void:
			_loading = false
			# The player took consent back while it loaded
			if not _allowed:
				ad.destroy()
				return
			_ad = ad,
		func() -> void:
			_loading = false
			get_tree().create_timer(RETRY_SECONDS).timeout.connect(load_ad))


## Shows the ad. `done` gets "earned" once the player has watched long enough for the
## reward, "closed" if they closed it early, and "failed" if it could not show. It is called
## after the ad has closed, so the game never changes under the ad.
func show_ad(done: Callable) -> void:
	if _fake != "":
		_show_stand_in(done)
		return
	if _ad == null:
		done.call("failed")
		return
	var ad = _ad
	_ad = null
	var earned := [false]
	var callbacks := FullScreenContentCallback.new()
	callbacks.on_ad_dismissed_full_screen_content = func() -> void:
		ad.destroy()
		done.call("earned" if earned[0] else "closed")
		load_ad()
	callbacks.on_ad_failed_to_show_full_screen_content = func(_error: AdError) -> void:
		ad.destroy()
		done.call("failed")
		load_ad()
	ad.full_screen_content_callback = callbacks
	var on_reward := OnUserEarnedRewardListener.new()
	on_reward.on_user_earned_reward = func(_item: RewardedItem) -> void:
		earned[0] = true
	ad.show(on_reward)


## Whether the player's region needs a way back to Google's consent form, which the
## privacy sheet then offers.
func privacy_options_required() -> bool:
	if _fake != "" or _sdk == null:
		return false
	return _sdk.privacy_options_required()


## Shows Google's form again, so the player can change their consent answer. When it closes,
## the ad loaded under the old answer is thrown away, and a new one loads only if the new
## answer still allows ads.
func show_privacy_options() -> void:
	if _fake != "" or _sdk == null:
		return
	_sdk.show_privacy_options(func() -> void:
		_drop_ad()
		_settle())


## The test stand-in: a dark sheet for two seconds, like the 2026-10-05 ad break.
func _show_stand_in(done: Callable) -> void:
	if _fake in ["close", "fail"]:
		_fake_used = true
		done.call("closed" if _fake == "close" else "failed")
		return
	var layer := CanvasLayer.new()
	layer.layer = 80
	add_child(layer)
	var sheet := ColorRect.new()
	sheet.color = Color(0.06, 0.04, 0.07)
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(sheet)
	var words := Label.new()
	words.text = "Test ad"
	words.set_anchors_preset(Control.PRESET_FULL_RECT)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sheet.add_child(words)
	await get_tree().create_timer(2.0).timeout
	layer.queue_free()
	done.call("earned")


## Google's SDK through the Poing Studios plugin. Each call ends in a plain callback, so a
## stand-in for tests needs no plugin types.
class GoogleSdk:
	var _loader: RewardedAdLoader

	func consent_status() -> int:
		return UserMessagingPlatform.consent_information.get_consent_status()

	func form_available() -> bool:
		return UserMessagingPlatform.consent_information.get_is_consent_form_available()

	func update_consent(done: Callable, failed: Callable) -> void:
		UserMessagingPlatform.consent_information.update(ConsentRequestParameters.new(), done,
			func(_error: FormError) -> void: failed.call())

	func show_consent_form(done: Callable) -> void:
		UserMessagingPlatform.load_consent_form(
			func(form: ConsentForm) -> void:
				form.show(func(_error: FormError) -> void: done.call()),
			func(_error: FormError) -> void: done.call())

	func privacy_options_required() -> bool:
		return UserMessagingPlatform.consent_information.get_privacy_options_requirement_status() \
			== ConsentInformation.PrivacyOptionsRequirementStatus.REQUIRED

	func show_privacy_options(done: Callable) -> void:
		UserMessagingPlatform.show_privacy_options_form(func(_error: FormError) -> void: done.call())

	func start(done: Callable) -> void:
		# The game stops while the ad covers it, so no level clock or music runs underneath
		MobileAds.set_ios_app_pause_on_background(true)
		var on_init := OnInitializationCompleteListener.new()
		on_init.on_initialization_complete = func(_status: InitializationStatus) -> void:
			done.call()
		MobileAds.initialize(on_init)

	func load_ad(unit: String, loaded: Callable, failed: Callable) -> void:
		if _loader == null:
			_loader = RewardedAdLoader.new()
		var callback := RewardedAdLoadCallback.new()
		callback.on_ad_loaded = func(ad: RewardedAd) -> void: loaded.call(ad)
		callback.on_ad_failed_to_load = func(_error: LoadAdError) -> void: failed.call()
		_loader.load(unit, AdRequest.new(), callback)
