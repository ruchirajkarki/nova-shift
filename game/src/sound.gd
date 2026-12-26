extends Node
## The music, in layers that always run together, and the short effects. A change of
## dimension only changes how much of each layer you hear. The layers are made by
## tools/music.py, the effects by tools/sounds.py.

const LAYERS := ["note", "lead", "lead-over", "echo", "echo-close", "pads", "lows", "rain", "stern"]
const EFFECTS := [
	"step1", "step2", "step3", "step4", "wait", "land", "refuse", "up", "down", "pause", "resume",
	"flip", "turn", "phase", "slide", "tick", "gate", "key", "door", "hit", "crack", "solve",
	"star", "tap", "page", "lit",
]
const VOICES := 10
## How long a remark is worth waiting for, in thousandths of a second.
const PATIENCE := 4000

var _players := {}
var _levels := {}
var _goals := {}
var _effects := {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _voice := AudioStreamPlayer.new()
var _line := ""
## What to say when the line that is playing ends: each line, and until when it is worth saying.
var _then: Array[Array] = []
var _quick := 0.7
var _duck := 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: String in ["Music", "Effects", "Voice"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for name_: String in LAYERS:
		var p := AudioStreamPlayer.new()
		var stream: AudioStream = load("res://audio/music/%s.ogg" % name_)
		stream.loop = true
		p.stream = stream
		p.bus = "Music"
		p.volume_db = -80
		add_child(p)
		_players[name_] = p
		_levels[name_] = 0.0
		_goals[name_] = 0.0
	for name_: String in EFFECTS:
		_effects[name_] = load("res://audio/%s.mp3" % name_)
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "Effects"
		add_child(p)
		_pool.append(p)
	_voice.bus = "Voice"
	_voice.finished.connect(_next_line)
	add_child(_voice)
	Settings.changed.connect(_volumes)
	_volumes()
	feel({"dim": 3, "soft": true})
	restart()


func _volumes() -> void:
	AudioServer.set_bus_mute(0, not Settings.sound)
	if not Settings.speech:
		hush()
	for pair: Array in [["Music", Settings.music], ["Effects", Settings.effects], ["Voice", Settings.voice]]:
		var bus := AudioServer.get_bus_index(pair[0])
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(0.0001, pair[1])))
		AudioServer.set_bus_mute(bus, pair[1] <= 0.001)


## Back to the first bar. Every layer at once, so they stay together.
func restart() -> void:
	for name_: String in LAYERS:
		(_players[name_] as AudioStreamPlayer).play()


## mood: dim, held, flipped, thin, boss, soft (the map and the story are quieter).
func feel(mood: Dictionary) -> void:
	var dim: int = mood.get("dim", 1)
	var held: bool = mood.get("held", false)
	var over: bool = mood.get("flipped", false)
	var thin: bool = mood.get("thin", false)
	var boss: bool = mood.get("boss", false)
	var k := 0.7 if mood.get("soft", false) else 1.0
	var hold := 0.12 if held else 1.0
	_goals = {
		"note": (0.9 if dim == 1 else 0.16) * k * (0.5 if held else 1.0),
		"lead": (0.72 if dim >= 2 and not over else 0.0) * k * hold,
		"lead-over": (0.72 if dim >= 2 and over else 0.0) * k * hold,
		"echo": (0.6 if dim == 4 and not thin else 0.0) * k * hold,
		"echo-close": (0.6 if dim == 4 and thin else 0.0) * k * hold,
		"pads": (0.6 if dim >= 3 else 0.0) * k * (0.4 if held else 1.0),
		"lows": (0.6 if dim >= 3 else 0.0) * k * hold,
		"rain": (0.6 if dim >= 3 else 0.0) * k * hold,
		"stern": 0.8 * k * hold if boss else 0.0,
	}
	_quick = 0.7


func _process(delta: float) -> void:
	var dt := minf(delta, 0.1)
	_duck = Look.ease_to(_duck, 0.35 if _voice.playing else 1.0, 4, dt)
	for name_: String in LAYERS:
		var now: float = _levels[name_]
		var goal: float = _goals[name_] * _duck
		if absf(now - goal) < 0.0005:
			continue
		now = Look.ease_to(now, goal, 3 / _quick, dt)
		_levels[name_] = now
		(_players[name_] as AudioStreamPlayer).volume_db = linear_to_db(maxf(0.0001, now))


func play(effect: String, volume := 1.0, rate := 1.0, delay := 0.0) -> void:
	if not Settings.sound or Settings.effects <= 0.001:
		return
	if delay > 0:
		get_tree().create_timer(delay).timeout.connect(play.bind(effect, volume, rate))
		return
	var p := _pool[_next]
	_next = (_next + 1) % VOICES
	p.stream = _effects[effect]
	p.volume_db = linear_to_db(0.85 * volume)
	p.pitch_scale = rate
	p.play()


func can_speak() -> bool:
	return ResourceLoader.exists("res://audio/voice/now-you.ogg")


static func _recording(line: String) -> String:
	return "res://audio/voice/%s.ogg" % line


## Says a line and drops what was being said, or with `after` waits for that to end.
## A line without a recording changes nothing.
func say(line: String, after := false) -> void:
	if not Settings.speech or line == "" or not ResourceLoader.exists(_recording(line)):
		return
	if after and _voice.playing:
		_then.append([line, INF])
		return
	if not after:
		_then.clear()
	_line = line
	_voice.stream = load(_recording(line))
	_voice.play()


## Says something short about what just happened, never over another line. Only the newest
## of these waits, and not for long: by then he is somewhere else.
func remark(line: String) -> void:
	if not _voice.playing:
		say(line)
	elif line != "" and line != _line:
		_then = _then.filter(func(wait: Array) -> bool: return wait[1] == INF)
		_then.append([line, Time.get_ticks_msec() + PATIENCE])


func speaking() -> bool:
	return _voice.playing


func _next_line() -> void:
	while _then and not _voice.playing:
		var wait: Array = _then.pop_front()
		if wait[1] > Time.get_ticks_msec():
			say(wait[0], true)


func hush() -> void:
	_then.clear()
	_voice.stop()


## An app or a page that isn't on screen makes no sound.
func rest(away: bool) -> void:
	AudioServer.set_bus_mute(0, away or not Settings.sound)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		rest(true)
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		rest(false)
