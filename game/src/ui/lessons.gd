class_name Lessons
extends RefCounted
## What the game teaches, and when. The guide before the story has the few things that every
## room needs. A new dimension or power is taught in the first room that has it.

const UP := Rules.SHIFT + 2
const DOWN := Rules.SHIFT + 1


## What there is to learn in a room of the story. Nothing in one he has finished before.
static func story(s: RoomScreen) -> Array[Lesson]:
	var id := s.room.id
	var out: Array[Lesson] = []
	if Game.done.has(id) or not Words.HOW.has(id):
		return out
	var words := Words.how(id)
	var power := func(r: RoomScreen) -> bool: return r.state.used_powers > 0
	match id:
		"ahead":
			if Game.guided != Game.DONE:
				out.append(Lesson.to_do(Rules.RIGHT, words, func(r: RoomScreen) -> bool: return r.state.moves > 0))
		"count":
			out.append(Lesson.to_do(Rules.WAIT, words, func(r: RoomScreen) -> bool: return r.last_act == Rules.WAIT))
		"hold-still", "ceiling", "turn", "between":
			out.append(Lesson.to_do_at_spot(Rules.POWER, words, power))
		"thin":
			out.append(Lesson.to_do_at_spot(DOWN, words, func(r: RoomScreen) -> bool: return r.state.dim == 1))
		"passing":
			var open := Lesson.to_do(Rules.SHIFT + 4, words, func(r: RoomScreen) -> bool: return r.state.dim == 4)
			open.title = "The fourth direction"
			var three := Lesson.to_do(Rules.ANA, Words.THREE[Settings.hands()], func(r: RoomScreen) -> bool: return r.state.at.w >= 4 or r.state.won)
			three.title = "Three of you"
			three.said = "three-%d" % Settings.hands()
			out.append_array([open, three])
		"next-door":
			var floor_ := Lesson.new("Mind the gap", words)
			floor_.patience = 6.0
			floor_.press = func(r: RoomScreen) -> int:
				if r.state.dim == 3:
					return Rules.SHIFT + 4 if Rules.act(r.room, r.state, Rules.SHIFT + 4).ok else NONE
				return Rules.ANA if r.state.at.w < 3 else Rules.RIGHT
			floor_.done = func(r: RoomScreen) -> bool: return r.state.at.x > 5
			out.append(floor_)
		"one-layer":
			var fold := Lesson.to_do_at_spot(Rules.SHIFT + 3, words, func(r: RoomScreen) -> bool: return r.state.dim == 3 and r.state.used_shifts > 1)
			fold.title = "Room for one"
			out.append(fold)
		"up", "off-the-page", "drifter":
			var to := int(s.room.dims[1])
			out.append(Lesson.to_do(Rules.SHIFT + to, words, func(r: RoomScreen) -> bool: return r.state.dim == to))
			# And the new way to move that comes with it.
			if to == 3:
				out.append(Lesson.to_do(Rules.NEAR, words, func(r: RoomScreen) -> bool: return r.state.at.z != r.room.stages[0].start.z))
			elif to == 4:
				out.append(Lesson.to_do(Rules.ANA, words, func(r: RoomScreen) -> bool: return r.state.at.w != r.room.stages[0].start.w))
	return out


## The three rooms before the story.
static func guide(room: String) -> Array[Lesson]:
	match room:
		"guide-walk":
			return _walk()
		"guide-shift":
			return _shift()
	return _power()


static func _go(_s: RoomScreen) -> int:
	return Rules.RIGHT


static func _goal(s: RoomScreen) -> Rect2:
	var at := s.room.stages[0].goal
	var middle := Vector3(at.x, at.y, at.z)
	var on := s.on_screen(middle)
	return Rect2(on, Vector2.ZERO).grow(on.distance_to(s.on_screen(middle + Vector3(0, 1.1, 0))) + 8)


static func _won(s: RoomScreen) -> bool:
	return s.state.won


static func _walk() -> Array[Lesson]:
	var move := Lesson.new("Move", Words.how("ahead"), Words.said_how("ahead"))
	move.press = _go
	move.done = func(s: RoomScreen) -> bool: return s.state.moves > 1
	var out := Lesson.new("The way out", Words.LIGHT, "guide-light")
	out.press = _go
	out.ring = _goal
	out.done = _won
	return [move, out]


static func _shift() -> Array[Lesson]:
	var up := Lesson.new("A wall? Change dimension", Words.how("up"), Words.said_how("up"))
	up.press = func(s: RoomScreen) -> int:
		# Too close to the wall there is no room for a body: a step back first.
		return UP if Rules.act(s.room, s.state, UP).ok else Rules.LEFT
	up.done = func(s: RoomScreen) -> bool: return s.state.dim == 2

	var undo := Lesson.new("Undo", Words.UNDO, "guide-undo")
	undo.press = func(_s: RoomScreen) -> int: return Lesson.UNDO
	undo.ring = func(s: RoomScreen) -> Rect2: return s.folds_at()
	# Somebody who walks on has seen enough of it.
	undo.done = func(s: RoomScreen) -> bool: return s.state.dim == 1 or s.state.at.x > 4

	var again := Lesson.new("Once more", "Unfold again, right here.", "unfold-2")
	again.press = up.press
	again.done = up.done

	var over := Lesson.new("Over the wall", "Go right. Nova climbs a step by himself.", "go-0")
	over.press = _go
	over.done = func(s: RoomScreen) -> bool: return s.state.at.x > 9

	var down := Lesson.new("The hole is too small for you", Words.how("thin"), Words.said_how("thin"))
	down.press = func(s: RoomScreen) -> int:
		return DOWN if s.state.dim == 2 and s.state.at.x > 9 else NONE
	down.done = func(s: RoomScreen) -> bool: return s.state.dim == 1 and s.state.at.x > 9

	var out := Lesson.new("Thin enough", "Go right, through the hole and into the light.", "go-0")
	out.press = func(s: RoomScreen) -> int: return Rules.RIGHT if s.state.dim == 1 else NONE
	out.ring = _goal
	out.done = _won
	return [up, undo, again, over, down, out]


const NONE := Lesson.NOTHING


static func _power() -> Array[Lesson]:
	var flip := Lesson.new("Your power", Words.how("ceiling"), Words.said_how("ceiling"))
	flip.press = func(s: RoomScreen) -> int:
		return Rules.POWER if s.state.at.x > 2 else Rules.RIGHT
	flip.done = func(s: RoomScreen) -> bool: return s.state.fall > 0

	var hint := Lesson.new("Stuck?", "Would you like a hint? The button at the top is lit. Press it, and watch.", "stuck")
	hint.begin = func(s: RoomScreen) -> void: s.light_hint()
	hint.press = func(_s: RoomScreen) -> int: return Lesson.HINT
	hint.done = func(s: RoomScreen) -> bool: return s.hints_seen > 0 or s.state.won

	var out := Lesson.new("Now you", "Bring Nova to the green light.")
	out.press = func(s: RoomScreen) -> int:
		return Rules.POWER if s.state.fall > 0 and s.state.at.x > 13 else Rules.RIGHT
	out.ring = _goal
	out.patience = 5.0
	out.done = _won
	return [flip, hint, out]
