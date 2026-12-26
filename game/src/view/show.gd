class_name Show
extends RefCounted
## What is on screen right now, easing towards what the rules say. The rules jump from
## step to step; everything drawn reads from here instead, so it moves.

## Something to see happened: hit, gone, key, goal, shift, refuse, power, stage, land.
signal moment(what: String, at: Vector3)

## How far apart the rows of an open room are: up, and between one's far side and the next one's
## near side. A phone on its side has less height for them.
const RISE := Vector2(2.2, 0.7)
const RISE_LOW := Vector2(1.15, 0.45)
## In free play: how deep the strip round him is, and how many layers of it are shown.
const STRIP := 5.0
const SEEN := 5
## Half the thickness of a cut-out in the Flat.
const PAPER := 0.36

var room: Room
var state: State
## Looking at another dimension without going there. 0 when not.
var peek := 0
## Where he is, easing. In an open room he is drawn at spot().
var at := Vector3.ZERO
var layer := 0.0
## 1 right after a beat, falling to 0: how far moving things still have to go.
var lag := 0.0
## 1 a spark, 0 a body.
var spark := 1.0
## 1 a paper cut-out, 0 solid.
var flat := 0.0
## 1 in two places at once.
var twin := 0.0
## 1 when a room with rows lies open: all its layers beside each other.
var open := 0.0
## The layers something was in his way in, and how much of that is still to be seen.
var bumped := PackedInt32Array()
var bump := 0.0
## RISE, or RISE_LOW on a low screen.
var apart := RISE
## -1 feet up, 1 feet down.
var upright := 1.0
## Which way he faces, round the up axis.
var yaw := 0.0
## Quarter turns, eased.
var turn := 0.0
var hush := 0.0
var shake := 0.0
var hop := 1.0
var hop_left := false
var since_move := 0.0
var time := 0.0
var won := 0.0
## Seconds left of being caught: he is still where it happened, and then back at the start.
var lost := 0.0
var lost_by := ""
var _after: State
var _drop := 0.0
## 0 while there is no body, right after he was caught, to 1.
var form := 1.0
## In free play: the part of the place that is shown, all of it or a strip round him once it
## lies open, and the first of the rows on screen.
var low := Vector3.ONE * -INF
var high := Vector3.ONE * INF
var first := 0.0
## How far along it goes each way: no further than can be seen.
var reach := 10.0
var _roof := false
var _roof_of := -1
## Set by a drag: how far the player has leaned the camera.
var lean := Vector2.ZERO
## Less movement, for those who asked for it.
var still := false

## Cells a second for one step on its own, and for a walk. A walk is one even glide: each
## step ends just as the next one begins.
const STROLL := 5.6
const WALK := 1 / Repeater.NEXT
## A step this soon after the last one is part of a walk.
const SOON := 0.24
## How long a player gets to see what caught him.
const LOST := 1.15

var _face := 0.0
var _speed := STROLL


func _init(r: Room, s: State) -> void:
	room = r
	state = s
	jump(s)


func stage() -> Room.Stage:
	return room.stages[state.stage]


func dim() -> int:
	return peek if peek else state.dim


func say(what: String, where := spot()) -> void:
	moment.emit(what, where)


## How far a layer is moved aside while the room lies open: up and away, like the next step of a
## stair. Nothing else about it changes, so what one sees there is what is there.
func rise(row: float) -> Vector3:
	if open <= 0 or not by_rows():
		return Vector3.ZERO
	if stage().free:
		return (Vector3.UP * apart.x - back() * (STRIP + apart.y)) * row * open
	# Under a roof each row needs all of its own height, or the roof before it would hide it.
	return Vector3(0, maxf(apart.x, room.size.y - 1.7) if is_roofed() else apart.x, -(stage().depth() + apart.y)) * row * open


## Towards who is looking, along the floor.
func back() -> Vector3:
	return Vector3(sin(angle()), 0, cos(angle()))


## Is this stage one that can lie open?
func by_rows() -> bool:
	if stage().free:
		return true
	return room.rows and (stage().dims.has(4) or not room.dims.has(4))


## Is there a ceiling?
func is_roofed() -> bool:
	if _roof_of != state.stage:
		_roof_of = state.stage
		var top := room.size.y - 1
		_roof = stage().part.to.y == top and stage().walls.any(func(w: Box4) -> bool: return w.from.y == top)
	return _roof


## How many rows are on the screen when it lies open.
func rows_seen() -> int:
	return mini(room.size.w, SEEN) if stage().free else room.size.w


## Is this row one of them?
func sees(row: int) -> bool:
	return not stage().free or row > first - 0.6 and row < first + SEEN - 0.4


## In a strip: is this so far off that nothing of it can be seen?
func misses(box: Box4) -> bool:
	var line := Rules.line_axis(state.turn)
	return (
		box.to[line] < at[line] - reach or box.from[line] > at[line] + reach
		or box.to[2 - line] < low[2 - line] or box.from[2 - line] > high[2 - line]
		or box.to.y < low.y or box.from.y > high.y
	)


