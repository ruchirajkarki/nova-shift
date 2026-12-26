class_name Panels
extends RefCounted
## What the main menu and the pause menu share: settings, and how to play.


## A screen over the menu, with its own way back.
static func panel(title: String, back: Callable) -> VBoxContainer:
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 4)
	var head := HBoxContainer.new()
	var name_ := Ui.heading(title, 26)
	name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_)
	var b := Ui.quiet_button("Back", back, 16)
	b.add_theme_color_override("font_color", Ui.WARM)
	head.add_child(b)
	all.add_child(head)
	return all


class Switch extends Button:
	var _words := ""

	func _init(words: String, on: bool, changed: Callable) -> void:
		_words = words
		toggle_mode = true
		button_pressed = on
		custom_minimum_size.y = 48
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		toggled.connect(changed)
		toggled.connect(func(_on: bool) -> void: queue_redraw())

	func _draw() -> void:
		var font := Ui.theme().default_font
		draw_string(font, Vector2(0, size.y / 2 + 6), _words, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Ui.CHALK)
		var r := Rect2(size.x - 50, size.y / 2 - 14, 48, 28)
		var on := button_pressed
		draw_style_box(
			Ui.box(Color(Look.EMBER, 0.45) if on else Color.TRANSPARENT, 6, Ui.AMBER if on else Color(Ui.CHALK, 0.35)), r
		)
		draw_style_box(
			Ui.box(Ui.WARM if on else Color(Ui.CHALK, 0.6), 3),
			Rect2(r.position + Vector2(25 if on else 5, 5), Vector2(18, 18))
		)


static func _volume(words: String, now: float, changed: Callable, ended := Callable()) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.custom_minimum_size.y = 46
	line.add_theme_constant_override("separation", 12)
	var name_ := Ui.label(words)
	name_.custom_minimum_size.x = 70
	line.add_child(name_)
	var bar := HSlider.new()
	bar.max_value = 1
	bar.step = 0.05
	bar.value = now
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_FILL
	line.add_child(bar)
	var number := Ui.label("", 15, Color(Ui.CHALK, 0.7))
	number.custom_minimum_size.x = 34
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(number)
	var say := func(v: float) -> void: number.text = "%d" % roundi(v * 100) if v > 0 else "Off"
	say.call(now)
	bar.value_changed.connect(func(v: float) -> void:
		say.call(v)
		changed.call(v))
	if ended.is_valid():
		bar.drag_ended.connect(func(_c: bool) -> void: ended.call())
	return line


