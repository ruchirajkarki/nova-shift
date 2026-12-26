class_name Ui
extends RefCounted
## Fonts, colours and the few kinds of button that every screen shares. Sizes are in points
## of about the same size on every screen, see main.gd.

const INK := Color("0b0c0a")
const PAPER := Color("141512")
const CHALK := Color("e9e6da")
const AMBER := Color("ffb46b")
const WARM := Color("ffdcae")
const BARK := Color("2a1406")

const _TEXT := preload("res://fonts/mukta-latin-400-normal.woff2")
const _TEXT_EXT := preload("res://fonts/mukta-latin-ext-400-normal.woff2")
const _BOLD := preload("res://fonts/mukta-latin-600-normal.woff2")
const _BOLD_EXT := preload("res://fonts/mukta-latin-ext-600-normal.woff2")
const _HEAD := preload("res://fonts/rozha-one-latin-400-normal.woff2")
const _HEAD_EXT := preload("res://fonts/rozha-one-latin-ext-400-normal.woff2")

static var _theme: Theme


static func theme() -> Theme:
	if _theme:
		return _theme
	for pair: Array in [[_TEXT, _TEXT_EXT], [_BOLD, _BOLD_EXT], [_HEAD, _HEAD_EXT]]:
		(pair[0] as FontFile).fallbacks = [pair[1]]
	var t := Theme.new()
	t.default_font = _TEXT
	t.default_font_size = 16
	t.set_color("font_color", "Label", CHALK)
	t.set_constant("line_spacing", "Label", -2)
	var none := StyleBoxEmpty.new()
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		t.set_stylebox(state, "Button", none)
	var bar := box(Color(CHALK, 0.25), 3)
	bar.content_margin_top = 3
	bar.content_margin_bottom = 3
	t.set_stylebox("slider", "HSlider", bar)
	t.set_stylebox("grabber_area", "HSlider", box(AMBER, 3))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(AMBER, 3))
	var knob := _knob()
	for state: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(state, "HSlider", knob)
	var thumb := box(Color(CHALK, 0.25), 3)
	for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(state, "VScrollBar", thumb)
	t.set_stylebox("scroll", "VScrollBar", none)
	_theme = t
	return t


static func _knob() -> Texture2D:
	var n := 44
	var image := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var r := Vector2(x + 0.5 - n / 2.0, y + 0.5 - n / 2.0).length()
			image.set_pixel(x, y, Color(WARM, clampf(n / 2.0 - 1 - r, 0, 1)))
	var tex := ImageTexture.create_from_image(image)
	tex.set_size_override(Vector2i(22, 22))
	return tex


static func box(color: Color, radius := 6, border := Color.TRANSPARENT, wide := 1) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = color
	b.set_corner_radius_all(radius)
	b.corner_detail = 6
	if border.a > 0:
		b.border_color = border
		b.set_border_width_all(wide)
	return b


static func label(text: String, size := 16, color := CHALK, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func heading(text: String, size := 26) -> Label:
	var l := label(text, size)
	l.add_theme_font_override("font", _HEAD)
	return l


## Keeps words readable over the picture.
static func shadow(l: Label, strength := 0.85) -> Label:
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, strength))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.add_theme_constant_override("shadow_outline_size", 5)
	return l


static func _button(text: String, size: int, tall: float, pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = tall
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_stylebox_override("focus", _ring())
	b.pressed.connect(pressed)
	return b


static func _ring() -> StyleBoxFlat:
	var r := box(Color.TRANSPARENT, 8, AMBER, 2)
	r.draw_center = false
	r.set_expand_margin_all(3)
	return r


## The one main button on a screen.
static func main_button(text: String, pressed: Callable) -> Button:
	var b := _button(text, 18, 50, pressed)
	b.add_theme_font_override("font", _BOLD)
	for state: String in ["normal", "hover", "pressed"]:
		var s := box(AMBER.lightened(0.18) if state == "hover" else (AMBER.darkened(0.12) if state == "pressed" else AMBER))
		s.content_margin_left = 22
		s.content_margin_right = 22
		b.add_theme_stylebox_override(state, s)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, BARK)
	return b


## Only words, until you are on it.
static func quiet_button(text: String, pressed: Callable, size := 15) -> Button:
	var b := _button(text, size, 44, pressed)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var s := box(Color(CHALK, 0.1 if state == "hover" else (0.18 if state == "pressed" else 0.0)))
		s.content_margin_left = 10
		s.content_margin_right = 10
		b.add_theme_stylebox_override(state, s)
	b.add_theme_color_override("font_color", Color(CHALK, 0.88))
	b.add_theme_color_override("font_focus_color", CHALK)
	b.add_theme_color_override("font_hover_color", CHALK)
	b.add_theme_color_override("font_pressed_color", CHALK)
	b.add_theme_color_override("font_disabled_color", Color(CHALK, 0.32))
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	b.add_theme_constant_override("outline_size", 4)
	return b


## A row in a menu.
static func row(text: String, pressed: Callable) -> Button:
	var b := quiet_button(text, pressed, 18)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


static func mark(name: String, size: float, color := Color.WHITE) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load("res://art/marks/%s.svg" % name)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(size, size)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.modulate = color
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func space(tall: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = tall
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func rule() -> ColorRect:
	var c := ColorRect.new()
	c.color = Color(CHALK, 0.12)
	c.custom_minimum_size.y = 1
	return c


static func pad(inside: Control, left: float, top := left, right := left, bottom := top) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", int(left))
	m.add_theme_constant_override("margin_top", int(top))
	m.add_theme_constant_override("margin_right", int(right))
	m.add_theme_constant_override("margin_bottom", int(bottom))
	m.add_child(inside)
	return m


static func plural(n: int, word: String) -> String:
	return "%d %s%s" % [n, word, "" if n == 1 else "s"]


## Comes up softly, as every panel does.
static func rise(c: Control, delay := 0.0) -> void:
	c.modulate.a = 0
	var t := c.create_tween()
	if delay > 0:
		t.tween_interval(delay)
	t.tween_property(c, "modulate:a", 1.0, 0.35).set_ease(Tween.EASE_OUT)
