class_name DimLadder
extends BoxContainer
## Where he is, low to high. Each one is also a button.

signal chosen(dim: int)

var _marks: Array[Control] = []


func _init(row: bool) -> void:
	vertical = not row
	add_theme_constant_override("separation", 6)
	for i in 4:
		var d := i + 1 if row else 4 - i
		var b := Rung.new(d)
		b.pressed.connect(func() -> void: chosen.emit(d))
		_marks.append(b)
		add_child(b)


func set_to(dims: PackedInt32Array, dim: int, peek: int, left: int) -> void:
	for m: Rung in _marks:
		m.set_to(dims.has(m.dim), m.dim == dim, m.dim == peek, left > 0)


## The middle of one of the buttons, as its parent sees it.
func middle_of(dim: int) -> Vector2:
	for m: Rung in _marks:
		if m.dim == dim:
			return position + m.position + m.size / 2
	return position


class Rung extends Control:
	signal pressed

	var dim := 1
	var _has := false
	var _now := false
	var _peek := false
	var _can := false
	var _icon: Texture2D

	func _init(d: int) -> void:
		dim = d
		_icon = load("res://art/marks/dim%d.svg" % d)
		custom_minimum_size = Vector2(46, 46)

	func set_to(has: bool, now: bool, peek: bool, can: bool) -> void:
		_has = has
		_now = now
		_peek = peek
		_can = can
		tooltip_text = "You are in %dD" % dim if now else ("Shift to %dD" % dim if has else "")
		queue_redraw()

	func _gui_input(e: InputEvent) -> void:
		if e.device == InputEvent.DEVICE_ID_EMULATION or not _has or _now:
			return
		if (e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT)) and e.pressed:
			pressed.emit()
			accept_event()

	func _draw() -> void:
		var ink := Color(Ui.CHALK, 0.2)
		var r := Rect2(Vector2.ZERO, size)
		if _now:
			draw_style_box(Ui.box(Color(Look.EMBER, 0.28), 6, Ui.AMBER), r)
			ink = Ui.WARM
		elif _peek:
			draw_style_box(Ui.box(Color(Ui.CHALK, 0.2), 6, Ui.CHALK), r)
			ink = Ui.CHALK
		elif _has:
			var k := 1.0 if _can else 0.45
			draw_style_box(Ui.box(Color(Ui.PAPER, 0.6), 6, Color(Ui.CHALK, 0.4 * k)), r)
			ink = Color(Ui.CHALK, k)
		draw_texture_rect(_icon, Rect2(size / 2 - Vector2(13, 13), Vector2(26, 26)), false, ink)
