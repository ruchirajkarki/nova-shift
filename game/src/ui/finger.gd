class_name Finger
extends Control
## Shows where to press: a fingertip over a control or a place, or a key on a computer.

var _at := Vector2.ZERO
var _to := Vector2.ZERO
var _key := ""
var _press := 0.0
var _shown := 0.0
var _on := false


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


## Goes there, and stays until lift().
func point(to: Vector2) -> void:
	if not _on and _shown < 0.05:
		_at = to + Vector2(0, 40)
	_key = ""
	_to = to
	_on = true


func key(name_: String, at: Vector2) -> void:
	_key = name_
	_to = at
	_at = at
	_on = true


## One press, seen as a ring that opens.
func press() -> void:
	_press = 1


## A press right here, by the player's own finger.
func tap(at: Vector2) -> void:
	_to = at
	_at = at
	_press = 1
	_on = false


func lift() -> void:
	_on = false


func _process(delta: float) -> void:
	if not _on and _shown <= 0 and _press <= 0:
		return
	_at = _at.lerp(_to, 1 - exp(-12 * delta))
	_shown = move_toward(_shown, 1.0 if _on else 0.0, delta * 6)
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
	# A fingertip, smaller while it presses.
	var r := 19 - 4 * _press
	draw_circle(_at, r + 5, Color(Ui.INK, 0.35 * _shown), true, -1, true)
	draw_circle(_at, r, Color(Ui.CHALK, 0.55 * _shown), true, -1, true)
	draw_arc(_at, r, 0, TAU, 40, Color(Ui.AMBER, _shown), 2.5, true)
