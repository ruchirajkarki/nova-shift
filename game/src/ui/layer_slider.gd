class_name LayerSlider
extends Control
## The room as a stack of layers along the hidden way, with his marked. Drag, or press an end.

var steps := Repeater.new()

var _layers := 1
var _at := 0
var _thin := false
var _open := PackedByteArray()
## The layers that something dangerous is in now, and will be in after the next beat.
var _foes := PackedInt32Array()
var _soon := PackedInt32Array()
var _finger := -2
var _tall := 22.0
## The same rows as on the screen, and the three of him in them.
var _rows := false


func _init() -> void:
	add_child(steps)


func set_to(layers: int, at: int, thin: bool, open: PackedByteArray, tall: float, wide := 0.0) -> void:
	_layers = layers
	_at = at
	_thin = thin
	_open = open
	_tall = tall
	_rows = wide > 0
	custom_minimum_size = Vector2(wide if _rows else 68.0, layers * tall + 16)
	reset_size()
	queue_redraw()
	if _finger > -2:
		_follow(_last)


var _last := Vector2.ZERO


func _gui_input(e: InputEvent) -> void:
	if e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var finger := -1
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		finger = e.index
	if e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		if e.pressed and _finger == -2:
			_finger = finger
			_follow(e.position)
		elif not e.pressed and finger == _finger:
			let_go()
		accept_event()
	elif (e is InputEventScreenDrag or e is InputEventMouseMotion) and finger == _finger:
		_follow(e.position)
		accept_event()


func middle_of(layer: int) -> Vector2:
	return Vector2(size.x / 2, size.y - 8 - (layer + 0.5) * _tall)


func let_go() -> void:
	_finger = -2
	steps.hold(-1)


func _follow(p: Vector2) -> void:
	_last = p
	var goal := roundi((1 - (p.y - 8) / (size.y - 16)) * _layers - 0.5)
	steps.hold(Rules.ANA if goal > _at else (Rules.KATA if goal < _at else -1))


func warn(now: PackedInt32Array, soon: PackedInt32Array) -> void:
	_foes = now
	_soon = soon
	queue_redraw()


func _draw_rows() -> void:
	draw_style_box(Ui.box(Color(Ui.PAPER, 0.55), 12, Color(Ui.CHALK, 0.22)), Rect2(Vector2.ZERO, size))
	for i in _layers:
		var y := size.y - 8 - (i + 0.5) * _tall
		var bar := Rect2(9, y - _tall / 2 + 2.5, size.x - 18, _tall - 5)
		var his := absi(i - _at) <= (0 if _thin else 1)
		var fill := Color(Look.EMBER, 0.5 if i == _at else 0.2) if his else Color(Ui.CHALK, 0.1)
		var edge := Ui.AMBER if i == _at else Color(Ui.AMBER if his else Ui.CHALK, 0.55 if his else 0.25)
		draw_style_box(Ui.box(fill, 7, edge), bar)
		if his:
			draw_circle(bar.get_center(), 7.0 if i == _at else 4.5, Ui.WARM if i == _at else Color(Ui.AMBER, 0.85), true, -1, true)
		if _foes.has(i):
			draw_circle(Vector2(bar.end.x - 14, y), 6, Look.ROSE, true, -1, true)
		if _soon.has(i):
			draw_arc(Vector2(bar.end.x - 14, y), 8.5, 0, TAU, 24, Color(Look.ROSE, 0.9), 1.6, true)
	# It can be pushed up and down.
	for way: int in [-1, 1]:
		var c := Vector2(20, middle_of(_at).y + way * 5)
		draw_polyline(PackedVector2Array([c + Vector2(-5, 0), c + Vector2(0, way * 5), c + Vector2(5, 0)]), Ui.WARM, 2, true)


func _draw() -> void:
	if _rows:
		_draw_rows()
		return
	for i in _layers:
		var y := size.y - 8 - (i + 0.5) * _tall
		var h := _tall * 0.34
		# Each layer is a sheet lying down, seen a little from above.
		var sheet := PackedVector2Array([
			Vector2(16, y - h), Vector2(size.x - 16, y - h), Vector2(size.x - 8, y + h), Vector2(8, y + h),
		])
		var free := i < _open.size() and _open[i]
		var fill := Color(Ui.CHALK, 0.1) if free else Color(Ui.INK, 0.35)
		var edge := Color(Ui.CHALK, 0.5 if free else 0.2)
		if i == _at:
			fill = Color(Look.EMBER, 0.75)
			edge = Ui.AMBER
		elif absi(i - _at) <= (0 if _thin else 1):
			fill = Color(Look.EMBER, 0.25)
			edge = Color(Ui.AMBER, 0.75)
		draw_colored_polygon(sheet, fill)
		sheet.append(sheet[0])
		draw_polyline(sheet, edge, 1.2, true)
		if not free and i != _at:
			draw_line(Vector2(22, y), Vector2(size.x - 22, y), Color(Ui.CHALK, 0.5), 1.4)
		var spot := Vector2(size.x / 2, y)
		if _foes.has(i):
			draw_circle(spot, _tall * 0.3, Look.ROSE, true, -1, true)
		if _soon.has(i):
			draw_arc(spot, _tall * 0.4, 0, TAU, 24, Color(Look.ROSE, 0.9), 1.6, true)
