class_name FreeScreen
extends RoomScreen
## Free play: all four worlds as one place. Nothing is counted and nothing runs out. There
## are lights to find, people to meet, and a map to go back to any place from.

## Close enough to be spoken to.
const NEAR := 3
const FIRST := "The Line, the Flat, the Deep and the Open, with nothing between them."

var _told := ""


func _init(m: Node) -> void:
	super(m, Game.free_room, Game.rooms.size())
	_restart.hide()
	_hint.hide()
	var map := Ui.quiet_button("Map", _open_plan)
	map.focus_mode = FOCUS_NONE
	_tools.add_child(map)
	_tools.move_child(map, _menu.get_index())
	_told = FIRST
	_stand(Game.free_data.places[0])
	show_ = Show.new(room, state)


func _stand(place: Dictionary) -> void:
	state = Rules.begin(room)
	state.at = Room.point(place.at)
	state.dim = int(place.dim)
	state.keys = Game.lights
	_past.clear()


func _tally() -> String:
	var n := 0
	for i in _stage().keys.size():
		n += (state.keys >> i) & 1
	return "%d of %d lights" % [n, _stage().keys.size()]


func _act(what: int) -> void:
	var before := state
	super(what)
	if state == before:
		return
	if state.dim == 4 and _told == FIRST:
		# The rows need the place.
		_told = ""
		_refresh()
	if state.keys != before.keys:
		Game.lights = state.keys
		Game.save()
		if Game.lights == (1 << _stage().keys.size()) - 1:
			_say("That is every light there is. The place looks different with all of them in it.")
	_listen()


## Whoever he stands next to has something to say.
func _listen() -> void:
	var says := ""
	for folk: Dictionary in Game.free_data.folk:
		var at := Room.point(folk.at)
		var off := at - state.at
		if absi(off.x) <= NEAR and absi(off.z) <= NEAR and absi(off.y) <= NEAR and absi(off.w) <= 1 and show_.in_slice(at):
			says = folk.says
			if says != _told:
				Sound.remark("free-%s" % folk.id)
				if not Game.met.has(folk.id):
					Game.met.append(folk.id)
					Game.save()
			break
	# The words stay up while they are being said, even when he walks on.
	if says != _told and (says or (state.moves > 4 and not Sound.speaking())):
		_told = says
		_refresh()


func _refresh() -> void:
	super()
	_story.text = _told
	_story.visible = _told != "" and not _over
	_under.visible = _story.visible
	_place_words()
	if _lies_open():
		# No shadow over the rows: they move up to make room for what is said.
		_under.hide()
		if size.x < size.y and _story.visible:
			main.world.rig.bottom = (size.y - _story.position.y + 14) / size.y


func help() -> void:
	pass


func _open_plan() -> void:
	if _over:
		return
	Sound.play("tap")
	_walk.clear()
	var all := _sheet()
	all.add_child(Panels.panel("All of it", func() -> void:
		Sound.play("tap")
		_close()))
	all.add_child(Plan.new(state))
	all.add_child(Ui.label("%s, and %d of %d people met" % [_tally(), Game.met.size(), Game.free_data.folk.size()], 15, Color(Ui.CHALK, 0.75), true))
	all.add_child(Ui.space(6))
	var rows := GridContainer.new()
	rows.columns = 2
	for place: Dictionary in Game.free_data.places:
		rows.add_child(Ui.row(place.name, func() -> void:
			_close()
			_stand(place)
			show_.jump(state)
			main.world.rig.cut()
			Sound.play("page")
			_listen()
			_refresh()))
	all.add_child(rows)


## The whole place from above.
class Plan extends Control:
	const TINT := {1: "a8683c", 2: "4f7ea6", 3: "4f9a80", 4: "8d86c4"}
	var _state: State

	func _init(s: State) -> void:
		_state = s
		size_flags_horizontal = SIZE_EXPAND_FILL
		resized.connect(func() -> void:
			custom_minimum_size.y = size.x * Game.free_room.size.z / Game.free_room.size.x)

	func _draw() -> void:
		var room := Game.free_room
		var stage := room.stages[0]
		var k := size.x / room.size.x
		var walls := stage.walls.duplicate()
		walls.sort_custom(func(a: Room.Wall, b: Room.Wall) -> bool: return a.to.y < b.to.y)
		for w: Room.Wall in walls:
			# Something overhead would hide what is under it.
			if w.from.y > 8:
				continue
			var x := (w.from.x + w.to.x) / 2.0
			var world := 1 if x < 22.5 else (2 if x < 38.5 else (3 if x < 51.5 else 4))
			var tint := Color(TINT[world])
			var r := Rect2(w.from.x * k, w.from.z * k, (w.to.x - w.from.x + 1) * k, (w.to.z - w.from.z + 1) * k)
			draw_rect(r, tint.darkened(0.55) if w.to.y == 0 else Color(tint, 0.75))
		var middle := (room.size.z / 2 + 0.5) * k
		draw_line(Vector2(14 * k, middle), Vector2(23 * k, middle), Color(TINT[1]), 2)
		for i in stage.keys.size():
			var at := stage.keys[i].at(0)
			var p := Vector2(at.x + 0.5, at.z + 0.5) * k
			if _state.keys & (1 << i):
				draw_circle(p, 3, Ui.AMBER, true, -1, true)
			else:
				draw_arc(p, 3, 0, TAU, 16, Color(Ui.CHALK, 0.8), 1.2, true)
		for folk: Dictionary in Game.free_data.folk:
			if Game.met.has(folk.id):
				draw_circle(Vector2(folk.at[0] + 0.5, folk.at[2] + 0.5) * k, 3.5, Look.ROSE, true, -1, true)
		var nova := Vector2(_state.at.x + 0.5, _state.at.z + 0.5) * k
		draw_circle(nova, 9, Color(Look.EMBER, 0.35), true, -1, true)
		draw_circle(nova, 5, Look.GLOW, true, -1, true)
