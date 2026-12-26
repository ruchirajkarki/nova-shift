class_name ComicScreen
extends Control
## The scenes between worlds, panel by panel. Tap for the next one.

## Where a panel sits on a wide page: [row, column, rows, columns] on six by six.
const SCENES := {
	"flat": ["The line splits", [
		["The Keeper broke in three places, and behind it there was no more line.", [0, 0, 2, 6]],
		["There was something else instead. It went sideways, and it went up.", [2, 0, 4, 2]],
		["“You came out of the floor,” said the flat ones. “What is that on your head?” “I think,” said Nova, “it is an up.”", [2, 2, 4, 4]],
	]],
	"deep": ["The edge of the page", [
		["“Behind the wall?” The flat ones laughed until they folded. “There is no behind.”", [0, 0, 3, 4]],
		["So he leaned, a way he had never leaned before.", [0, 4, 3, 2]],
		["The page had an edge. Behind it was so much room that he forgot, for a moment, to glow.", [3, 0, 3, 6]],
	]],
	"open": ["Next to himself", [
		["“Nothing can hide in the Deep,” they told him. Then a dot came out of nowhere, and grew, and was gone.", [0, 0, 3, 4]],
		["He reached for it, not left, not up, not away,", [0, 4, 3, 2]],
		["and found that he had been standing next to himself all along.", [3, 0, 3, 6]],
	]],
	"builder": ["Someone is still building", [
		["From out here the old worlds were as thin as pages.", [0, 0, 3, 3]],
		["And far off, very carefully, someone was putting up another wall.", [0, 3, 3, 3]],
		["“Hello?” said Nova. The Builder looked round, and picked up one more stone.", [3, 0, 3, 6]],
	]],
	"end": ["What the walls were for", [
		["The Builder put the last stone down. “You came through all of them,” it said. “I always hoped that someone would.”", [0, 0, 3, 6]],
		["“They were never prisons. They were cradles. A new light goes out in so much sky, so I gave it a line to lie on, and then a page.”", [3, 0, 3, 3]],
		["“You don't need them any more. So you say what becomes of them.”", [3, 3, 3, 3]],
	]],
	"tear": ["No walls at all", [
		["He pushed, and they went over one after another, like pages in a wind.", [0, 0, 3, 6]],
		["The flat ones saw a behind for the first time. They screamed. Then they asked to see it again.", [3, 0, 3, 6]],
	]],
	"leave": ["A crack in each", [
		["He left them standing. But in every one he left a crack, just wide enough to wonder about.", [0, 0, 3, 6]],
		["Much later, on a line, a very small light noticed that it was brighter on one side.", [3, 0, 3, 6]],
	]],
}

## What he can do with the walls, and the scene that follows.
const LAST := {"tear": "Tear them all down", "leave": "Leave a crack for the next one"}

var main: Node
var scene := ""
var _done: Callable
var _shown := 1
var _title: Label
var _figures: Array[Figure] = []
var _scroll := ScrollContainer.new()
var _page := Control.new()
var _next: Button
var _skip: Button
var _choice := HFlowContainer.new()


class Figure extends Control:
	var picture := TextureRect.new()
	var words: Label

	func _init(path: String, text: String) -> void:
		picture.texture = load(path)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		add_child(picture)
		words = Ui.label(text, 15, Color(Ui.CHALK, 0.92), true)
		add_child(words)
		mouse_filter = MOUSE_FILTER_IGNORE
		picture.mouse_filter = MOUSE_FILTER_IGNORE

	## Puts itself here, and says how tall its words came out.
	func lay(r: Rect2, tall_picture := -1.0) -> float:
		words.size = Vector2(r.size.x, 0)
		var lines := words.get_line_count()
		var under := lines * 22.0 + 6
		var high := tall_picture if tall_picture > 0 else r.size.y - under
		position = r.position
		size = Vector2(r.size.x, high + under)
		picture.position = Vector2.ZERO
		picture.size = Vector2(r.size.x, high)
		words.position = Vector2(0, high + 4)
		words.size = Vector2(r.size.x, under)
		return size.y


