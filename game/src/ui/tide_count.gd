class_name TideCount
extends Control
## How many steps until down turns over by itself, where it does: a dot for each, and a word.

const DOT := 17.0
var _left := 0
var _safe := true
var _word: Label


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_word = Ui.shadow(Ui.label("", 16, Ui.CHALK))
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_word)
	custom_minimum_size = Vector2(300, 46)
	_word.size = Vector2(300, 22)


func set_to(left: int, safe: bool) -> void:
	visible = left > 0
	if left == _left and safe == _safe:
		return
	_left = left
	_safe = safe
	_word.text = "Down turns over on your next step" if left == 1 else "Down turns over in %d steps" % left
	_word.add_theme_color_override("font_color", Ui.CHALK if safe else Color("ff9aa8"))
	queue_redraw()


func _draw() -> void:
	var from := size.x / 2 - (_left - 1) * DOT / 2
	for i in _left:
		var at := Vector2(from + i * DOT, 35)
		draw_circle(at, 6.5, Color(0, 0, 0, 0.5))
		draw_circle(at, 4.6, Ui.WARM if _safe else Color(Look.ROSE))
