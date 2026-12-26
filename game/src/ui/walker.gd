class_name Walker
extends RefCounted
## Where a tap leads: the steps from here to the place nearest to it. Only steps, never a
## shift or a power, and never into something that would catch him.

## Places to look at before settling for the nearest so far.
const MOST := 320


## `goal` is a place in the room. Up and down only count between places equally near.
## `row` is the layer it is in, in a room that lies open, or -1.
static func way(room: Room, from: State, goal: Vector3, row := -1) -> PackedInt32Array:
	var ways := [Rules.RIGHT, Rules.LEFT]
	if from.dim >= 3:
		ways.append_array([Rules.FAR, Rules.NEAR])
	if row >= 0:
		ways.append_array([Rules.ANA, Rules.KATA])
	var nodes: Array = [[from, -1, -1, 0]]
	var seen := {from.at: true}
	# Places still to try, by the steps there and the steps left if nothing were in the way.
	var open := {_far(from, goal, row): [0]}
	var best := 0
	var least := _off(from, goal, row)
	for n in MOST:
		if open.is_empty() or least < 0.6:
			break
		var first: int = open.keys().min()
		var index: int = open[first].pop_back()
		if open[first].is_empty():
			open.erase(first)
		var node: Array = nodes[index]
		for what: int in ways:
			var o := Rules.act(room, node[0], what)
			if not o.ok or o.has("hit") or seen.has(o.state.at):
				continue
			seen[o.state.at] = true
			nodes.append([o.state, index, what, node[3] + 1])
			var off := _off(o.state, goal, row)
			if off < least - 0.01:
				least = off
				best = nodes.size() - 1
			if not o.state.won and o.state.stage == from.stage:
				open.get_or_add(node[3] + 1 + _far(o.state, goal, row), []).append(nodes.size() - 1)
	var acts := PackedInt32Array()
	while nodes[best][1] >= 0:
		acts.append(nodes[best][2])
		best = nodes[best][1]
	acts.reverse()
	return acts


static func _far(s: State, goal: Vector3, row: int) -> int:
	if s.dim >= 3:
		return roundi(absf(goal.x - s.at.x) + absf(goal.z - s.at.z)) + (absi(row - s.at.w) if row >= 0 else 0)
	var line := Rules.line_axis(s.turn)
	return roundi(absf(goal[line] - s.at[line]))


static func _off(s: State, goal: Vector3, row: int) -> float:
	if s.dim >= 3:
		return Vector3(goal.x - s.at.x, goal.z - s.at.z, row - s.at.w if row >= 0 else 0).length()
	var line := Rules.line_axis(s.turn)
	return absf(goal[line] - s.at[line]) + 0.02 * absf(goal.y - s.at.y)
