class_name Stick
extends Control
## Under the left thumb.

var deep := false:
	set(v):
		if deep != v:
			deep = v
			queue_redraw()
var waits := false:
	set(v):
		if waits != v:
			waits = v
			queue_redraw()
var steps := Repeater.new()

var _finger := -1
var _lean := Vector2.ZERO


func _init() -> void:
	custom_minimum_size = Vector2(136, 136)
	add_child(steps)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed and _finger < 0:
			_finger = e.index
			_follow(e.position)
		elif not e.pressed and e.index == _finger:
			let_go()
		accept_event()
	elif e is InputEventScreenDrag and e.index == _finger:
		_follow(e.position)
		accept_event()


func is_held() -> bool:
	return _finger >= 0


func let_go() -> void:
	_finger = -1
	_lean = Vector2.ZERO
	steps.hold(-1)
	queue_redraw()


## Where a thumb would be for this step.
func toward(way: int, far: bool) -> Vector2:
	var to := Vector2.DOWN
	match way:
		Rules.RIGHT:
			to = Vector2.RIGHT
		Rules.LEFT:
			to = Vector2.LEFT
		Rules.FAR when far:
			to = Vector2.UP
	return size / 2 + to * size.x * 0.32


func _follow(at: Vector2) -> void:
	var p := at - size / 2
	_lean = p.limit_length(size.x * 0.32)
	queue_redraw()
	if p.length() < size.x * 0.13:
		steps.hold(-1)
	elif absf(p.x) >= absf(p.y):
		steps.hold(Rules.RIGHT if p.x > 0 else Rules.LEFT)
	elif deep:
		steps.hold(Rules.FAR if p.y < 0 else Rules.NEAR)
	else:
		steps.hold(Rules.WAIT if p.y > 0 and waits else -1)


func _draw() -> void:
	var c := size / 2
	var r := size.x / 2 - 2
	draw_circle(c, r, Color(Ui.PAPER, 0.45), true, -1, true)
	draw_arc(c, r, 0, TAU, 72, Color(Ui.CHALK, 0.28), 1.2, true)
	for i in 4:
		var off := not deep and (i == 3 or (i == 1 and not waits))
		var turn := Transform2D(i * PI / 2, c)
		draw_polyline(
			turn * PackedVector2Array([Vector2(r - 16, -8), Vector2(r - 8, 0), Vector2(r - 16, 8)]),
			Color(Ui.CHALK, 0.12 if off else 0.7), 2.4, true
		)
	draw_circle(c + _lean, 29, Color("2a1c12", 0.85), true, -1, true)
	draw_circle(c + _lean, 22, Color(Look.EMBER, 0.14), true, -1, true)
	draw_arc(c + _lean, 29, 0, TAU, 48, Color(Ui.AMBER, 0.65), 1.2, true)
