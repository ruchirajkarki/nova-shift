extends Node
## Follows the guide the way a new player would, doing only what it points at:
## godot --headless res://tests/guide.tscn

var _bad := 0
var main: Node


func _check(what: String, fine: bool) -> void:
	print("%s  %s" % ["ok " if fine else "BAD", what])
	_bad += int(not fine)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Does what the coach points at until there is nothing left to do here.
func _follow(r: RoomScreen) -> PackedStringArray:
	var told := PackedStringArray()
	for i in 90:
		if r.state.won or not r._coach.is_on():
			break
		var c := r._coach
		if told.is_empty() or told[-1] != c._words.text:
			told.append(c._words.text)
		match c._press:
			Lesson.NOTHING:
				break
			Lesson.UNDO:
				r.undo()
			Lesson.HINT:
				r.help()
				for n in 400:
					await get_tree().process_frame
					if r._demo:
						r._demo.ended.emit()
						break
			_:
				r.do(c._press)
		await get_tree().process_frame
	return told


func _ready() -> void:
	Sound.hush()
	Engine.time_scale = 4
	Game.forget()
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _wait(0.2)
	for hands in 3:
		Settings.touch = hands > 0
		Settings.tap = hands == 2
		Game.forget()
		main.play()
		await get_tree().process_frame
		_check("a new player starts in the guide", main.screen is GuideScreen)
		for part in 3:
			var r: RoomScreen = main.screen
			var told := await _follow(r)
			_check("part %d is done by doing what it says, in %d steps" % [part + 1, told.size()], r.state.won)
			if part == 1:
				_check("and undo was tried", r.state.used_shifts == 2 and r.state.moves < 20)
			await _wait(1.6)
			_check("it goes on", main.screen != r or part == 2)
		_check("the end is said once", Game.guided == Game.DONE)
		main.screen._leave(true)
		await get_tree().process_frame
		_check("and then the story begins", main.screen.room.id == "ahead" and main.screen._coach == null)
		_check("with nothing counted before it", Game.done.is_empty())
	Game.read(JSON.parse_string(JSON.stringify(Game.to_save())))
	_check("a save remembers it", Game.guided == Game.DONE and not Game.is_new())
	Game.forget()
	main.open_guide()
	await get_tree().process_frame
	main.screen._leave(false)
	await get_tree().process_frame
	_check("skipped: straight into the story, which shows how to move", main.screen.room.id == "ahead" and main.screen._coach != null)
	_check("and it doesn't come back", not Game.is_new())
	Game.forget()
	var old := Game.to_save()
	old.erase("guided")
	old.done = {"ahead": {"moves": 17, "shifts": 0, "powers": 0, "stars": [true, true, true]}}
	Game.read(old)
	_check("nor does it for an old save with rooms in it", not Game.is_new())
	main.open_guide()
	await get_tree().process_frame
	main.screen._leave(true)
	await get_tree().process_frame
	_check("who looks in from the menu goes back there", main.screen is MenuScreen)
	Game.forget()
	Settings.touch = true
	Settings.tap = false
	Game.had_guide(true)
	var none := PackedStringArray()
	var late := PackedStringArray()
	for i in Game.rooms.size():
		var room := Game.rooms[i]
		main.open_room(i)
		await get_tree().process_frame
		var r: RoomScreen = main.screen
		if r._coach == null:
			if Words.HOW.has(room.id) and room.id not in ["ahead", "tide"]:
				none.append(room.id)
			continue
		# The best way does everything that is taught, where the finger is for it.
		var pointed := 0
		for what in room.way:
			pointed += int(r._coach.is_on() and r._coach._press == what)
			r.do(what)
		# The one room that can also be done without the thing it shows, which is waiting.
		if (r._coach.is_on() or pointed == 0) and room.id != "count":
			late.append(room.id)
	_check("every new thing in the story has its lesson %s" % none, none.is_empty())
	_check("and playing the room teaches it %s" % late, late.is_empty())
	Game.forget()
	print("%d problems" % _bad)
	get_tree().quit(mini(_bad, 1))
