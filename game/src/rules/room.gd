class_name Room
extends RefCounted
## What a room is made of, read from data/rooms.json. The rooms themselves are written and
## proven in packages/nova-shift; `pnpm godot` there writes the file.


class Wall extends Box4:
	var look := "stone"


class Gate extends Box4:
	## Shut on `#`, open on `.`, one mark for each beat, round and round.
	var beat := ""

	func shut(at: int) -> bool:
		return beat[at % beat.length()] == "#"


class Door extends Box4:
	var key := 0


class Mover extends Box4:
	## A block that goes from place to place, and shoves him along.
	var path: Array[Vector4i] = []
	var stay := 1
	var look := "stone"

	func off(beat: int) -> Vector4i:
		@warning_ignore("integer_division")
		return path[(beat / stay) % path.size()]

	func box(beat: int) -> Box4:
		var o := off(beat)
		return Box4.new(from + o, to + o)


class Beam extends Box4:
	## A straight light from one side of a box. `way` is right, far, left or near as seen
	## from here, so it swings through the room when the room turns.
	var way := 0
	var sweep := PackedInt32Array([0])
	var fixed := false

	## The world axis and direction it points in.
	func points(turn: int, beat: int) -> Vector2i:
		return Rules.right_of((0 if fixed else turn) + way + sweep[beat % sweep.size()])


class Hatch extends Box4:
	## Solid, except while somebody stands on its plate.
	var plate := Vector4i.ZERO


class Lamp:
	## A light on the line: it burns on `#` and is dark on `.`.
	var at := 0
	var length := 1
	var speed := 0
	var every := 1
	var glow := "#"
	var reach := 0

	func burns(age: int) -> bool:
		return glow[age % glow.length()] == "#"


class Ball:
	var at := Vector3i.ZERO
	var r := 1.0
	var drift := PackedInt32Array([0])
	var moving := false

	func layer(beat: int) -> int:
		return drift[beat % drift.size()]


class Token:
	var path: Array[Vector4i] = []
	var stay := 1

	func at(beat: int) -> Vector4i:
		@warning_ignore("integer_division")
		return path[(beat / stay) % path.size()]


class Stage:
	var start := Vector4i.ZERO
	var dim := 1
	var goal := Vector4i.ZERO
	var shifts := 0
	## Uses of pause, flip, turn and phase, in that order.
	var powers := Vector4i.ZERO
	var walls: Array[Wall] = []
	var gates: Array[Gate] = []
	var lamps: Array[Lamp] = []
	var balls: Array[Ball] = []
	var keys: Array[Token] = []
	var doors: Array[Door] = []
	var movers: Array[Mover] = []
	var beams: Array[Beam] = []
	var hatches: Array[Hatch] = []
	var dims := PackedInt32Array([1])
	## All of it that is shown: the whole room, or a cutaway of it.
	var part: Box4
	var cropped := false
	## Nothing is counted and nothing runs out.
	var free := false
	## Down turns over by itself on `#`, one mark for each beat.
	var tide := ""
	## Where the Follower starts, or -1.
	var follower := -1
	## How many beats behind him his echo is, or 0.
	var echo := 0
	## After this many beats everything is back where it was.
	var cycle := 1

	## Does anything here move by itself? Only then is waiting worth a button.
	func has_time() -> bool:
		return cycle > 1

	## How many cells deep the part that is shown is.
	func depth() -> int:
		return part.to.z - part.from.z + 1


var id := ""
var world := 1
var chapter := 0
var title := ""
var story := ""
var nudge := ""
var boss := ""
var par := {"moves": 0, "shifts": 0, "powers": 0}
var size := Vector4i.ONE
## In 4D all of its layers are shown at once, in rows.
var rows := false
var dims := PackedInt32Array([1])
var stages: Array[Stage] = []
## The best way through, as acts. A hint only has to find the way back to it.
var way := PackedInt32Array()


static func point(a: Array) -> Vector4i:
	return Vector4i(int(a[0]), int(a[1]), int(a[2]), int(a[3]))


static func from_data(d: Dictionary) -> Room:
	var room := Room.new()
	room.id = d.id
	room.world = int(d.world)
	room.chapter = int(d.get("chapter", 0))
	room.title = d.name
	room.story = d.story
	room.nudge = d.nudge
	room.boss = d.get("boss", "")
	room.rows = d.get("rows", false)
	room.par = {"moves": int(d.par.moves), "shifts": int(d.par.shifts), "powers": int(d.par.powers)}
	room.way = PackedInt32Array(d.get("way", []))
	room.shape(d)
	return room


## The part that is only cells: what free play has too.
func shape(d: Dictionary) -> void:
	var room := self
	room.size = point(d.size)
	room.dims = PackedInt32Array(d.dims)
	for s: Dictionary in d.stages:
		var stage := Stage.new()
		stage.start = point(s.at)
		stage.dim = int(s.dim)
		stage.goal = point(s.goal)
		var part: Variant = s.get("part")
		stage.cropped = part != null
		stage.part = Box4.new(point(part.from), point(part.to)) if part else Box4.new(Vector4i.ZERO, room.size - Vector4i.ONE)
		stage.shifts = int(s.shifts)
		stage.powers = point(s.powers)
		stage.cycle = int(s.cycle)
		for w: Dictionary in s.walls:
			var wall := Wall.new(point(w.from), point(w.to))
			wall.look = w.look
			stage.walls.append(wall)
		for g: Dictionary in s.gates:
			var gate := Gate.new(point(g.from), point(g.to))
			gate.beat = g.beat
			stage.gates.append(gate)
		for o: Dictionary in s.doors:
			var door := Door.new(point(o.from), point(o.to))
			door.key = int(o.key)
			stage.doors.append(door)
		for l: Dictionary in s.lights:
			var lamp := Lamp.new()
			lamp.at = int(l.at)
			lamp.length = int(l.length)
			lamp.speed = int(l.speed)
			lamp.every = int(l.every)
			lamp.glow = l.glow
			lamp.reach = int(l.reach)
			stage.lamps.append(lamp)
		for b: Dictionary in s.balls:
			var ball := Ball.new()
			ball.at = Vector3i(int(b.at[0]), int(b.at[1]), int(b.at[2]))
			ball.r = float(b.r)
			ball.drift = PackedInt32Array(b.drift)
			ball.moving = b.moving
			stage.balls.append(ball)
		for k: Dictionary in s.keys:
			var key := Token.new()
			key.stay = int(k.stay)
			for p: Array in k.path:
				key.path.append(point(p))
			stage.keys.append(key)
		for m: Dictionary in s.movers:
			var mover := Mover.new(point(m.from), point(m.to))
			for p: Array in m.path:
				mover.path.append(point(p))
			mover.stay = int(m.stay)
			mover.look = m.look
			stage.movers.append(mover)
		for b: Dictionary in s.beams:
			var beam := Beam.new(point(b.from), point(b.to))
			beam.way = int(b.way)
			beam.sweep = PackedInt32Array(b.sweep)
			beam.fixed = b.fixed
			stage.beams.append(beam)
		for h: Dictionary in s.hatches:
			var hatch := Hatch.new(point(h.from), point(h.to))
			hatch.plate = point(h.plate)
			stage.hatches.append(hatch)
		stage.dims = PackedInt32Array(s.dims)
		stage.free = s.free
		stage.tide = s.tide
		stage.follower = int(s.follower)
		stage.echo = int(s.echo)
		room.stages.append(stage)


## Moves for the second star: a good way, not a perfect one.
func moves_for_star() -> int:
	return ceili(par.moves * 1.15)
