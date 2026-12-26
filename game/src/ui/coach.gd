class_name Coach
extends Control
## The guide beside him: says one thing at a time, shows where to put the finger, and waits
## until it is done. It never takes a press away from the game.

signal finished

var _screen: RoomScreen
var _lessons: Array[Lesson]
var _now := -1
var _idle := 0.0
var _press := Lesson.NOTHING
var _box := PanelContainer.new()
var _title := Ui.label("", 15, Ui.AMBER)
var _words := Ui.label("", 17, Ui.CHALK, true)
var _finger := Finger.new()
var _time := 0.0


func _init(screen: RoomScreen, lessons: Array[Lesson]) -> void:
	_screen = screen
	_lessons = lessons
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var paper := Ui.box(Color(Ui.PAPER, 0.93), 10, Color(Ui.AMBER, 0.55))
	paper.set_content_margin_all(10)
	paper.content_margin_left = 16
	paper.content_margin_right = 16
	_box.add_theme_stylebox_override("panel", paper)
	_box.mouse_filter = MOUSE_FILTER_IGNORE
	var all := VBoxContainer.new()
	all.mouse_filter = MOUSE_FILTER_IGNORE
	all.add_theme_constant_override("separation", 0)
	_title.add_theme_font_override("font", Ui._BOLD)
	_words.add_theme_constant_override("line_spacing", -3)
	all.add_child(_title)
	all.add_child(_words)
	_box.add_child(all)
	add_child(_box)
	add_child(_finger)


func is_on() -> bool:
	return _now < _lessons.size()


## Something in the room has changed: is it done, and what is there to press now?
func look() -> void:
	if not is_on():
		return
	var was := _now
	while _now < 0 or (is_on() and _lessons[_now].done.call(_screen)):
		_now += 1
	_idle = 0
	_finger.lift()
	if not is_on():
		_box.hide()
		finished.emit()
		return
	var l := _lessons[_now]
	_press = l.press.call(_screen)
	if _now == was:
		return
	_title.text = l.title
	_title.visible = l.title != ""
	_words.text = l.words
	# The next step of the same words is no news.
	if was >= 0 and _lessons[was].words == l.words:
		return
	if was >= 0:
		Sound.play("lit", 0.6)
	Sound.say(l.said, was < 0)
	l.begin.call(_screen)
	Ui.rise(_box, 0.0 if was >= 0 else 0.4)


## From the start, for a room that is begun again.
func again() -> void:
	_now = -1
	_box.show()
	look()


## Puts the words here, and says how far down they reach.
func lay(r: Rect2) -> float:
	if not is_on():
		return 0
	_words.custom_minimum_size.x = 0
	_box.size = Vector2(r.size.x, 0)
	_words.size.x = r.size.x - 32
	var high := 20.0 + _words.get_line_count() * 25 + (22 if _title.visible else 0)
	_box.position = r.position
	_box.size = Vector2(r.size.x, high)
	return _box.position.y + high


## Under the words, where a key can be shown.
func below() -> Vector2:
	return _box.position + Vector2(_box.size.x / 2, _box.size.y + 40)


func _process(delta: float) -> void:
	visible = is_on() and not _screen.is_watching()
	if not visible:
		return
	_time += delta
	queue_redraw()
	if _screen.is_busy():
		_idle = 0
		_finger.lift()
		return
	_idle += delta
	if _press == Lesson.NOTHING or _idle < _lessons[_now].patience:
		_finger.lift()
	else:
		_screen.gesture(_finger, _press)


func _draw() -> void:
	if not is_on():
		return
	var beat := 0.5 + 0.5 * sin(_time * 3.4)
	var ink := Color(Ui.AMBER, 0.45 + 0.5 * beat)
	for r: Rect2 in [_lessons[_now].ring.call(_screen), _screen.button_at(_press) if Settings.touch else Rect2()]:
		if not r.has_area():
			continue
		r = r.grow(1 + 3 * beat)
		var round_ := minf(r.size.x, r.size.y) / 2
		if is_equal_approx(r.size.x, r.size.y):
			draw_arc(r.get_center(), round_, 0, TAU, 72, ink, 3, true)
		else:
			var edge := Ui.box(Color.TRANSPARENT, int(minf(round_, 14)), ink, 3)
			edge.draw_center = false
			draw_style_box(edge, r)
