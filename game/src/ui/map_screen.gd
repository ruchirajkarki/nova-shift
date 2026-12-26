class_name MapScreen
extends Control
## The way so far: one long path that starts at the bottom and climbs. In each world the
## path obeys that world. Built from the list of rooms, so it grows when rooms are added.

const GAP := 112.0
const HEAD := 214.0
const TINT := {
	1: [Color("0b0b0a"), Color("11110d")],
	2: [Color("12160f"), Color("222a1b")],
	3: [Color("0d1411"), Color("1b2d26")],
	4: [Color("14120e"), Color("332b1f")],
}

const SKIES: Array[Texture2D] = [
	preload("res://art/sky/line.webp"), preload("res://art/sky/flat.webp"),
	preload("res://art/sky/deep.webp"), preload("res://art/sky/open.webp"),
]

var main: Node
var _scroll := ScrollContainer.new()
var _path: Path
var _bar := HBoxContainer.new()


func _init(m: Node) -> void:
	main = m
	set_anchors_preset(PRESET_FULL_RECT)
	var back_ := ColorRect.new()
	back_.color = Ui.INK
	back_.set_anchors_preset(PRESET_FULL_RECT)
	add_child(back_)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_path = Path.new(m)
	_scroll.add_child(_path)
	var home := Ui.quiet_button("Menu", func() -> void:
		Sound.play("tap")
		main.open_menu(), 17)
	home.add_theme_color_override("font_color", Ui.WARM)
	_bar.add_child(home)
	var pieces := Ui.label("%d of %d map pieces" % [Game.done.size(), Game.rooms.size()], 15)
	pieces.size_flags_horizontal = SIZE_EXPAND_FILL
	pieces.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pieces.size_flags_vertical = SIZE_SHRINK_CENTER
	_bar.add_child(pieces)
	var stars := Ui.label("%d of %d stars" % [Game.star_count(), Game.rooms.size() * 3], 15, Color(Ui.CHALK, 0.7))
	_bar.add_child(stars)
	add_child(_bar)


func _ready() -> void:
	resized.connect(_lay_out)
	_lay_out()
	var at := mini(Game.reached(), Game.rooms.size() - 1)
	Sound.feel({"dim": Game.rooms[at].world, "soft": true})
	await get_tree().process_frame
	_scroll.scroll_vertical = int(_path.up(_path.spots[at].y) - _scroll.size.y * 0.55)


func _lay_out() -> void:
	var safe: Rect2 = main.safe()
	_bar.position = safe.position + Vector2(8, 4)
	_bar.size = Vector2(safe.size.x - 24, 44)
	_scroll.position = Vector2(0, safe.position.y + 50)
	_scroll.size = Vector2(size.x, size.y - _scroll.position.y)
	_path.custom_minimum_size = Vector2(size.x, _path.tall)


func back() -> bool:
	main.open_menu()
	return true


class Stretch:
	var world := 1
	## Lowest and highest point, counted up from the bottom.
	var from := 0.0
	var to := 0.0
	var rooms := PackedInt32Array()


