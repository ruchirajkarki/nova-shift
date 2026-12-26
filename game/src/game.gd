extends Node
## The rooms, and how far the player has got.

## The page around the game brought its save, after the game had started.
signal loaded

const FILE := "user://save.json"
enum { NEW, SKIPPED, DONE }

var rooms: Array[Room] = []
## The rooms a new player learns in, before the story.
var guide: Array[Room] = []
var menu_room: Room
var menu_walk := PackedInt32Array()
## Free play: one big place with nothing to win. {after, places, folk} as in the data.
var free_room := Room.new()
var free_data := {}
## What he found there: one bit for each light, and the people he has met.
var lights := 0
var met: Array = []

## Best of each room, by its id: {moves, shifts, powers, stars: [bool, bool, bool]}.
var done := {}
## Story scenes already seen.
var scenes: Array = []
## The room he was last in.
var last := ""
## What became of the guide: NEW, SKIPPED or DONE.
var guided := NEW
var coins := Coins.FIRST
## The rooms whose free hint he has had.
var hinted: Array = []


func _ready() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rooms.json"))
	for d: Dictionary in data.rooms:
		rooms.append(Room.from_data(d))
	for d: Dictionary in data.guide:
		guide.append(Room.from_data(d))
	menu_room = Room.from_data(data.menu)
	menu_walk = PackedInt32Array(data.menu.walk)
	free_data = data.free
	free_room.id = "free"
	free_room.world = 4
	free_room.chapter = 9
	free_room.title = "All of it"
	free_room.shape(free_data)
	if Page.framed:
		Page.loaded.connect(func(save_: Variant) -> void:
			read(save_)
			loaded.emit())
	elif FileAccess.file_exists(FILE):
		read(JSON.parse_string(FileAccess.get_file_as_string(FILE)))


## Takes in a save, if it really is one.
func read(x: Variant) -> bool:
	if not x is Dictionary or not x.get("done") is Dictionary or not x.get("scenes") is Array:
		return false
	var found := {}
	for id: Variant in x.done:
		var d: Variant = x.done[id]
		if not d is Dictionary or not d.get("stars") is Array or d.stars.size() != 3:
			continue
		found[str(id)] = {
			"moves": int(d.get("moves", 0)),
			"shifts": int(d.get("shifts", 0)),
			"powers": int(d.get("powers", 0)),
			"stars": [bool(d.stars[0]), bool(d.stars[1]), bool(d.stars[2])],
		}
	done = found
	scenes = []
	for s: Variant in x.scenes:
		scenes.append(str(s))
	var free: Variant = x.get("free")
	lights = int(free.get("lights", 0)) if free is Dictionary else 0
	met = free.get("met", []) if free is Dictionary and free.get("met") is Array else []
	last = str(x.get("last") if x.get("last") else "")
	guided = clampi(int(x.get("guided", NEW)), NEW, DONE)
	coins = maxi(int(x.get("coins", Coins.FIRST)), 0)
	hinted = x.get("hinted") if x.get("hinted") is Array else []
	return true


func to_save() -> Dictionary:
	return {
		"version": 1, "done": done, "scenes": scenes, "last": last if last else null,
		"free": {"lights": lights, "met": met}, "guided": guided,
		"coins": coins, "hinted": hinted,
	}


func save() -> void:
	if Page.framed:
		Page.tell("save", to_save())
		return
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(to_save()))
		file.close()


## Everything but his coins: some of them took him an ad.
func forget() -> void:
	done = {}
	scenes = []
	last = ""
	lights = 0
	met = []
	guided = NEW
	hinted = []
	save()


## What the next hint in this room costs.
func hint_price(room: Room) -> int:
	return Coins.HINT if Ads.here() and hinted.has(room.id) else 0


## Only a hint that was shown is paid for.
func pay_hint(room: Room) -> void:
	if not Ads.here():
		return
	coins -= hint_price(room)
	if not hinted.has(room.id):
		hinted.append(room.id)
	save()


func earn() -> void:
	coins += Coins.AD
	save()


func stars_for(room: Room, s: State) -> Array:
	return [
		true,
		s.moves <= room.moves_for_star(),
		s.used_shifts + s.used_powers <= room.par.shifts + room.par.powers,
	]


## Keeps the best of each count, and every star ever won.
func record(room: Room, s: State) -> void:
	var stars := stars_for(room, s)
	var old: Dictionary = done.get(room.id, {})
	if old:
		done[room.id] = {
			"moves": mini(old.moves, s.moves),
			"shifts": mini(old.shifts, s.used_shifts),
			"powers": mini(old.powers, s.used_powers),
			"stars": [true, old.stars[1] or stars[1], old.stars[2] or stars[2]],
		}
	else:
		done[room.id] = {
			"moves": s.moves, "shifts": s.used_shifts, "powers": s.used_powers, "stars": stars,
		}
	save()


## Only somebody who has never played is led through the guide without asking for it.
func is_new() -> bool:
	return guided == NEW and done.is_empty()


## A guide once finished stays finished, even when he looks in again and leaves halfway.
func had_guide(finished: bool) -> void:
	guided = DONE if finished or guided == DONE else SKIPPED
	save()


func is_free() -> bool:
	return done.has(free_data.after)


func star_count() -> int:
	var n := 0
	for id: String in done:
		for s: bool in done[id].stars:
			n += int(s)
	return n


## The first room not finished yet, or the number of rooms when all are.
func reached() -> int:
	for i in rooms.size():
		if not done.has(rooms[i].id):
			return i
	return rooms.size()


## A room opens when the one before it is done, and never shuts again.
func is_open(i: int) -> bool:
	return i == 0 or done.has(rooms[i].id) or done.has(rooms[i - 1].id)


## The room to go on with, or -1 when every one is done.
func next_room() -> int:
	for i in rooms.size():
		if rooms[i].id == last and not done.has(last) and is_open(i):
			return i
	var next := reached()
	return next if next < rooms.size() else -1


## The scene that leads into this room from the one before it, or "".
func scene_before(room: Room, from: Room) -> String:
	if room.id == "builder":
		return "builder"
	return ["", "", "flat", "deep", "open"][room.world] if room.world == from.world + 1 else ""


func saw(scene: String) -> void:
	if not scenes.has(scene):
		scenes.append(scene)
		save()


## What became of the walls: "tear", "leave", or "" while they stand. He can choose again.
func ending() -> String:
	return "tear" if scenes.has("tear") else ("leave" if scenes.has("leave") else "")


func choose(what: String) -> void:
	scenes.erase("tear")
	scenes.erase("leave")
	scenes.append(what)
	save()
