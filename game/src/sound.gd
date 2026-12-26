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

var _players := {}
var _levels := {}
var _goals := {}
var _effects := {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _voice := AudioStreamPlayer.new()
## What to say when the line that is playing ends.
var _then: Array[String] = []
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


## Says a line, if there is a recording of it: audio/voice/<line>.ogg. A new line
## takes over from the one before, unless it asks to wait for it.
func say(line: String, after := false) -> void:
	if after and _voice.playing:
		_then.append(line)
		return
	_voice.stop()
	if not after:
		_then.clear()
	if not Settings.speech or line == "":
		return
	var path := "res://audio/voice/%s.ogg" % line
	if ResourceLoader.exists(path):
		_voice.stream = load(path)
		_voice.play()


func speaking() -> bool:
	return _voice.playing


func _next_line() -> void:
	if _then:
		say(_then.pop_front(), true)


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
