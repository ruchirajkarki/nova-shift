extends Node
## Every line the game can say has a recording, and the voice behaves: godot --headless res://tests/voices.tscn

## Written, on screen, and not recorded yet. Take a line out once its file is in audio/voice.
const WAITING: Array[String] = ["guide-light", "guide-undo", "guide-done"]

var _bad := 0


func _ready() -> void:
	var asked := {}
	for room: Room in Game.rooms:
		asked["room-" + room.id] = true
		asked["nudge-" + room.id] = true
	for id: String in Words.HOW:
		for i in Words.HOW[id].size():
			asked["how-%s-%d" % [id, i]] = true
	for by: String in Words.CAUGHT:
		asked["caught-" + by] = true
	for words: String in Words.SAID:
		asked[Words.SAID[words]] = true
	for folk: Dictionary in Game.free_data.folk:
		asked["free-" + str(folk.id)] = true
	var comics: Dictionary = load("res://src/ui/comic_screen.gd").SCENES
	for scene: String in comics:
		for i in comics[scene][1].size():
			asked["%s-%d" % [scene, i + 1]] = true
	for i in 7:
		asked["go-%d" % i] = true
	for dim in 4:
		asked["power-%d" % (dim + 1)] = true
		asked["fold-%d" % (dim + 1)] = dim < 3
		asked["unfold-%d" % (dim + 1)] = dim > 0
	for i in 5:
		asked["tip-%d" % i] = true
	for line: String in ["no-room", "stuck", "sideways"]:
		asked[line] = true
	for line in WAITING:
		asked[line] = ResourceLoader.exists("res://audio/voice/%s.ogg" % line)
		print("     %s %s" % [line, "has come: take it out of WAITING" if asked[line] else "waits for its recording"])
	var none: Array[String] = []
	var long := ""
	var most := 0.0
	for line: String in asked:
		if not asked[line]:
			continue
		var path := "res://audio/voice/%s.ogg" % line
		if not ResourceLoader.exists(path):
			none.append(line)
			continue
		var secs: float = load(path).get_length()
		if secs < 0.35:
			none.append("%s (%.2f s)" % [line, secs])
		if secs > most:
			most = secs
			long = line
	_check("%d lines all have a recording %s" % [asked.values().count(true), none], none.is_empty())
	var left: Array[String] = []
	for file in ResourceLoader.list_directory("res://audio/voice"):
		if file.ends_with(".ogg") and not asked.get(file.get_basename(), false):
			left.append(file.get_basename())
	_check("and every recording is used %s" % [left], left.is_empty())
	print("     longest: %s, %.1f s" % [long, most])

	Settings.speech = true
	Settings.sound = true
	Sound.say("go-0")
	_check("a line plays", Sound.speaking())
	Sound.say("tip-1", true)
	Sound.say("tip-2", true)
	var was: AudioStream = Sound._voice.stream
	_check("one that asks to wait does", was == load("res://audio/voice/go-0.ogg"))
	await get_tree().create_timer(was.get_length() + 0.4).timeout
	_check("and follows it", Sound.speaking() and Sound._voice.stream == load("res://audio/voice/tip-1.ogg"))
	_check("the music steps back for it", Sound._duck < 0.6)
	Sound.say("stuck")
	_check("a new line takes over", Sound._voice.stream == load("res://audio/voice/stuck.ogg") and Sound._then.is_empty())
	await _walking()
	Settings.speech = false
	Settings.changed.emit()
	_check("voices off: silence at once", not Sound.speaking())
	Sound.say("tip-1")
	_check("and nothing new is said", not Sound.speaking())
	await get_tree().create_timer(1.2).timeout
	_check("the music comes back", Sound._duck > 0.95)
	print("%d problems" % _bad)
	get_tree().quit(mini(_bad, 1))


## Whatever he does while someone speaks, they finish.
func _walking() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().process_frame
	await get_tree().process_frame
	var cut: Array[String] = []
	for i in Game.rooms.size() + 1:
		if i < Game.rooms.size():
			main.open_room(i)
		else:
			main.open_free()
			Sound.say("free-keeper")
		await get_tree().process_frame
		var was := Sound._line
		for n in 60:
			main.screen.do([Rules.RIGHT, Rules.FAR, Rules.LEFT, Rules.NEAR, Rules.POWER, Rules.WAIT][n / 10])
			if n % 10 == 9:
				await get_tree().process_frame
		if not Sound.speaking() or Sound._line != was:
			cut.append("%s by %s" % [was, Sound._line])
	_check("a line is never cut by what he does %s" % [cut], cut.is_empty())
	Sound.hush()
	Sound.say("tip-1")
	Sound.remark("no-drop")
	Sound.remark("no-roof")
	_check("only the newest remark waits", Sound._then.size() == 1 and Sound._then[0][0] == "no-roof")
	Sound._then[0][1] = 0
	Sound._voice.stop()
	Sound._next_line()
	_check("and not for ever", not Sound.speaking())
	main.queue_free()


func _check(what: String, fine: bool) -> void:
	print("%s  %s" % ["ok " if fine else "BAD", what])
	if not fine:
		_bad += 1
