class_name Rules
extends RefCounted
## The rules, step for step the same as packages/nova-shift/src/rules.ts. Nova is as wide
## as the dimension he is in: three cells along every axis he has, one along the rest.
## Time moves in beats, one for each step he takes, so nothing here needs a clock.
## tests/run.gd replays thousands of acts from the TypeScript rules and compares.

## Acts: a step is 0 to 6, a shift is 10 plus the dimension, the power is 20.
enum { RIGHT, LEFT, FAR, NEAR, ANA, KATA, WAIT }
const SHIFT := 10
const POWER := 20

## How long Pause holds everything but Nova, in steps.
const PAUSE_BEATS := 4

## Refusals.
const WALL := "wall"
const DROP := "drop"
const TIGHT := "tight"
const SPENT := "spent"
const NEVER := "never"
const SEEN := "seen"


class Outcome:
	var ok := false
	var why := ""
	var state: State
	## Each one is [name, value]: key, hit, fell, stage, won, shoved, gone, tide. A hit also
	## has what did it, and the moment it happened in.
	var events: Array = []

	func has(what: String) -> bool:
		for e: Array in events:
			if e[0] == what:
				return true
		return false

	func value(what: String) -> Variant:
		for e: Array in events:
			if e[0] == what:
				return e[1]
		return null


static func _no(why: String) -> Outcome:
	var o := Outcome.new()
	o.why = why
	return o


static func _yes(state: State, events: Array = []) -> Outcome:
	var o := Outcome.new()
	o.ok = true
	o.state = state
	o.events = events
	return o


## The world axis and direction of "right" after so many quarter turns.
static func right_of(turn: int) -> Vector2i:
	return [Vector2i(0, 1), Vector2i(2, -1), Vector2i(0, -1), Vector2i(2, 1)][posmod(turn, 4)]


## The same for "far".
static func far_of(turn: int) -> Vector2i:
	return [Vector2i(2, -1), Vector2i(0, -1), Vector2i(2, 1), Vector2i(0, 1)][posmod(turn, 4)]


## The axis he keeps when he goes flat.
static func line_axis(turn: int) -> int:
	return 2 if turn % 2 else 0


## How far his body reaches from its middle along each axis.
static func reach(dim: int, turn: int, thin: bool) -> Vector4i:
	if dim == 4:
		return Vector4i(1, 1, 1, 0 if thin else 1)
	if dim == 3:
		return Vector4i(1, 1, 1, 0)
	var tall := 1 if dim == 2 else 0
	return Vector4i(0, tall, 1, 0) if turn % 2 else Vector4i(1, tall, 0, 0)


static func body_box(at: Vector4i, dim: int, turn: int, thin: bool) -> Box4:
	var r := reach(dim, turn, thin)
	return Box4.new(at - r, at + r)


static func body_of(s: State) -> Box4:
	return body_box(s.at, s.dim, s.turn, s.thin)


static func _ball_touches(ball: Room.Ball, beat: int, body: Box4) -> bool:
	var c := Vector4i(ball.at.x, ball.at.y, ball.at.z, ball.layer(beat))
	var d := c.clamp(body.from, body.to) - c
	# Half a cell of room, so a ball that only brushes a corner is not in the way.
	return d.x * d.x + d.y * d.y + d.z * d.z + d.w * d.w < ball.r * ball.r


## The echo of him, once it has started.
static func echo_of(stage: Room.Stage, s: State) -> State:
	return s.trail[0] if stage.echo and s.trail.size() == stage.echo else null


## Is somebody standing on this plate? It counts where he is, not where he is going.
static func pressed(stage: Room.Stage, s: State, plate: Vector4i) -> bool:
	if body_of(s).holds(plate):
		return true
	var echo := echo_of(stage, s)
	return echo != null and body_of(echo).holds(plate)


