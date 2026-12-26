extends Node
## The ads a player can choose to watch for coins, and never sees otherwise. Google's part is in
## addons/nova_ads, and only in an Android app that was built with it. Where there are no ads,
## nobody can earn a coin, so hints cost nothing there.

enum { EARNED, CLOSED, NONE }

## The place for the ad comes from project.godot, under [ads]. That is Google's test ad in every
## build without the feature "store", so a build for trying things out can't ask for a real one.
const UNIT := "ads/rewarded"
const APP := "ads/app"
## Whether every player is treated as a child: no advertising id, and nothing personal.
const CHILDREN := "ads/for_children"

var _google: Object
var _pretend := OS.get_environment("NOVA_ADS")
var _ended := Callable()


func _ready() -> void:
	if not Engine.has_singleton("NovaAds"):
		return
	_google = Engine.get_singleton("NovaAds")
	_google.connect("ended", _on_ended)
	_google.call(
		"setUp", _setting(APP), _setting(UNIT), bool(ProjectSettings.get_setting_with_override(CHILDREN))
	)


func _setting(name_: String) -> String:
	return str(ProjectSettings.get_setting_with_override(name_))


func here() -> bool:
	return _google != null or _pretend != ""


## An ad may be asked for soon. Nothing of Google's runs before this, so it can't slow the start.
func prepare() -> void:
	if _google:
		_google.call("prepare")


## Gets an ad, shows it, and tells `ended` what came of it.
func watch(ended: Callable) -> void:
	_ended = ended
	if _google:
		_google.call("watch")
	else:
		get_tree().create_timer(0.3).timeout.connect(_on_ended.bind(_pretend))


## He doesn't want it any more. An ad that is still on its way won't come up.
func stop() -> void:
	_ended = Callable()
	if _google:
		_google.call("stop")


func _on_ended(why: String) -> void:
	var what: int = {"earned": EARNED, "closed": CLOSED}.get(why, NONE)
	# Whatever the screen does by now, what he watched to the end is his.
	if what == EARNED:
		Game.earn()
	var ended := _ended
	_ended = Callable()
	if ended.is_valid():
		ended.call(what)


## Some countries let a player change what he agreed to about ads.
func has_choices() -> bool:
	return _google != null and bool(_google.call("hasChoices"))


func choices() -> void:
	_google.call("choices")