## A few buttons in a row, one of them chosen.
static func _choice(names: Array[String], now: int, changed: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var mark := func(chosen: int) -> void:
		for i in names.size():
			var on := i == chosen
			var b: Button = row.get_child(i)
			var look := Ui.box(
				Ui.CHALK if on else Color.TRANSPARENT, 6, Ui.CHALK if on else Color(Ui.CHALK, 0.3)
			)
			for state: String in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(state, look)
			for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
				b.add_theme_color_override(c, Ui.PAPER if on else Ui.CHALK)
			b.add_theme_constant_override("outline_size", 0)
	for i in names.size():
		var b := Ui.quiet_button(names[i], func() -> void:
			mark.call(i)
			changed.call(i), 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
	mark.call(now)
	return row


static func settings(back: Callable, forget := Callable()) -> Control:
	var all := panel("Settings", back)
	all.add_child(Switch.new("Sound", Settings.sound, func(on: bool) -> void:
		Settings.sound = on
		Settings.save()))
	all.add_child(_volume("Music", Settings.music, func(v: float) -> void:
		Settings.music = v
		Settings.save()))
	all.add_child(_volume("Effects", Settings.effects, func(v: float) -> void:
		Settings.effects = v
		Settings.save(), func() -> void: Sound.play("up")))
	if Sound.can_speak():
		all.add_child(Switch.new("Voices", Settings.speech, func(on: bool) -> void:
			Settings.speech = on
			Settings.save()))
		all.add_child(_volume("Voice", Settings.voice, func(v: float) -> void:
			Settings.voice = v
			Settings.save(), func() -> void: Sound.say("now-you")))
	if Settings.touch and not OS.has_feature("web"):
		all.add_child(Switch.new("Vibration", Settings.buzz, func(on: bool) -> void:
			Settings.buzz = on
			Settings.save()
			Settings.shake(20)))
	all.add_child(Ui.rule())
	all.add_child(Ui.space(4))
	if Settings.touch:
		all.add_child(Ui.label("Moving"))
		all.add_child(_choice(["Joystick", "Tap to move"], int(Settings.tap), func(i: int) -> void:
			Settings.tap = i == 1
			Settings.save()))
		all.add_child(Ui.space(4))
	all.add_child(Ui.label("Picture"))
	var note := Ui.label("", 14, Color(Ui.CHALK, 0.65), true)
	var say := func() -> void:
		note.text = (
			"Automatic gets lighter by itself where the game runs slowly. Right now it is %s." % Settings.NAMES[Settings.level()]
			if Settings.picture < 0
			else "Low leaves out the fine bumps and mirrors. It runs smoothest and saves battery."
		)
	all.add_child(_choice(["Automatic", "Low", "Medium", "High"], Settings.picture + 1, func(i: int) -> void:
		Settings.picture = i - 1
		Settings.save()
		say.call()))
	all.add_child(note)
	say.call()
	if Ads.has_choices():
		var ads := Ui.quiet_button("Your choices about ads", Ads.choices, 16)
		ads.alignment = HORIZONTAL_ALIGNMENT_LEFT
		all.add_child(ads)
	if forget.is_valid():
		all.add_child(Ui.space(4))
		all.add_child(Ui.rule())
		var ask := VBoxContainer.new()
		var first := Ui.quiet_button("Start the game over", func() -> void:
			ask.get_child(0).hide()
			ask.get_child(1).show(), 16)
		first.alignment = HORIZONTAL_ALIGNMENT_LEFT
		ask.add_child(first)
		var sure := VBoxContainer.new()
		sure.add_child(Ui.label("Forget every room, star and scene?"))
		var two := HBoxContainer.new()
		var yes := Ui.quiet_button("Yes, start over", forget, 16)
		yes.add_theme_color_override("font_color", Color("ffb3bf"))
		two.add_child(yes)
		two.add_child(Ui.quiet_button("Keep them", func() -> void:
			ask.get_child(1).hide()
			ask.get_child(0).show(), 16))
		sure.add_child(two)
		sure.hide()
		ask.add_child(sure)
		all.add_child(ask)
	return all


static func coins(back: Callable) -> Control:
	var all := panel("Coins", back)
	all.add_child(Coins.new(func() -> void: pass))
	return all


## What you do, with keys, with a thumb, and by tapping where that is something else.
const HANDS := [
	["Move", "Arrows", "The joystick", "Tap where to go"],
	["Change dimension", "1, 2, 3, 4", "Swipe up or down"],
	["Look before you change", "Hold the number", "Swipe slowly"],
	["Use the power", "Space", "The round button"],
	["Go through 4D's layers", "Q and E", "The stack on the right"],
	["Wait a beat", "Down arrow", "Joystick down, or Wait a beat", "Wait a beat, or tap Nova"],
	["Undo", "Z", "Undo, at the top"],
	["Start the room again", "R", "Restart, at the top"],
	["Get a hint", "H", "Hint, at the top"],
]
const DIMS := [
	"In 1D you are thin enough for any gap. Pause holds time for four steps.",
	"In 2D you can climb. Flip turns up and down over.",
	"In 3D you can walk around things. Turn swings the room by a quarter.",
	"In 4D you can slip past walls. Phase makes you one layer thin.",
]


static func how(back: Callable, guide := Callable()) -> Control:
	var all := panel("How to play", back)
	Sound.hush()
	for i in 5:
		Sound.say("tip-%d" % i, true)
	all.tree_exiting.connect(Sound.hush)
	all.add_child(Ui.label(
		"Reach the green light. When there is no way through, change dimension: the same room has another way out.",
		16, Color(Ui.CHALK, 0.88), true
	))
	if guide.is_valid():
		all.add_child(Ui.space(4))
		all.add_child(Ui.main_button("Play the guide", guide))
		all.add_child(Ui.space(4))
	for i in 4:
		all.add_child(Ui.rule())
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		line.custom_minimum_size.y = 50
		line.add_child(Ui.mark("dim%d" % (i + 1), 28, Ui.CHALK))
		var words := Ui.label(DIMS[i], 15, Ui.CHALK, true)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(words)
		line.add_child(Ui.mark(PowerButton.NAMES[i], 28, Ui.AMBER))
		all.add_child(line)
	all.add_child(Ui.rule())
	all.add_child(Ui.space(4))
	for h: Array in HANDS:
		var line := HBoxContainer.new()
		var what := Ui.label(h[0], 15, Color(Ui.CHALK, 0.7))
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(what)
		line.add_child(Ui.label(h[mini(1 + Settings.hands(), h.size() - 1)], 15))
		all.add_child(line)
	return all