## Free play is far too big to lie open all at once.
func _cut_strip(k: float) -> void:
	first = lerpf(first, clampf(state.at.w - (SEEN - 1) / 2.0, 0, room.size.w - SEEN), k)
	# Narrow long before the rows are apart.
	var shut := pow(1 - open, 3)
	var depth := 2 if Rules.line_axis(state.turn) == 0 else 0
	low = Vector3.ONE * -INF
	high = Vector3.ONE * INF
	if open <= 0:
		return
	low[depth] = at[depth] - STRIP / 2 - shut * 25
	high[depth] = at[depth] + STRIP / 2 + shut * 25
	low.y = at.y - 2.5 - shut * 12
	high.y = at.y + 2.0 + shut * 12


## Where he is drawn.
func spot() -> Vector3:
	return at + rise(layer)


## Does it lie open, or is it still closing? Shut, all the layers are in the same place.
func is_open() -> bool:
	return open > 0.01 or in_rows()


## Are all the layers on screen?
func in_rows() -> bool:
	# Where he can't go into 4D himself, the layers are shown to him all the time.
	return by_rows() and (dim() == 4 or not room.dims.has(4))


## A step was refused because of what is in these layers.
func bump_into(rows: PackedInt32Array) -> void:
	bumped = rows
	bump = 1


## Everything at once where it belongs, for a new room.
func jump(s: State) -> void:
	state = s
	at = Vector3(s.at.x, s.at.y, s.at.z)
	layer = s.at.w
	lag = 0
	turn = s.turn
	upright = -s.fall
	won = 0
	open = 1.0 if in_rows() else 0.0
	if stage().free:
		_cut_strip(1)
	bump = 0
	_face = _aim(1)
	yaw = _face
	_settle_form(1)


## Back to an earlier moment, for undo and restart. He glides there.
func jump_to(s: State) -> void:
	lost = 0
	form = 1
	state = s
	lag = 0
	won = 0
	peek = 0


## The way he looks along the line.
func _aim(side: int) -> float:
	var r := Rules.right_of(state.turn)
	var way := side * r.y
	if r.x == 0:
		return PI / 2 if way > 0 else -PI / 2
	return 0.0 if way > 0 else PI


func step(o: Rules.Outcome) -> void:
	var old := state
	var next := o.state
	var same := next.stage == old.stage
	var beat := next.beat != old.beat and same
	var hit := o.has("hit")
	state = next
	if hit:
		_lose(o, next)
		return
	if beat:
		lag = 1
	var dx := next.at.x - old.at.x
	var dz := next.at.z - old.at.z
	if (dx or dz) and same:
		if next.dim >= 3:
			_face = signf(dx) * PI / 2 if dx else (0.0 if dz > 0 else PI)
		else:
			var r := Rules.right_of(next.turn)
			_face = _aim(signi((dx if r.x == 0 else dz) * r.y))
	if next.moves != old.moves:
		_speed = clampf(1 / since_move, STROLL * 0.7, WALK) if since_move < SOON else STROLL
		hop = 0
		hop_left = not hop_left
		since_move = 0
	if next.turn != old.turn:
		_face -= PI / 2
	if next.dim != old.dim and same:
		say("shift")
	if o.has("key"):
		say("key")
	if o.has("fell") and o.value("fell") > 1:
		say("land")
	if o.has("gone"):
		var p: Vector4i = o.value("gone")
		say("gone", Vector3(p.x, p.y, p.z))
	if o.has("stage"):
		say("stage")
		if not still:
			shake = 1.4
		lag = 0
	if next.won and not old.won:
		say("goal")


## Caught. Nothing jumps: he stays where it happened until it can be seen what did it.
func _lose(o: Rules.Outcome, next: State) -> void:
	for e: Array in o.events:
		if e[0] == "hit":
			lost_by = e[2]
			state = e[3]
			state.stage = next.stage
	_after = next
	_drop = 0
	lag = 1
	hop = 0
	since_move = 0
	lost = LOST
	if lost_by != "void":
		say("hit", Vector3(state.at.x, state.at.y, state.at.z) + rise(state.at.w))
		if not still:
			shake = 1


func _give_back() -> void:
	if lost_by == "void":
		say("hit")
	state = _after
	at = Vector3(state.at.x, state.at.y, state.at.z)
	layer = state.at.w
	turn = state.turn
	upright = -state.fall
	lag = 0
	form = 0
	say("shift")


func _settle_form(k: float) -> void:
	var d := dim()
	spark = lerpf(spark, 1.0 if d == 1 else 0.0, k)
	flat = lerpf(flat, 1.0 if d == 2 else 0.0, k)
	twin = lerpf(twin, 1.0 if d == 4 else 0.0, k)


