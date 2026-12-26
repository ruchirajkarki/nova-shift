class_name Lesson
extends RefCounted
## One thing to learn by doing it: a few words, where to press, and how to tell that he has
## done it. The words and the finger stay until then.

## Things to press that aren't acts of the rules.
const UNDO := 100
const HINT := 101
const NOTHING := -1

var title := ""
var words := ""
## The recording of the words.
var said := ""
## Has he done it? Asked whenever something changes.
var done := func(_s: RoomScreen) -> bool: return false
## What to press now, or NOTHING while this isn't the place for it.
var press := func(_s: RoomScreen) -> int: return NOTHING
## Something to draw a ring around, in points of the screen, or an empty one.
var ring := func(_s: RoomScreen) -> Rect2: return Rect2()
## Called when it is his turn to learn this.
var begin := func(_s: RoomScreen) -> void: pass
## Seconds to leave him alone before the finger comes.
var patience := 1.2


func _init(title_: String, words_: String, said_ := "") -> void:
	title = title_
	words = words_
	said = said_


## Done as soon as he does this act once, wherever the room allows it.
static func to_do(what: int, words_: String, did: Callable) -> Lesson:
	var l := Lesson.new("", words_)
	l.done = did
	l.press = func(s: RoomScreen) -> int: return what if Rules.act(s.room, s.state, what).ok else NOTHING
	return l


## The same for what only helps in one place: the finger comes when he stands there and
## doesn't see it for himself.
static func to_do_at_spot(what: int, words_: String, did: Callable) -> Lesson:
	var l := to_do(what, words_, did)
	l.patience = 4.0
	var spot: Array[State] = []
	l.press = func(s: RoomScreen) -> int:
		if spot.is_empty():
			spot.append(_before(s.room, what))
		return what if _same(s, spot[0]) else NOTHING
	return l


## Where he is on the best way when he first does this.
static func _before(room: Room, what: int) -> State:
	var s := Rules.begin(room)
	for act in room.way:
		if act == what:
			break
		s = Rules.act(room, s, act).state
	return s


static func _same(screen: RoomScreen, b: State) -> bool:
	var a := screen.state
	var cycle := screen.room.stages[a.stage].cycle
	return (
		a.stage == b.stage and a.at == b.at and a.dim == b.dim and a.turn == b.turn
		and a.fall == b.fall and a.beat % cycle == b.beat % cycle
	)
