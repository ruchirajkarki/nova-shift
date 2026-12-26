class_name Finger
extends Control
## Shows where to press: a fingertip over a control or a place, or a key on a computer.

## One round of a gesture that is shown again and again, in seconds: it comes down, goes
## across, holds, and is gone for a moment.
const ROUND := 1.9
const DOWN := 0.35
const ACROSS := 0.95
const HOLD := 1.45

var _at := Vector2.ZERO
var _to := Vector2.ZERO
var _key := ""
var _press := 0.0
var _shown := 0.0
var _on := false
## A gesture goes from here to `_to`, round and round.
var _from := Vector2.INF
var _gone := 0.0


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


## Goes there, and stays until lift().
func point(to: Vector2) -> void:
	if not _on and _shown < 0.05:
		_at = to + Vector2(0, 40)
	_key = ""
	_to = to
	_from = Vector2.INF
	_on = true


## The same press or drag over and over, until lift().
func again(from: Vector2, to: Vector2) -> void:
	if not _on or _from == Vector2.INF:
		_gone = 0
	_key = ""
	_from = from
	_to = to
	_on = true


func key(name_: String, at: Vector2, over_and_over := false) -> void:
	if not _on or not over_and_over:
		_gone = 0
	_key = name_
	_to = at
	_at = at
	_from = at if over_and_over else Vector2.INF
	_on = true


## One press, seen as a ring that opens.
func press() -> void:
	_press = 1


## A press right here, by the player's own finger.
func tap(at: Vector2) -> void:
	_to = at
	_at = at
	_from = Vector2.INF
	_press = 1
	_on = false


func lift() -> void:
	_on = false


func _process(delta: float) -> void:
	if not _on and _shown <= 0 and _press <= 0:
		return
	var here := _on
	if _on and _from != Vector2.INF:
		var was := _gone
		_gone = fmod(_gone + delta, ROUND)
		here = _key != "" or _gone < HOLD
		_at = _from.lerp(_to, smoothstep(DOWN, ACROSS, _gone))
		# A drag presses where it begins, and a key or a tap once it is there.
		if was < DOWN and _gone >= DOWN:
			_press = 1
	else:
		_at = _at.lerp(_to, 1 - exp(-12 * delta))
	_shown = move_toward(_shown, 1.0 if here else 0.0, delta * 6)
	_press = maxf(0, _press - delta * 2.6)
	queue_redraw()


func _draw() -> void:
	if _press > 0:
		draw_arc(_at, lerpf(46, 16, _press), 0, TAU, 48, Color(Ui.WARM, _press), 2.5, true)
	if _shown <= 0:
		return
	if _key:
		var font := Ui.theme().default_font
		var wide := font.get_string_size(_key, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		var cap := Rect2(_at - Vector2(wide / 2 + 14, 20), Vector2(wide + 28, 40))
		cap.position.y += 3 * _press
		draw_style_box(Ui.box(Color(Ui.PAPER, 0.95 * _shown), 7, Color(Ui.WARM, _shown), 2), cap)
		draw_string(font, _at + Vector2(-wide / 2, 6 + 3 * _press), _key, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(Ui.CHALK, _shown))
		return
	if _from != Vector2.INF and _from != _to:
		# Where it has been, thinner the longer ago.
		for i in 8:
			var k := i / 8.0
			draw_line(_from.lerp(_at, k), _from.lerp(_at, k + 0.125), Color(Ui.AMBER, 0.55 * k * _shown), 2 + 10 * k, true)
	# A fingertip, smaller while it presses.
	var r := 23 - 5 * _press
	draw_circle(_at, r + 5, Color(Ui.INK, 0.4 * _shown), true, -1, true)
	draw_circle(_at, r, Color(Ui.CHALK, 0.8 * _shown), true, -1, true)
	draw_arc(_at, r, 0, TAU, 40, Color(Ui.AMBER, _shown), 4, true)