func _init(m: Node, which: String, done: Callable) -> void:
	main = m
	scene = which
	_done = done
	set_anchors_preset(PRESET_FULL_RECT)
	var ground := ColorRect.new()
	ground.color = Ui.INK
	ground.set_anchors_preset(PRESET_FULL_RECT)
	ground.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(ground)
	_title = Ui.heading(SCENES[which][0], 26)
	add_child(_title)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.mouse_filter = MOUSE_FILTER_PASS
	add_child(_scroll)
	_page.mouse_filter = MOUSE_FILTER_PASS
	_scroll.add_child(_page)
	var i := 0
	for p: Array in SCENES[which][1]:
		i += 1
		var f := Figure.new("res://art/comic/%s-%d.webp" % [which, i], p[0])
		f.visible = i == 1
		_figures.append(f)
		_page.add_child(f)
	_next = Ui.main_button("Next", _go)
	add_child(_next)
	_skip = Ui.quiet_button("Skip", back)
	add_child(_skip)
	if scene == "end":
		_choice.add_theme_constant_override("h_separation", 8)
		_choice.add_theme_constant_override("v_separation", 6)
		for what: String in LAST:
			_choice.add_child(Ui.main_button(LAST[what], func() -> void:
				Sound.play("crack" if what == "tear" else "key")
				_done.call(what)))
		_choice.hide()
		add_child(_choice)


func _ready() -> void:
	resized.connect(_lay_out)
	_lay_out()
	Ui.rise(_figures[0])
	Sound.feel({"dim": {"flat": 2, "deep": 3}.get(scene, 4), "soft": true})
	Sound.say("%s-1" % scene)
	if not Settings.touch:
		_next.grab_focus.call_deferred()


func _go() -> void:
	if _shown >= _figures.size():
		if scene != "end":
			back()
		return
	Sound.play("page")
	var f := _figures[_shown]
	f.show()
	Ui.rise(f)
	_shown += 1
	Sound.say("%s-%d" % [scene, _shown])
	_lay_out()
	await get_tree().process_frame
	if is_instance_valid(f) and _scroll.size.y < _page.custom_minimum_size.y:
		var t := create_tween()
		t.tween_property(_scroll, "scroll_vertical", int(f.position.y + f.size.y - _scroll.size.y), 0.4)


func _lay_out() -> void:
	var safe: Rect2 = main.safe()
	var wide := size.x > 600
	var width := minf(safe.size.x - 32, 900)
	var left := safe.position.x + (safe.size.x - width) / 2
	var top := safe.position.y + 12
	_title.position = Vector2(left, top)
	var last := _shown >= _figures.size()
	_next.text = "Go on" if last else "Next"
	_skip.visible = not last
	_next.visible = not (last and scene == "end")
	_choice.visible = not _next.visible
	var foot := 74.0
	if _choice.visible:
		_choice.size = Vector2(width, 0)
		var high := 54.0 if wide else 110.0
		foot = high + 24
		_choice.position = Vector2(left, safe.end.y - high - 12)
	_next.reset_size()
	_next.position = Vector2(left, safe.end.y - 62)
	_skip.reset_size()
	_skip.position = Vector2(left + _next.size.x + 10, safe.end.y - 59)
	_scroll.position = Vector2(left, top + 42)
	_scroll.size = Vector2(width, safe.end.y - foot - _scroll.position.y)
	var gap := 12.0
	if wide and size.y < 520:
		# A phone on its side: one strip, with every picture whole.
		var shapes := _figures.map(func(f: Figure) -> float:
			return f.picture.texture.get_size().aspect())
		var all: float = shapes.reduce(func(a: float, b: float) -> float: return a + b)
		var high := minf((width - gap * (_figures.size() - 1)) / all, _scroll.size.y - 74)
		var x := (width - gap * (_figures.size() - 1) - high * all) / 2
		for i in _figures.size():
			_figures[i].lay(Rect2(x, 0, high * shapes[i], 0), high)
			x += high * shapes[i] + gap
		_page.custom_minimum_size = Vector2(width, 0)
	elif wide:
		var cell := Vector2((width + gap) / 6, (_scroll.size.y + gap) / 6)
		for i in _figures.size():
			var p: Array = SCENES[scene][1][i][1]
			_figures[i].lay(Rect2(
				Vector2(p[1] * cell.x, p[0] * cell.y),
				Vector2(p[3] * cell.x - gap, p[2] * cell.y - gap)
			))
		_page.custom_minimum_size = Vector2(width, 0)
	else:
		var y := 0.0
		for f in _figures:
			if not f.visible:
				continue
			var shape := f.picture.texture.get_size()
			y += f.lay(Rect2(0, y, width, 0), minf(width * shape.y / shape.x, 260)) + gap
		_page.custom_minimum_size = Vector2(width, y)


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_pressed() and not e.is_echo() and e.keycode in [KEY_SPACE, KEY_ENTER, KEY_RIGHT]:
		_go()
		get_viewport().set_input_as_handled()


## Out of the scene. The last one can't be left before he has chosen, only read faster.
func back() -> bool:
	if scene == "end":
		while _shown < _figures.size():
			_figures[_shown].show()
			_shown += 1
		_lay_out()
		return true
	Sound.hush()
	_done.call("")
	return true