## Along the floor he goes at an even pace, up and down he eases, and far away he hurries.
func _glide(dt: float) -> void:
	var goal := Vector3(state.at.x, state.at.y, state.at.z)
	if still:
		at = goal
		return
	var left := Vector2(goal.x - at.x, goal.z - at.z)
	var far := left.length()
	if far > 0:
		var go := minf(far, _speed * dt * maxf(1, far * 0.9))
		at.x += left.x / far * go
		at.z += left.y / far * go
	if lost > 0 and lost_by == "void":
		return
	at.y = Look.ease_to(at.y, goal.y, 8.0 if absf(goal.y - at.y) > 1.2 else 15.0, dt)


func tick(dt: float) -> void:
	time += dt
	since_move += dt
	form = minf(1, form + dt * 2.6)
	if lost > 0:
		lost -= dt
		if lost <= 0:
			_give_back()
	_glide(dt)
	if lost > 0 and lost_by == "void":
		# Out through the gap, faster and faster.
		_drop += dt * 26
		at.y += state.fall * _drop * maxf(0, LOST - lost - 0.12)
	layer = Look.ease_to(layer, state.at.w, 9, dt)
	open = Look.ease_to(open, 1.0 if in_rows() else 0.0, 40.0 if still else 4.2, dt)
	if absf(open - roundf(open)) < 0.001:
		open = roundf(open)
	if stage().free:
		_cut_strip(1.0 if still else 1 - exp(-6 * dt))
	bump = maxf(0, bump - dt * 1.6)
	lag = 0.0 if still else maxf(0, lag - dt * _speed)
	_settle_form(1 - exp(-(40.0 if still else 8.0) * dt))
	upright = Look.ease_to(upright, -state.fall, 9, dt)
	var ahead := fposmod(state.turn - turn, 4.0)
	turn = Look.ease_to(turn, turn + (ahead - 4 if ahead > 2 else ahead), 60.0 if still else 5.5, dt)
	yaw = Look.ease_to(yaw, yaw + wrapf(_face - yaw, -PI, PI), 12, dt)
	hush = Look.ease_to(hush, 1.0 if state.held else 0.0, 7, dt)
	hop = minf(1, hop + dt * _speed)
	shake = maxf(0, shake - dt * 2.4)
	won = won + dt if state.won else 0.0


## Which way the drawn world has turned, in radians.
func angle() -> float:
	return turn * PI / 2


## What a box shows of itself in the slice being looked at.
class Extent:
	var low := Vector3.ZERO
	var high := Vector3.ZERO
	## It crosses this slice.
	var here := false
	## In 4D: it is in the next layer, and he would touch it.
	var near := false


## `row` is the layer to look at, or -1 for the one he is in.
func extent(box: Box4, row := -1) -> Extent:
	var d := dim()
	var p := state.at
	if row >= 0:
		p.w = row
	var depth := 2 if Rules.line_axis(state.turn) == 0 else 0
	var e := Extent.new()
	e.low = Vector3(box.from.x - 0.5, box.from.y - 0.5, box.from.z - 0.5)
	e.high = Vector3(box.to.x + 0.5, box.to.y + 0.5, box.to.z + 0.5)
	var here := box.from.w <= p.w and p.w <= box.to.w
	if stage().cropped:
		var part := stage().part
		e.low = e.low.max(Vector3(part.from.x - 0.5, part.from.y - 0.5, part.from.z - 0.5))
		e.high = e.high.min(Vector3(part.to.x + 0.5, part.to.y + 0.5, part.to.z + 0.5))
		here = here and box.touches(part)
	if stage().free:
		var part := e.high.min(high) - e.low.max(low)
		# A sliver of something isn't worth showing.
		here = here and part[part.min_axis_index()] > 0.05
		if here:
			e.low = e.low.max(low)
			e.high = e.high.min(high)
	if d == 1:
		var level := box.from.y <= p.y and p.y <= box.to.y
		here = here and level
		if level:
			e.low.y = p.y - 0.62
			e.high.y = p.y + 0.62
	if d <= 2:
		var on := box.from[depth] <= p[depth] and p[depth] <= box.to[depth]
		here = here and on
		if on:
			e.low[depth] = p[depth] - PAPER
			e.high[depth] = p[depth] + PAPER
	e.here = here and (row < 0 or row == state.at.w or in_rows())
	if d == 4 and not here and row < 0:
		var body := Rules.body_of(state)
		e.near = box.from.w <= body.to.w and box.to.w >= body.from.w
	return e


## Too far along to matter in a place bigger than the picture.
func is_far(p: Vector4i) -> bool:
	if not stage().free:
		return false
	var q := Vector3(p.x, p.y, p.z)
	return absf(p.x - at.x) > 19 or is_open() and (not sees(p.w) or q != q.clamp(low, high))


## Is this single place in the slice being looked at?
func in_slice(p: Vector4i) -> bool:
	var d := dim()
	var me := state.at
	if in_rows():
		return true
	if d < 4 and p.w != me.w:
		return false
	if d == 4 and absi(p.w - me.w) > 1:
		return false
	var depth := 2 if Rules.line_axis(state.turn) == 0 else 0
	if d <= 2 and p[depth] != me[depth]:
		return false
	return d > 1 or p.y == me.y
