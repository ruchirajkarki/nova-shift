class_name Demo
extends Control
## A hint as a short clip: Nova goes the next stretch of the way by himself, with a finger on
## the controls and a line of words for each part. Then he is back, and it is the player's
## turn. It plays in the room itself, from wherever the player is. A tap ends it.

signal ended

## As much as anyone can keep in mind: this many steps, and this many shifts and powers.
const STEPS := 16
const TRICKS := 2
const PACE := 0.21
## Time to see where the finger is before it presses, and what came of it.
const LOOK := 0.75
const AFTER := 0.6

var _screen: RoomScreen
var _acts: PackedInt32Array
var _next := 0
var _wait := 0.5
var _pointed := false
var _frame := Panel.new()
var _finger := Finger.new()


## The part of this way that is worth showing now. Not the winning step: that one is his.
static func part(room: Room, from: State, acts: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	var tricks := 0
	var s := from
	for what in acts:
		tricks += int(what >= Rules.SHIFT)
		s = Rules.act(room, s, what).state
		if tricks > TRICKS or out.size() == STEPS or s.won or s.stage != from.stage:
			break
		out.append(what)
	return out


func _init(screen: RoomScreen, acts: PackedInt32Array) -> void:
	_screen = screen
	_acts = acts
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var edge := Ui.box(Color.TRANSPARENT, 0, Color(Ui.AMBER, 0.8), 3)
	edge.draw_center = false
	_frame.add_theme_stylebox_override("panel", edge)
	_frame.set_anchors_preset(PRESET_FULL_RECT)
	_frame.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_frame)
	var stop := Ui.shadow(Ui.label("Watch. Tap to stop.", 15, Ui.WARM))
	stop.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM, PRESET_MODE_MINSIZE, 10)
	stop.grow_horizontal = GROW_DIRECTION_BOTH
	stop.grow_vertical = GROW_DIRECTION_BEGIN
	add_child(stop)
	add_child(_finger)


func _gui_input(e: InputEvent) -> void:
	if (e is InputEventScreenTouch or e is InputEventMouseButton) and e.pressed:
		accept_event()
		ended.emit()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0:
		return
	if _next >= _acts.size():
		ended.emit()
		return
	var what := _acts[_next]
	if not _pointed:
		var times := 1
		while _next + times < _acts.size() and _acts[_next + times] == what:
			times += 1
		_screen.point(_finger, what, times)
		_pointed = true
		_wait = LOOK
		return
	_finger.press()
	_screen.show_act(what)
	_next += 1
	var same := _next < _acts.size() and _acts[_next] == what
	_pointed = same
	_wait = PACE if same else AFTER
