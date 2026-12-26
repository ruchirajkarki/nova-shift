class_name MenuScreen
extends Control
## The way in: the title, over a room where Nova goes through all four dimensions and back.

const STEP := 0.33
## After a change of dimension he stays a while, so you can see what it did.
const REST := 1.9

var main: Node
var show_: Show
var _page := "menu"
var _holder := MarginContainer.new()
var _scroll := ScrollContainer.new()
var _shade := ColorRect.new()
var _at := 0
var _wait := REST


func _init(m: Node) -> void:
	main = m
	set_anchors_preset(PRESET_FULL_RECT)
	show_ = Show.new(Game.menu_room, Rules.begin(Game.menu_room))
	_shade.material = ShaderMaterial.new()
	(_shade.material as ShaderMaterial).shader = preload("res://shaders/shade.gdshader")
	_shade.set_anchors_preset(PRESET_FULL_RECT)
	_shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_shade)
	_scroll.set_anchors_preset(PRESET_FULL_RECT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_holder.size_flags_horizontal = SIZE_EXPAND_FILL
	_holder.size_flags_vertical = SIZE_EXPAND_FILL
	_scroll.add_child(_holder)


func _ready() -> void:
	main.world.open(show_)
	Sound.feel({"dim": 3, "soft": true})
	resized.connect(_lay_out)
	_lay_out()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0:
		return
	var walk := Game.menu_walk
	var what := walk[_at]
	var o := Rules.act(show_.room, show_.state, what)
	if o.ok:
		show_.step(o)
	_at = (_at + 1) % walk.size()
	_wait = REST if what > Rules.SHIFT or walk[_at] > Rules.SHIFT else STEP


func _open(page: String) -> void:
	Sound.play("tap")
	_page = page
	_lay_out()


func _lay_out() -> void:
	var wide := size.x > 640
	var low := size.y < 440
	var rig: Rig = main.world.rig
	rig.top = 0.1 if wide else 0.24
	rig.bottom = 0.1 if wide else 0.46
	rig.side = 0.02 if wide else 0.03
	rig.push = (0.47 if size.x < 960 else 0.36) if wide else 0.0
	var look := _shade.material as ShaderMaterial
	look.set_shader_parameter("sideways", wide)
	look.set_shader_parameter("open", _page != "menu")
	look.set_shader_parameter("reach", minf(1, 440 / maxf(1, size.x)))

	for old in _holder.get_children():
		old.queue_free()
	var safe: Rect2 = main.safe()
	var width := minf(size.x - safe.position.x - 40, 380)
	_holder.add_theme_constant_override("margin_left", int(safe.position.x + (36 if wide else 20)))
	_holder.add_theme_constant_override("margin_top", int(safe.position.y + (12 if low else 24)))
	_holder.add_theme_constant_override("margin_bottom", int(size.y - safe.end.y + (12 if low else 24)))
	_holder.add_theme_constant_override("margin_right", int(maxf(20, size.x - width - safe.position.x - (36 if wide else 20))))
	var all := VBoxContainer.new()
	all.alignment = BoxContainer.ALIGNMENT_CENTER if wide else BoxContainer.ALIGNMENT_BEGIN
	_holder.add_child(all)
	var back := func() -> void: _open("menu")
	if _page == "settings":
		all.alignment = BoxContainer.ALIGNMENT_BEGIN
		all.add_child(Panels.settings(back, func() -> void:
			Game.forget()
			_open("menu")) if Game.done else Panels.settings(back))
		return
	if _page == "coins":
		all.add_child(Panels.coins(back))
		return
	if _page == "how":
		all.alignment = BoxContainer.ALIGNMENT_BEGIN
		all.add_child(Panels.how(back, func() -> void: main.open_guide()))
		return

	var title := Ui.shadow(Ui.heading("Nova Shift", int(clampf(minf(size.x * 0.13, size.y * 0.15), 38, 72))), 0.6)
	title.add_theme_constant_override("line_spacing", -8)
	all.add_child(title)
	var n := Game.done.size()
	var words := (
		"%d of %d rooms, %d of %d stars" % [n, Game.rooms.size(), Game.star_count(), Game.rooms.size() * 3]
		if n else "A small light finds one more direction."
	)
	all.add_child(Ui.shadow(Ui.label(words, 18, Color(Ui.CHALK, 0.88), true)))
	var gap := Ui.space(10 if low else 28)
	if not wide:
		gap.size_flags_vertical = SIZE_EXPAND_FILL
	all.add_child(gap)
	var next := Game.next_room()
	var play := Ui.main_button(
		"Play" if n == 0 else ("Choose a room" if next < 0 else "Continue: %s" % Game.rooms[next].title),
		func() -> void: main.play()
	)
	all.add_child(play)
	var rows := GridContainer.new()
	rows.columns = 2 if low or not wide else 1
	if next >= 0 and n > 0:
		rows.add_child(Ui.row("Rooms", func() -> void: main.open_map()))
	if Game.is_free():
		rows.add_child(Ui.row("Free play", func() -> void: main.open_free()))
	if Ads.here() and n > 0:
		rows.add_child(Ui.row("Coins: %d" % Game.coins, func() -> void: _open("coins")))
	rows.add_child(Ui.row("How to play", func() -> void: _open("how")))
	rows.add_child(Ui.row("Settings", func() -> void: _open("settings")))
	rows.add_child(Ui.row("Sound on" if Settings.sound else "Sound off", func() -> void:
		Settings.sound = not Settings.sound
		Settings.save()
		_open("menu")))
	if main.can_fill():
		rows.add_child(Ui.row("Leave full screen" if main.is_full() else "Full screen", func() -> void:
			main.fill()
			_open("menu")))
	all.add_child(rows)
	if not Settings.touch:
		play.grab_focus.call_deferred()


## The back button of a phone, or Escape.
func back() -> bool:
	if _page == "menu":
		return false
	_open("menu")
	return true