## Can the beam's light get to this cell? Walls, shut gates and shut doors stop it.
static func lit_by(room: Room, s: State, beam: Room.Beam, cell: Vector4i) -> bool:
	var p := beam.points(s.turn, s.beat)
	for i in 4:
		if i != p.x and (cell[i] < beam.from[i] or cell[i] > beam.to[i]):
			return false
	var edge := beam.to[p.x] if p.y > 0 else beam.from[p.x]
	if (cell[p.x] - edge) * p.y <= 0:
		return false
	var start := cell
	start[p.x] = edge + p.y
	var path := Box4.new(start, cell) if p.y > 0 else Box4.new(cell, start)
	var stage := room.stages[s.stage]
	for wall in stage.walls:
		if wall.touches(path):
			return false
	for gate in stage.gates:
		if gate.shut(s.beat) and gate.touches(path):
			return false
	for door in stage.doors:
		if not (s.keys & (1 << door.key)) and door.touches(path):
			return false
	for mover in stage.movers:
		if mover.box(s.beat).touches(path):
			return false
	for ball in stage.balls:
		if not ball.moving and _ball_touches(ball, s.beat, path):
			return false
	return true


static func _seen_by(room: Room, s: State, beam: Room.Beam) -> bool:
	var box := body_of(s)
	var p := beam.points(s.turn, s.beat)
	# Whatever reaches him reaches the side of him that is nearest to it.
	if p.y > 0:
		box.to[p.x] = box.from[p.x]
	else:
		box.from[p.x] = box.to[p.x]
	for x in range(box.from.x, box.to.x + 1):
		for y in range(box.from.y, box.to.y + 1):
			for z in range(box.from.z, box.to.z + 1):
				for w in range(box.from.w, box.to.w + 1):
					if lit_by(room, s, beam, Vector4i(x, y, z, w)):
						return true
	return false


## Can a body be at this place at this beat? `was` is where he is now: a gate never shuts
## on him.
static func fits(room: Room, s: State, box: Box4, was: Box4) -> bool:
	var a := box.from
	var b := box.to
	var size := room.size
	for i in 4:
		# Thin or not, he keeps the width of a body from the edge, or he could never grow back.
		var edge := 1 if size[i] > 2 else 0
		@warning_ignore("integer_division")
		var c := (a[i] + b[i]) / 2
		if c < edge or c >= size[i] - edge:
			return false
	var stage := room.stages[s.stage]
	for wall in stage.walls:
		if wall.touches(box):
			return false
	for door in stage.doors:
		if not (s.keys & (1 << door.key)) and door.touches(box):
			return false
	for ball in stage.balls:
		if not ball.moving and _ball_touches(ball, s.beat, box):
			return false
	for mover in stage.movers:
		if mover.box(s.beat).touches(box):
			return false
	for beam in stage.beams:
		if beam.touches(box):
			return false
	if s.foe >= 0 and a.x <= s.foe and b.x >= s.foe:
		return false
	for hatch in stage.hatches:
		if hatch.touches(box) and not hatch.touches(was) and not pressed(stage, s, hatch.plate):
			return false
	for gate in stage.gates:
		if gate.shut(s.beat) and gate.touches(box) and not gate.touches(was):
			return false
	return true


static func _caught(room: Room, s: State) -> bool:
	var stage := room.stages[s.stage]
	var box := body_of(s)
	for beam in stage.beams:
		if _seen_by(room, s, beam):
			return true
	for lamp in stage.lamps:
		var age := s.beat % lamp.every
		while true:
			if absi(lamp.speed) * age > lamp.reach or (lamp.speed == 0 and age >= lamp.every):
				break
			var front := lamp.at + lamp.speed * age
			var back := front - (-1 if lamp.speed < 0 else 1) * (lamp.length - 1)
			if lamp.burns(age) and mini(front, back) <= box.to.x and maxi(front, back) >= box.from.x:
				return true
			age += lamp.every
	for ball in stage.balls:
		if ball.moving and _ball_touches(ball, s.beat, box):
			return true
	return false


## Is anything solid right under his feet?
static func _stands_on(room: Room, s: State, box: Box4) -> bool:
	var row := box.from.y - 1 if s.fall < 0 else box.to.y + 1
	if row < 0 or row >= room.size.y:
		return false
	var under := Box4.new(box.from, box.to)
	under.from.y = row
	under.to.y = row
	var stage := room.stages[s.stage]
	for wall in stage.walls:
		if wall.touches(under):
			return true
	for door in stage.doors:
		if not (s.keys & (1 << door.key)) and door.touches(under):
			return true
	for gate in stage.gates:
		if gate.shut(s.beat) and gate.touches(under):
			return true
	for ball in stage.balls:
		if not ball.moving and _ball_touches(ball, s.beat, under):
			return true
	for mover in stage.movers:
		if mover.box(s.beat).touches(under):
			return true
	for beam in stage.beams:
		if beam.touches(under):
			return true
	for hatch in stage.hatches:
		if hatch.touches(under) and not pressed(stage, s, hatch.plate):
			return true
	return false


