extends Node
## What the player has set, kept on this device, apart from the save.

signal changed

const FILE := "user://settings.cfg"

class Quality:
	## How sharp: points of the picture for each point of the screen.
	var scale := 1.0
	var msaa := Viewport.MSAA_2X
	var dust := 110
	## Stone without its bumps, and nothing that mirrors.
	var lite := false
	## Polished floors that mirror what stands on them.
	var full := false

	func _init(s: float, m: Viewport.MSAA, d: int, l := false, f := false) -> void:
		scale = s
		msaa = m
		dust = d
		lite = l
		full = f

## Points along the short side of the picture that are always enough.
const MOST := 1080.0
const NAMES := ["low", "medium", "high"]
## The same rooms at three weights, from what any phone can carry to all there is.
var levels: Array[Quality] = [
	Quality.new(0.7, Viewport.MSAA_DISABLED, 40, true),
	Quality.new(0.85, Viewport.MSAA_2X, 110),
	Quality.new(1.0, Viewport.MSAA_4X, 220, false, true),
]

var sound := true
var music := 0.8
var effects := 0.8
var voice := 1.0
## Whether anyone speaks at all: the storyteller, the guide and the people he meets.
var speech := true
## -1 is automatic.
var picture := -1
## What automatic came down to here.
var found := -1
var buzz := true
var touch := false
## On a touch screen: tap where to go, in place of the joystick.
var tap := false


func _ready() -> void:
	touch = DisplayServer.is_touchscreen_available()
	if OS.has_feature("web"):
		touch = Page.is_true("matchMedia('(pointer: coarse)').matches")
	if OS.has_environment("NOVA_TOUCH"):
		touch = true
	var file := ConfigFile.new()
	if file.load(FILE) == OK:
		sound = file.get_value("sound", "on", sound)
		music = clampf(file.get_value("sound", "music", music), 0, 1)
		effects = clampf(file.get_value("sound", "effects", effects), 0, 1)
		voice = clampf(file.get_value("sound", "voice", voice), 0, 1)
		speech = file.get_value("sound", "speech", speech)
		picture = clampi(file.get_value("picture", "level", picture), -1, 2)
		found = clampi(file.get_value("picture", "carries", found), -1, 2)
		buzz = file.get_value("touch", "buzz", buzz)
		tap = file.get_value("touch", "tap", tap)
	if found < 0:
		found = 1 if touch or OS.has_feature("web") else 2
	apply()


func save() -> void:
	var file := ConfigFile.new()
	file.set_value("sound", "on", sound)
	file.set_value("sound", "music", music)
	file.set_value("sound", "effects", effects)
	file.set_value("sound", "voice", voice)
	file.set_value("sound", "speech", speech)
	file.set_value("picture", "level", picture)
	file.set_value("picture", "carries", found)
	file.set_value("touch", "buzz", buzz)
	file.set_value("touch", "tap", tap)
	file.save(FILE)
	apply()
	changed.emit()
	Page.tell("sound", sound)


func level() -> int:
	return found if picture < 0 else picture


func quality() -> Quality:
	return levels[level()]


func apply() -> void:
	var view := get_viewport()
	var q := quality()
	view.msaa_3d = q.msaa
	# More points than this nobody sees on a phone, and every one of them is heat.
	var short := minf(get_window().size.x, get_window().size.y)
	view.scaling_3d_scale = q.scale * (MOST / short if touch and short > MOST * 1.2 else 1.0)
	# Half of a very fast screen's pace, evenly, beats all of it now and then.
	var pace := DisplayServer.screen_get_refresh_rate()
	Engine.max_fps = roundi(pace / 2) if touch and pace > 100 else 0


## The picture is too slow here: one level down, and this device remembers it.
func lighter() -> void:
	if picture < 0 and found > 0:
		found -= 1
		save()


func shake(ms: int) -> void:
	if buzz and touch:
		Input.vibrate_handheld(ms)


## Which words fit this player's hands: 0 a keyboard, 1 the joystick, 2 tap to move.
func hands() -> int:
	return (2 if tap else 1) if touch else 0
