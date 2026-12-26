class_name PowerButton
extends Control
## The one bold control: what the dimension he is in can do, and how often still.

signal used

const NAMES := ["pause", "flip", "turn", "phase"]
const WORDS := ["Pause", "Flip", "Turn", "Phase"]

var _dim := 0
var _left := 0
var _most := 0
var _down := false
var _icon: Texture2D


func _init() -> void:
	custom_minimum_size = Vector2(100, 100)


func set_to(dim: int, left: int, most: int) -> void:
	visible = most > 0
	if dim != _dim:
		_icon = load("res://art/marks/%s.svg" % NAMES[dim - 1])
	_dim = dim
	_left = left
	_most = most
	queue_redraw()


func _gui_input(e: InputEvent) -> void:
	# A second finger never sends a click while the first one steers, so touches count here.
	var real_mouse := e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION
	if e is InputEventScreenTouch or (real_mouse and e.button_index == MOUSE_BUTTON_LEFT):
		if e.pressed and not _down:
			used.emit()
		_down = e.pressed
		queue_redraw()
		accept_event()


func _draw() -> void:
	var c := size / 2
	var r := size.x / 2 - 2
	if _down:
		draw_set_transform(c * 0.05, 0, Vector2.ONE * 0.95)
	var on := _left > 0
	var ink := Ui.WARM if on else Color(Ui.CHALK, 0.45)
	draw_circle(c, r, Color("23170f", 0.88), true, -1, true)
	draw_arc(c, r, 0, TAU, 64, Color(Ui.AMBER, 0.75) if on else Color(Ui.CHALK, 0.25), 1.4, true)
	draw_texture_rect(_icon, Rect2(c - Vector2(20, 23), Vector2(40, 40)), false, ink)
	var font := Ui.theme().default_font
	var word: String = WORDS[_dim - 1]
	var wide := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_string(font, c + Vector2(-wide / 2, 32), word, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, ink)
	for i in _most:
		var a := (i - (_most - 1) / 2.0) * deg_to_rad(15) - PI / 2
		var p := c + Vector2(cos(a), sin(a)) * (r - 8)
		if i < _left:
			draw_circle(p, 3, Ui.AMBER, true, -1, true)
		else:
			draw_arc(p, 2.6, 0, TAU, 16, Color(Ui.AMBER, 0.4), 1, true)