class Path extends Control:
	var main: Node
	## Where each room is, counted up from the bottom.
	var spots := PackedVector2Array()
	var tall := 0.0
	var _worlds: Array[Stretch] = []
	var _press := Vector2.INF
	## The lines between the rooms, by world. Worked out once for each width.
	var _ways: Array[PackedVector2Array] = []
	var _seen := INF
	var _nova: Texture2D = load("res://art/nova.webp")
	var _star: Texture2D = load("res://art/marks/star.svg")
	var _star_off: Texture2D = load("res://art/marks/star-off.svg")
	var _links: Array = []

	func _init(m: Node) -> void:
		main = m
		mouse_filter = MOUSE_FILTER_PASS
		spots.resize(Game.rooms.size())
		var y := 90.0
		for world in [1, 2, 3, 4]:
			var s := Stretch.new()
			s.world = world
			s.from = y
			y += HEAD - 60
			for i in Game.rooms.size():
				if Game.rooms[i].world != world:
					continue
				spots[i] = Vector2(_sway(world, s.rooms.size()), y)
				s.rooms.append(i)
				y += GAP
			s.to = y
			y += 40
			_worlds.append(s)
		tall = _worlds[3].to + 150
		resized.connect(func() -> void:
			_ways.assign(_worlds.map(_way))
			queue_redraw())

	func up(y: float) -> float:
		return tall - y

	## How far to the side the path swings, in each world's own way.
	func _sway(world: int, n: int) -> float:
		match world:
			2:
				return 72.0 if n % 2 else -72.0
			3:
				return sin(n * 1.9 + 0.6) * 96
			4:
				return sin(n * 2.6) * 80
		return 0.0

	## Draws again only when there is something else to see.
	func _process(_delta: float) -> void:
		if position.y != _seen:
			_seen = position.y
			queue_redraw()

	func _place(i: int) -> Vector2:
		return Vector2(size.x / 2 + spots[i].x, up(spots[i].y))

	func _way(s: Stretch) -> PackedVector2Array:
		var mid := size.x / 2
		var points := PackedVector2Array([Vector2(mid, up(s.from - 20))])
		for i in s.rooms:
			points.append(_place(i))
		points.append(Vector2(mid, up(s.to)))
		var out := PackedVector2Array([points[0]])
		for i in range(1, points.size()):
			var a := points[i - 1]
			var b := points[i]
			match s.world:
				1:
					out.append(b)
				2:
					out.append_array([Vector2(a.x, (a.y + b.y) / 2), Vector2(b.x, (a.y + b.y) / 2), b])
				_:
					var h := (a.y + b.y) / 2
					for k in range(1, 13):
						out.append(a.bezier_interpolate(Vector2(a.x, h), Vector2(b.x, h), b, k / 12.0))
		return out

	func _draw() -> void:
		var view: ScrollContainer = get_parent()
		var top := view.scroll_vertical - 120.0
		var end := top + view.size.y + 240
		_links.clear()
		# From the top, since a sky may hang over into the world below, which then covers it.
		for n: int in [3, 2, 1, 0]:
			var s := _worlds[n]
			var low := up(s.from if n else -40.0)
			var high := up(_worlds[n + 1].from if n < 3 else tall)
			if low < top or high > end:
				continue
			_draw_world(s, n, low, high)
			for i in s.rooms:
				var y := up(spots[i].y)
				if y > top and y < end:
					_room(i, i == mini(Game.reached(), Game.rooms.size() - 1))

	func _draw_world(s: Stretch, n: int, low: float, high: float) -> void:
		var mid := size.x / 2
		var tint: Array = TINT[s.world]
		draw_polygon(
			PackedVector2Array([Vector2(0, low), Vector2(size.x, low), Vector2(size.x, high), Vector2(0, high)]),
			PackedColorArray([tint[0], tint[0], tint[1], tint[1]])
		)
		_sky(SKIES[n], low, high)
		var some := Game.is_open(s.rooms[0])
		var lit: bool = Game.done.has(Game.rooms[s.rooms[-1]].id)
		var ink := Color(Ui.AMBER, 0.9) if lit else (Color(Color("c9b08c"), 0.55) if some else Color(Ui.CHALK, 0.1))
		var way := _ways[n]
		if s.world == 4:
			# In the Open pieces of the path are gone, and come back a little further on.
			var gone := 0.0
			for i in range(1, way.size()):
				gone += way[i].distance_to(way[i - 1])
				if fmod(gone, 50) < 34:
					draw_line(way[i - 1], way[i], ink, 3, true)
		else:
			draw_polyline(way, ink, 2.0 if s.world == 1 else 3.0, true)
		if n < 3:
			_border(high, lit)
		# The world's name.
		var y := up(s.from + (HEAD - 60) / 2)
		var k := 1.0 if some else 0.45
		_words(Words.WORLDS[s.world][0], Vector2(mid, y + 6), 25, Color(Ui.CHALK, k), true)
		_words(Words.WORLDS[s.world][1], Vector2(mid, y + 28), 14, Color(Ui.CHALK, 0.75 * k))
		var scene: String = ["", "", "flat", "deep", "open"][s.world]
		if scene and Game.scenes.has(scene):
			_link("See how he got here", Vector2(mid, y + 50), scene)
		if s.world == 4 and Game.scenes.has("end"):
			_link("Choose again what becomes of the walls", Vector2(mid, up(s.to) - 30), "end")

	## The place its rooms are in. It stands still behind the path and fills the screen, and
	## each world shows its own part of the way up.
	func _sky(picture: Texture2D, low: float, high: float) -> void:
		var view: ScrollContainer = get_parent()
		var top := maxf(high, -position.y)
		var end := minf(low, -position.y + view.size.y)
		if top >= end:
			return
		var scale_ := maxf(size.x, view.size.y) / picture.get_width()
		var shown := Vector2(size.x, view.size.y) / scale_
		var from := (picture.get_size() - shown) / 2 + Vector2(0, (top + position.y) / scale_)
		draw_texture_rect_region(
			picture, Rect2(0, top, size.x, end - top),
			Rect2(from, Vector2(shown.x, (end - top) / scale_)), Color(1, 1, 1, 0.55)
		)

	## The wall between two worlds: whole, cracked where he broke through, with the crack he
	## left in it at the end, or gone, with only light where it was.
	func _border(y: float, broken: bool) -> void:
		var mid := size.x / 2
		var ending := Game.ending()
		if ending == "tear":
			var warm := Color(Look.GLOW, 0.34)
			var none := Color(Look.GLOW, 0)
			for side: float in [-70.0, 70.0]:
				draw_polygon(PackedVector2Array([
					Vector2(0, y), Vector2(size.x, y), Vector2(size.x, y + side), Vector2(0, y + side),
				]), PackedColorArray([warm, warm, none, none]))
			return
		draw_line(Vector2(0, y), Vector2(size.x, y), Ui.INK, 16)
		draw_line(Vector2(0, y), Vector2(size.x, y), Color(Ui.CHALK, 0.22), 1.5)
		if broken:
			var tall_ := 2.6 if ending == "leave" else 1.0
			_ember(Vector2(mid, y), 60 * tall_)
			draw_polyline(Transform2D(0, Vector2(1, tall_), 0, Vector2(mid, y)) * PackedVector2Array([
				Vector2(-5, -16), Vector2(3, -4), Vector2(-4, 4), Vector2(4, 18),
			]), Look.EYE, 4, true)

	func _link(text: String, at: Vector2, scene: String) -> void:
		var wide := _words(text, at, 14, Ui.WARM)
		draw_line(at + Vector2(-wide / 2, 4), at + Vector2(wide / 2, 4), Color(Ui.WARM, 0.5), 1)
		_links.append([Rect2(at.x - wide / 2 - 10, at.y - 24, wide + 20, 40), scene])

	func _words(text: String, at: Vector2, tall_: int, color: Color, head := false) -> float:
		var font: Font = Ui._HEAD if head else Ui.theme().default_font
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall_).x
		var from := at - Vector2(wide / 2, 0)
		draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall_, 10, Color(Ui.INK, 0.8 * color.a))
		draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall_, color)
		return wide

	func _ember(at: Vector2, r: float) -> void:
		for i in 6:
			draw_circle(at, r * (1 - i / 6.0), Color(Look.EMBER, 0.07), true, -1, true)

	func _room(i: int, here: bool) -> void:
		var room := Game.rooms[i]
		var at := _place(i)
		var best: Dictionary = Game.done.get(room.id, {})
		var open := Game.is_open(i)
		var next := here and not best
		var r := 36.0 if room.boss == "big" else (31.0 if room.boss else 25.0)
		if here:
			var side := at + Vector2(-66 if spots[i].x > 0 else 66, 4)
			_ember(side, 44)
			var tall_ := 62.0
			var shape := Vector2(_nova.get_width() * tall_ / _nova.get_height(), tall_)
			draw_texture_rect(_nova, Rect2(side - shape / 2 - Vector2(0, 6), shape), false)
		draw_circle(at, r, Ui.PAPER, true, -1, true)
		var edge := Look.MINT if best else (Ui.AMBER if next else Color(Ui.CHALK, 0.6 if open else 0.25))
		draw_arc(at, r, 0, TAU, 48, edge, 2.8 if room.boss else 1.8, true)
		if room.boss:
			for k in 12:
				var a := k / 12.0 * TAU
				draw_arc(at, r - 5, a, a + 0.3, 5, Color(Look.ROSE, 0.7 if open else 0.25), 1.5, true)
		var piece := Transform2D(0, Vector2(r * 1.45, -r * 1.45), 0, at) * Shapes.shard_points(i)
		if best:
			draw_colored_polygon(piece, Look.MINT)
		else:
			var ink := Color(Ui.AMBER if next else Ui.CHALK, 0.85 if open else 0.25)
			for k in piece.size():
				draw_dashed_line(piece[k], piece[(k + 1) % piece.size()], ink, 1.4, 3.5, true, true)
		if open:
			_words(room.title, at + Vector2(0, r + 18), 14, Ui.CHALK)
		if best:
			for k in 3:
				draw_texture_rect(
					_star if best.stars[k] else _star_off,
					Rect2(at + Vector2((k - 1) * 17 - 7, r + 23), Vector2(14, 14)), false
				)

	func _gui_input(e: InputEvent) -> void:
		if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
			return
		if e.pressed:
			_press = e.global_position
			return
		# A drag is a scroll, not a press.
		if _press.distance_to(e.global_position) > 14:
			return
		for link: Array in _links:
			if (link[0] as Rect2).has_point(e.position):
				main.open_scene(link[1], -1)
				return
		for i in spots.size():
			if _place(i).distance_to(e.position) < 40 and Game.is_open(i):
				Sound.play("tap")
				main.enter(i, -1)
				return
