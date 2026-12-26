extends Node
## How much work a picture is: run tests/speed.tscn with room ids, or "free" and "free4", after --. An id
## with @n begins n acts into the best way. For each it plays
## the best way and prints the time a frame takes, the part of it spent in scripts, and what
## is drawn. Only good for comparing two versions on the same machine, never as a phone's speed.

const FRAMES := 90


## Notes when the scripts of a frame begin. This node, last in line, notes when they end.
class First extends Node:
	var began := 0

	func _init() -> void:
		process_priority = -1000

	func _process(_delta: float) -> void:
		began = Time.get_ticks_usec()


var _first := First.new()
var _script := 0.0


func _process(_delta: float) -> void:
	_script += (Time.get_ticks_usec() - _first.began) / 1000.0


func _ready() -> void:
	process_priority = 1000
	add_child(_first)
	var main: Node = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await get_tree().process_frame
	await get_tree().process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Settings.picture = int(OS.get_environment("PICTURE")) if OS.has_environment("PICTURE") else 1
	Settings.apply()
	for arg in OS.get_cmdline_user_args():
		var id := arg.get_slice("@", 0)
		var way := PackedInt32Array()
		if id == "free":
			main.open_free()
			main.screen._stand(Game.free_data.places[4])
			way = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
		elif id == "free4":
			main.open_free()
			main.screen._stand(Game.free_data.places[5])
			main.screen.do(Rules.SHIFT + 4)
			way = [4, 0, 0, 5, 5, 3, 1, 1, 4, 2, 2, 5, 1, 0, 0, 0]
		else:
			var i := 0
			while Game.rooms[i].id != id:
				i += 1
			main.open_room(i)
			way = Game.rooms[i].way.duplicate()
			for n in int(arg.get_slice("@", 1)) if "@" in arg else 0:
				while main.screen.show_.lost > 0:
					await get_tree().process_frame
				main.screen.do(way[0])
				way.remove_at(0)
			await get_tree().create_timer(0.8).timeout
		for n in 20:
			await get_tree().process_frame
		var times := PackedFloat64Array()
		_script = 0
		var draws := 0.0
		var points := 0.0
		var act := 0
		var step := 0.0
		for n in FRAMES:
			if n % 8 == 0 and act < way.size() - 4:
				var began := Time.get_ticks_usec()
				main.screen.do(way[act])
				step += (Time.get_ticks_usec() - began) / 1000.0
				act += 1
			var from := Time.get_ticks_usec()
			await get_tree().process_frame
			times.append((Time.get_ticks_usec() - from) / 1000.0)
			draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			points += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		var all := 0.0
		for t in times:
			all += t
		times.sort()
		print("%-14s frame %6.1f ms, best tenth %6.1f ms, slowest tenth %6.1f ms, scripts %5.3f ms, a step %5.3f ms, %4d draws, %6d triangles" % [
			id, all / FRAMES, times[int(FRAMES * 0.1)], times[int(FRAMES * 0.9)], _script / FRAMES, step / maxi(act, 1), draws / FRAMES, points / FRAMES,
		])
	get_tree().quit()