const NOWHERE := Vector4i(-9999, 0, 0, 0)


## The layers in which something is in the way of this step, for showing why it was refused.
static func blocked_rows(room: Room, s: State, what: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	if s.dim != 4 or what > KATA:
		return out
	var at := s.at
	if what == ANA or what == KATA:
		at.w += 1 if what == ANA else -1
	else:
		var way := right_of(s.turn) if what <= LEFT else far_of(s.turn)
		at[way.x] += way.y if what == RIGHT or what == FAR else -way.y
	var box := body_box(at, 4, s.turn, s.thin)
	var stage := room.stages[s.stage]
	for w in range(box.from.w, box.to.w + 1):
		var one := Box4.new(box.from, box.to)
		one.from.w = w
		one.to.w = w
		var hit := stage.walls.any(func(b: Box4) -> bool: return b.touches(one))
		hit = hit or stage.movers.any(func(m: Room.Mover) -> bool: return m.box(s.beat).touches(one))
		hit = hit or stage.balls.any(func(b: Room.Ball) -> bool: return not b.moving and _ball_touches(b, s.beat, one))
		hit = hit or stage.gates.any(func(g: Room.Gate) -> bool: return g.shut(s.beat) and g.touches(one))
		hit = hit or stage.doors.any(func(d: Room.Door) -> bool: return not (s.keys & (1 << d.key)) and d.touches(one))
		if hit:
			out.append(w)
	return out


## Where he lands from here, or NOWHERE if there is nothing below. A line has no down.
static func _land(
	room: Room, s: State, at: Vector4i, dim: int, turn: int, thin: bool, was: Box4
) -> Vector4i:
	if dim == 1:
		return at
	var box := body_box(at, dim, turn, thin)
	while true:
		if _stands_on(room, s, box):
			return at
		var y := at.y + s.fall
		if y < 1 or y > room.size.y - 2:
			return NOWHERE
		var next := Box4.new(box.from, box.to)
		next.from.y += s.fall
		next.to.y += s.fall
		if not fits(room, s, next, was):
			return at
		at.y = y
		box = next
	return NOWHERE


static func begin(room: Room, index := 0) -> State:
	var stage := room.stages[index]
	var s := State.new()
	s.stage = index
	s.at = stage.start
	s.dim = stage.dim
	s.foe = stage.follower
	s.shifts = stage.shifts
	s.powers = stage.powers
	return s


static func _again(room: Room, index: int, old: State) -> State:
	var s := begin(room, index)
	s.moves = old.moves
	s.used_shifts = old.used_shifts
	s.used_powers = old.used_powers
	return s


## Keys, the goal, and the next stage. May change `s`, which must be new.
static func _settle(room: Room, s: State, events: Array) -> Outcome:
	var stage := room.stages[s.stage]
	var box := body_of(s)
	for i in stage.keys.size():
		if s.keys & (1 << i) or not box.holds(stage.keys[i].at(s.beat)):
			continue
		s.keys |= 1 << i
		events.append(["key", i])
	if box.holds(stage.goal):
		if s.stage + 1 < room.stages.size():
			s = _again(room, s.stage + 1, s)
			events.append(["stage", s.stage])
		else:
			s.won = true
			events.append(["won", 0])
	return _yes(s, events)


## Shoved by every block that has just moved into him, or NOWHERE if there is no room.
static func _shove(room: Room, s: State, before: int) -> Vector4i:
	var at := s.at
	for mover in room.stages[s.stage].movers:
		if mover.box(s.beat).touches(body_box(at, s.dim, s.turn, s.thin)):
			at += mover.off(s.beat) - mover.off(before)
	if at == s.at:
		return at
	return at if fits(room, s, body_box(at, s.dim, s.turn, s.thin), body_of(s)) else NOWHERE


static func _column(x: int) -> Box4:
	return Box4.new(Vector4i(x, 0, 0, 0), Vector4i(x, 99, 99, 99))


static func _shut_at(stage: Room.Stage, beat: int, x: int) -> bool:
	for gate in stage.gates:
		if gate.shut(beat) and gate.touches(_column(x)):
			return true
	return false


## The Follower takes its step, and a gate may shut on it. Changes `s`.
static func _follow(stage: Room.Stage, s: State, stepped: bool, events: Array) -> void:
	var next := s.foe + (signi(s.at.x - s.foe) if stepped else 0)
	var stopped := _shut_at(stage, s.beat, next)
	for wall in stage.walls:
		stopped = stopped or wall.touches(_column(next))
	if not stopped:
		s.foe = next
	if _shut_at(stage, s.beat, s.foe):
		events.append(["gone", Vector4i(s.foe, s.at.y, s.at.z, s.at.w)])
		s.foe = -1


## A beat passes, and whatever moves, moves. May change `s`, which must be new. `old` is
## the moment before the beat.
static func _tick(room: Room, s: State, events: Array, old: State, stepped := true) -> Outcome:
	var stage := room.stages[s.stage]
	var before := s.beat
	var held := s.held > 0
	if held:
		s.held -= 1
	else:
		s.beat = (s.beat + 1) % stage.cycle
	if stage.echo:
		var trail := s.trail.duplicate()
		trail.append(old.body())
		if trail.size() > stage.echo:
			trail.pop_front()
		s.trail = trail
	if not held:
		if stage.tide and stage.tide[s.beat % stage.tide.length()] == "#":
			s.fall = -s.fall
			events.append(["tide", 0])
		if s.foe >= 0:
			_follow(stage, s, stepped, events)
	var at := _shove(room, s, before)
	if at != NOWHERE and at != s.at:
		events.append(["shoved", 0])
		s.at = at
	# Right behind him it doesn't wait for a step any more.
	var near := 1 if stepped or held else 2
	var landed := NOWHERE
	if at != NOWHERE and not (s.foe >= 0 and absi(s.foe - s.at.x) <= near):
		landed = _land(room, s, s.at, s.dim, s.turn, s.thin, body_of(s))
	var was := s.at
	if landed != NOWHERE:
		s.at = landed
	if landed == NOWHERE or _caught(room, s):
		events.append(["hit", was, _by(room, s, at, landed), s])
		var next := _again(room, s.stage, s)
		next.keys = s.keys
		return _yes(next, events)
	if landed.y != was.y:
		events.append(["fell", absi(landed.y - was.y)])
	return _settle(room, s, events)


## What caught him, for the words and the picture. `s` is the moment it did.
static func _by(room: Room, s: State, at: Vector4i, landed: Vector4i) -> String:
	if at == NOWHERE:
		return "crushed"
	if landed != NOWHERE:
		var stage := room.stages[s.stage]
		for beam in stage.beams:
			if _seen_by(room, s, beam):
				return "beam"
		return "light" if stage.lamps and s.dim == 1 else "ball"
	return "foe" if s.foe >= 0 and absi(s.foe - s.at.x) <= 2 else "void"


## Beats until down turns over by itself, or 0 where it never does.
static func until_tide(room: Room, s: State) -> int:
	var tide := room.stages[s.stage].tide
	if not tide.contains("#"):
		return 0
	var n := 1
	while tide[(s.beat + n) % tide.length()] != "#":
		n += 1
	return n + s.held


## Where he lands if down turns over while he is right here, or NOWHERE.
static func thrown_to(room: Room, s: State) -> Vector4i:
	var over := s.copy()
	over.fall = -s.fall
	over.beat = (s.beat + until_tide(room, s) - s.held) % room.stages[s.stage].cycle
	return _land(room, over, over.at, over.dim, over.turn, over.thin, body_of(over))


## The steps that would get him caught right now. Shown before he takes them.
static func risks(room: Room, s: State) -> PackedInt32Array:
	var out := PackedInt32Array()
	if s.won or not (room.stages[s.stage].has_time() or s.foe >= 0):
		return out
	for what in choices(room, s):
		if what <= WAIT and act(room, s, what).has("hit"):
			out.append(what)
	return out


static func _step(room: Room, state: State, way: int) -> Outcome:
	var events: Array = []
	var s := state.copy()
	s.moves += 1
	if way == WAIT:
		return _tick(room, s, events, state, false)
	if (way == FAR or way == NEAR) and s.dim < 3:
		return _no(NEVER)
	if (way == ANA or way == KATA) and s.dim < 4:
		return _no(NEVER)
	var go := Vector4i.ZERO
	match way:
		RIGHT, LEFT:
			var r := right_of(s.turn)
			go[r.x] = r.y if way == RIGHT else -r.y
		FAR, NEAR:
			var f := far_of(s.turn)
			go[f.x] = f.y if way == FAR else -f.y
		ANA:
			go.w = 1
		KATA:
			go.w = -1
	var was := body_of(state)
	var at := state.at + go
	if not fits(room, state, Box4.new(was.from + go, was.to + go), was):
		# One cell up is a stair, and he climbs it by himself.
		var up := Vector4i(0, -s.fall, 0, 0)
		if (
			s.dim == 1
			or go.w != 0
			or not fits(room, state, Box4.new(was.from + up, was.to + up), was)
			or not fits(room, state, Box4.new(was.from + up + go, was.to + up + go), was)
		):
			return _no(WALL)
		at += up
	var landed := _land(room, state, at, s.dim, s.turn, s.thin, was)
	if landed == NOWHERE:
		return _no(DROP)
	var cells := absi(landed.y - at.y)
	if cells > 1:
		events.append(["fell", cells])
	s.at = landed
	return _tick(room, s, events, state)


static func _shift(room: Room, state: State, dim: int) -> Outcome:
	var stage := room.stages[state.stage]
	if dim == state.dim or not stage.dims.has(dim):
		return _no(NEVER)
	if not state.shifts:
		return _no(SPENT)
	var was := body_of(state)
	if not fits(room, state, body_box(state.at, dim, state.turn, false), was):
		return _no(TIGHT)
	var landed := _land(room, state, state.at, dim, state.turn, false, was)
	if landed == NOWHERE:
		return _no(DROP)
	var s := state.copy()
	s.dim = dim
	s.thin = false
	s.at = landed
	if not stage.free:
		s.shifts -= 1
	s.used_shifts += 1
	if _caught(room, s):
		return _no(SEEN)
	var cells := absi(landed.y - state.at.y)
	return _settle(room, s, [["fell", cells]] if cells else [])


static func _power(room: Room, state: State) -> Outcome:
	var i := state.dim - 1
	if not room.stages[state.stage].powers[i]:
		return _no(NEVER)
	if not state.powers[i]:
		return _no(SPENT)
	var s := state.copy()
	if not room.stages[state.stage].free:
		s.powers[i] -= 1
	s.used_powers += 1
	match state.dim:
		1:
			if state.held == PAUSE_BEATS:
				return _no(NEVER)
			s.held = PAUSE_BEATS
			return _yes(s)
		3:
			s.turn = (s.turn + 1) % 4
			# A beam comes round with the room, and he won't turn it onto himself.
			return _no(SEEN) if _caught(room, s) else _yes(s)
		4:
			if state.thin:
				return _no(NEVER)
			s.thin = true
			return _yes(s)
	s.fall = -s.fall
	var landed := _land(room, s, s.at, s.dim, s.turn, s.thin, body_of(s))
	if landed == NOWHERE:
		return _no(DROP)
	var cells := absi(landed.y - state.at.y)
	s.at = landed
	if _caught(room, s):
		return _no(SEEN)
	return _settle(room, s, [["fell", cells]] if cells else [])


static func act(room: Room, state: State, what: int) -> Outcome:
	if state.won:
		return _no(NEVER)
	if what == POWER:
		return _power(room, state)
	if what > SHIFT:
		return _shift(room, state, what - SHIFT)
	return _step(room, state, what)


## Everything he could try from here.
static func choices(room: Room, s: State) -> PackedInt32Array:
	var out := PackedInt32Array()
	# First, so that a hint says to wait rather than to pace up and down.
	if room.stages[s.stage].has_time():
		out.append(WAIT)
	out.append(RIGHT)
	out.append(LEFT)
	if s.dim >= 3:
		out.append(FAR)
		out.append(NEAR)
	if s.dim == 4:
		out.append(ANA)
		out.append(KATA)
	if s.shifts:
		for dim in room.stages[s.stage].dims:
			if dim != s.dim:
				out.append(SHIFT + dim)
	if s.powers[s.dim - 1]:
		out.append(POWER)
	return out
