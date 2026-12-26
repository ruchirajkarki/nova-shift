class_name Solver
extends RefCounted
## The best way from one moment to the end of its stage: the fewest shifts and powers
## first, then the fewest moves. The same search as packages/nova-shift/src/solver.ts, cut
## into slices so a phone never has to wait for it, and done as soon as it is back on the
## best way that the TypeScript one found. It first heads straight for that way, so that
## there is an answer early, and after PATIENCE settles for the best it has.

## Microseconds of searching for the very best when a good way is known, and for any at all.
const PATIENCE := 600_000
const LIMIT := 2_000_000
## Places to try on the way straight back.
const STRAIGHT := 1200

var room: Room
var first: State
## The acts, once `done`. Empty when there is no way.
var acts := PackedInt32Array()
var done := false
## False when it stopped before trying everything, so that no acts proves nothing.
var sure := true
## Look for as long as it takes. The tests do.
var thorough := false

## Places on the known best way: the key without what is left to spend -> [state, acts after].
var _known := {}
## The same places seen by the search -> every state it was there in.
var _seen := {}
## The known best way again, by place alone: the acts after it. The clock may stand elsewhere.
var _near := {}
var _way: Array[State] = []
## A way that works, though a better one may turn up.
var _good := PackedInt32Array()
var _spent := 0
## Each node is [state, index of the node before it, act, is it the end].
var _nodes: Array = []
## Nodes by the moves it took to reach them. `_later` costs one shift or power more.
var _queue: Array[PackedInt32Array] = []
var _later: Array[PackedInt32Array] = []
var _moves := 0
var _next := 0
## Nobody waits for this any more.
var _stopped := false
## Searches on threads of their own: the task -> the solver.
static var _running := {}


func _init(r: Room, from: State) -> void:
	room = r
	first = from
	_nodes.append([from, -1, -1, false])
	_queue = [PackedInt32Array([0])]


## Walks the best way once, to know every place on it that belongs to this stage.
func _learn() -> void:
	var s := Rules.begin(room)
	for i in room.way.size():
		if s.stage == first.stage:
			_known[_key(s)] = [s, i]
			_near[_place(s)] = i
			_way.append(s)
		s = Rules.act(room, s, room.way[i]).state


## Searches for about this long, in microseconds. Below zero: until it is done.
func run(time: int) -> bool:
	if _known.is_empty():
		_learn()
		if not thorough:
			_good = _head_back()
	var from := Time.get_ticks_usec()
	while not done:
		if _stopped:
			sure = false
			return true
		_one()
		var gone := Time.get_ticks_usec() - from
		if not done and not thorough and _spent + gone > (PATIENCE if _good else LIMIT):
			acts = _good
			sure = not _good.is_empty()
			done = true
		elif time >= 0 and gone > time:
			_spent += gone
			return done
	return true


func _one() -> void:
	if _moves >= _queue.size():
		if _later.is_empty():
			done = true
			return
		_queue = _later
		_later = []
		_moves = 0
		_next = 0
		return
	if _next >= _queue[_moves].size():
		_moves += 1
		_next = 0
		return
	var index := _queue[_moves][_next]
	_next += 1
	var node: Array = _nodes[index]
	if node[3]:
		acts = _path_to(_nodes, index)
		done = true
		return
	var s: State = node[0]
	var id := _key(s)
	if _known.has(id) and _enough(s, _known[id][0]):
		_join(index, _known[id][1])
		return
	# The cheapest and shortest ways come first, so whoever was here before with as much left
	# has already tried all that could be tried now.
	var before: Array = _seen.get_or_add(id, [])
	for was: State in before:
		if _enough(was, s):
			return
	before.append(s)
	for what in Rules.choices(room, s):
		var o := Rules.act(room, s, what)
		if not o.ok or o.has("hit"):
			continue
		var free := what < Rules.SHIFT
		var into := _queue if free else _later
		var at := _moves + (1 if free else 0)
		while into.size() <= at:
			into.append(PackedInt32Array())
		into[at].append(_nodes.size())
		_nodes.append([o.state, index, what, o.state.won or o.state.stage != first.stage])


## Goes for the known way by whatever step brings him closest to it. Not the best way back,
## but an early one.
func _head_back() -> PackedInt32Array:
	var nodes: Array = [[first, -1, -1]]
	var seen := {_key(first): true}
	# Places still to try, by how far they are from the known way.
	var near := {_away(first): [0]}
	for n in STRAIGHT:
		if near.is_empty() or _stopped:
			break
		var least: int = near.keys().min()
		var index: int = near[least].pop_front()
		if near[least].is_empty():
			near.erase(least)
		var s: State = nodes[index][0]
		if least == 0:
			var way := _try(nodes, index, _near[_place(s)])
			if way:
				return way
		for what in Rules.choices(room, s):
			var o := Rules.act(room, s, what)
			if not o.ok or o.has("hit") or o.state.stage != first.stage:
				continue
			var id := _key(o.state)
			if seen.has(id):
				continue
			seen[id] = true
			near.get_or_add(_away(o.state), []).append(nodes.size())
			nodes.append([o.state, index, what])
	return PackedInt32Array()


