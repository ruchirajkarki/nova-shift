extends SceneTree
## How long a hint takes from places nobody planned: part of the best way, then some steps
## at random. And whether a tap from there leads somewhere. Rooms can be named after --, to share the work out.

const TRIES := 8


func _init() -> void:
	seed(7)
	var only := OS.get_cmdline_user_args()
	var slowest := 0.0
	var slow := 0.0
	var bad := 0
	for data: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/rooms.json")).rooms:
		if only and not only.has(data.id):
			continue
		var room := Room.from_data(data)
		var worst := 0.0
		var stuck := 0
		var unsure := 0
		var said := ""
		for i in TRIES:
			var s := _wander(room, i)
			var from := Time.get_ticks_usec()
			var solver := Solver.new(room, s)
			solver.run(-1)
			var took := (Time.get_ticks_usec() - from) / 1000.0
			for act in solver.acts:
				s = Rules.act(room, s, act).state
			if solver.acts and not s.won and s.stage == solver.first.stage:
				bad += 1
				print("BAD ms: the way for %s doesn't lead out" % room.id)
			slow = maxf(slow, _tap(room, solver.first))
			stuck += int(solver.acts.is_empty())
			unsure += int(not solver.sure)
			if took > worst:
				worst = took
				said = "at %s dim %d beat %d, %d acts" % [solver.first.at, solver.first.dim, solver.first.beat, solver.acts.size()]
		slowest = maxf(slowest, worst)
		print("%-14s %6.0f ms, %d of %d with no way on (%d not certain), %s" % [room.id, worst, stuck, TRIES, unsure, said])
	print("slowest %.0f ms, slowest tap to move %.0f ms" % [slowest, slow])
	bad += _lost
	quit(1 if bad else 0)


var _lost := 0


## Taps somewhere in the room, and walks there. Every step has to be one that can be taken.
func _tap(room: Room, s: State) -> float:
	var goal := Vector3(randi() % room.size.x, s.at.y, randi() % room.size.z)
	var from := Time.get_ticks_usec()
	var way := Walker.way(room, s, goal)
	var took := (Time.get_ticks_usec() - from) / 1000.0
	for what in way:
		var o := Rules.act(room, s, what)
		if not o.ok or o.has("hit"):
			_lost += 1
			print("BAD ms: a tap in %s walks into trouble" % room.id)
			break
		s = o.state
	return took


func _wander(room: Room, i: int) -> State:
	var s := Rules.begin(room)
	for k in room.way.size() * i / TRIES:
		s = Rules.act(room, s, room.way[k]).state
	for k in 4 + i * 2:
		var can := Rules.choices(room, s)
		var o := Rules.act(room, s, can[randi() % can.size()])
		if o.ok and not o.state.won:
			s = o.state
	return s
