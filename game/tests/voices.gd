extends Node
## Every line the game can say has a recording, and the voice behaves: godot --headless res://tests/voices.tscn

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
	_check("%d lines all have a recording %s" % [asked.size() - 2, none], none.is_empty())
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
	Settings.speech = false
	Settings.changed.emit()
	_check("voices off: silence at once", not Sound.speaking())
	Sound.say("tip-1")
	_check("and nothing new is said", not Sound.speaking())
	await get_tree().create_timer(1.2).timeout
	_check("the music comes back", Sound._duck > 0.95)
	print("%d problems" % _bad)
	get_tree().quit(mini(_bad, 1))


func _check(what: String, fine: bool) -> void:
	print("%s  %s" % ["ok " if fine else "BAD", what])
	if not fine:
		_bad += 1