## Roughly how many acts from the nearest place on the known way.
func _away(s: State) -> int:
	if _near.has(_place(s)):
		return 0
	var least := 1000
	for t in _way:
		var d := s.at - t.at
		var far := absi(d.x) + absi(d.y) + absi(d.z) + absi(d.w) + 3 * int(s.dim != t.dim)
		far += 3 * posmod(t.turn - s.turn, 4) + 3 * int(s.fall != t.fall) + 9 * int(s.keys != t.keys)
		least = mini(least, far)
	return least + 1


## The rest of the known way from here, after waiting for the right moment. Empty if the
## clock never fits.
func _try(nodes: Array, index: int, from: int) -> PackedInt32Array:
	var way := _path_to(nodes, index)
	var start: State = nodes[index][0]
	for wait in room.stages[first.stage].cycle:
		var s := start
		var rest := PackedInt32Array()
		for i in range(from, room.way.size()):
			var o := Rules.act(room, s, room.way[i])
			if not o.ok or o.has("hit"):
				break
			s = o.state
			rest.append(room.way[i])
			if s.won or s.stage != first.stage:
				return way + rest
		var o := Rules.act(room, start, Rules.WAIT)
		if not o.ok or o.has("hit"):
			break
		start = o.state
		way.append(Rules.WAIT)
	return PackedInt32Array()


## The acts that lead to this node.
func _path_to(nodes: Array, index: int) -> PackedInt32Array:
	var way := PackedInt32Array()
	var node: Array = nodes[index]
	while node[1] >= 0:
		way.append(node[2])
		node = nodes[node[1]]
	way.reverse()
	return way


## Has he got as much left as he had here on the known way?
func _enough(s: State, was: State) -> bool:
	return (
		s.shifts >= was.shifts and s.powers.x >= was.powers.x and s.powers.y >= was.powers.y
		and s.powers.z >= was.powers.z and s.powers.w >= was.powers.w
	)


## Back on the known way: the acts to get here, and the rest of this stage from there.
func _join(index: int, from: int) -> void:
	acts = _path_to(_nodes, index)
	var s: State = _nodes[index][0]
	for i in range(from, room.way.size()):
		acts.append(room.way[i])
		s = Rules.act(room, s, room.way[i]).state
		if s.won or s.stage != first.stage:
			break
	done = true


## One number for everything that can change what happens next.
func _key(s: State) -> int:
	var stage := room.stages[s.stage]
	var k := _place(s) * stage.cycle + s.beat
	k = k * (Rules.PAUSE_BEATS + 1) + s.held
	if stage.follower >= 0:
		k = k * (room.size.x + 1) + s.foe + 1
	# The echo only matters for the plates it will stand on.
	for i in stage.echo:
		var n := s.trail.size() - 1 - i
		for hatch in stage.hatches:
			k = k * 2 + (int(Rules.body_of(s.trail[n]).holds(hatch.plate)) if n >= 0 else 0)
	return k


## The part of that which is only about him, and not about the clock.
func _place(s: State) -> int:
	var size := room.size
	var k := s.at.x + size.x * (s.at.y + size.y * (s.at.z + size.z * s.at.w))
	k = k * 4 + s.dim - 1
	k = k * 4 + s.turn
	k = k * 2 + (1 if s.fall > 0 else 0)
	k = k * 2 + int(s.thin)
	return (k << room.stages[s.stage].keys.size()) + s.keys


## Searches on a thread of its own, so the picture never waits. `ready` hears about it on
## the main thread. Where there are no threads, as in a browser, call run() bit by bit.
func start(ready: Callable) -> void:
	var task := [0]
	task[0] = WorkerThreadPool.add_task(func() -> void:
		run(-1)
		_over.call_deferred(task, ready))
	_running[task[0]] = self


func _over(task: Array, ready: Callable) -> void:
	# A task that nobody waited for would keep its thread.
	if _running.erase(task[0]):
		WorkerThreadPool.wait_for_task_completion(task[0])
	if not _stopped and ready.is_valid():
		ready.call(self)


## Gives up at once, and tells nobody.
func stop() -> void:
	_stopped = true


## Before the game quits: a search that still ran then would take the app down with it.
static func stop_all() -> void:
	for solver: Solver in _running.values():
		solver.stop()
	for task: int in _running:
		WorkerThreadPool.wait_for_task_completion(task)
	_running.clear()
