extends Node
## Plays with real touches and keys: NOVA_TOUCH=1 godot res://tests/hands.tscn
## Checks that the stick, the swipe, the power, the layers and a second finger all work.

var main: Node
var bad := 0


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _touch(finger: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = at
	e.pressed = down
	Input.parse_input_event(e)


func _drag(finger: int, from: Vector2, to: Vector2) -> void:
	for i in 6:
		var e := InputEventScreenDrag.new()
		e.index = finger
		e.position = from.lerp(to, (i + 1) / 6.0)
		e.relative = (to - from) / 6
		Input.parse_input_event(e)
		await get_tree().process_frame


func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)


func _check(what: String, ok: bool) -> void:
	print("%s  %s" % ["ok " if ok else "BAD", what])
	if not ok:
		bad += 1


func _mid(c: Control) -> Vector2:
	return c.get_global_rect().get_center()


func _open(id: String) -> RoomScreen:
	for i in Game.rooms.size():
		if Game.rooms[i].id == id:
			main.open_room(i)
	await _wait(0.4)
	return main.screen


## A clip from its start to its end.
func _clip(r: RoomScreen) -> bool:
	r.help()
	await _until(func() -> bool: return r._demo != null)
	var came := r._demo != null
	if came:
		r._demo.ended.emit()
	return came


## Extra hints cost coins where there are ads, and ads give coins to whoever watches to the end.
func _coins() -> void:
	Game.coins = 1
	var r := await _open("thin")
	_check("no ads, no price", r._hint.text == "Hint" and Game.hint_price(r.room) == 0)
	Ads._pretend = "none"
	Game.hinted = []
	r = await _open("thin")
	_check("the first hint is free", await _clip(r) and Game.coins == 1 and r._hint.text == "Hint 1")
	r = await _open("thin")
	_check("once in a room, not once a visit", r._hint.text == "Hint 1")
	_check("the next one costs a coin", await _clip(r) and Game.coins == 0)
	r.help()
	_check("no coins, no clip, and an offer", r._demo == null and r._solver == null and r._over != null)
	var offer: Coins = r._over.find_children("*", "Coins", true, false)[0]
	offer._ask()
	await _wait(0.5)
	_check("no ad says so: %s" % offer._note.text, Game.coins == 0 and offer._note.text == Coins._ENDED[Ads.NONE])
	Ads._pretend = "closed"
	offer._ask()
	await _wait(0.5)
	_check("one closed early gives nothing", Game.coins == 0 and not offer._watch.disabled)
	Ads._pretend = "earned"
	offer._ask()
	r.back()
	await _wait(0.5)
	_check("back is always there", r._over == null and r._demo == null)
	_check("what was watched counts even then", Game.coins == Coins.AD)
	Game.coins = 0
	r.help()
	offer = r._over.find_children("*", "Coins", true, false)[0]
	offer._ask()
	await _until(func() -> bool: return r._demo != null)
	_check("coins, and then the hint he asked for", r._demo != null and Game.coins == Coins.AD - Coins.HINT)
	var kept := Game.to_save()
	Game.coins = 0
	Game.read(JSON.parse_string(JSON.stringify(kept)))
	_check("the save keeps them", Game.coins == Coins.AD - Coins.HINT and Game.hinted.has("thin"))
	kept.erase("coins")
	kept.erase("hinted")
	Game.read(kept)
	_check("an old save starts with some", Game.coins == Coins.FIRST and Game.hinted.is_empty())
	Ads._pretend = ""


func _ready() -> void:
	Game.forget()
	Game.done = {}
	# Without a graphics card a picture takes so long that one push looks like two.
	Settings.picture = 0
	Settings.apply()
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await _wait(0.5)
	# The main button, by a tap.
	var menu: MenuScreen = main.screen
	var play: Button = menu.find_children("*", "Button", true, false)[0]
	_touch(0, _mid(play), true)
	await _wait(0.05)
	_touch(0, _mid(play), false)
	await _wait(0.4)
	_check("Play opens the guide", main.screen is GuideScreen)
	var g: RoomScreen = main.screen
	var push := _mid(g._stick)
	_touch(0, push, true)
	await _drag(0, push, push + Vector2(50, 0))
	await _wait(0.4)
	_touch(0, push + Vector2(50, 0), false)
	await _wait(0.1)
	_check("a push on the stick is what it waited for (%s)" % g._coach._title.text, g._coach._now == 1)
	var skip: Button = g._tools.get_children().filter(func(b: Button) -> bool: return b.text == "Skip guide")[0]
	_touch(0, _mid(skip), true)
	await _wait(0.05)
	_touch(0, _mid(skip), false)
	await _wait(0.4)
	_check("Skip opens the first room", main.screen.room.id == "ahead" and Game.guided == Game.SKIPPED)

	var r := await _open("turn")
	var stick := _mid(r._stick)
	_touch(0, stick, true)
	await _drag(0, stick, stick + Vector2(50, 4))
	_check("a push on the stick is one step", r.state.moves == 1)
	await _wait(0.75)
	_check("holding it repeats (%d)" % r.state.moves, r.state.moves >= 4)
	_touch(0, stick + Vector2(50, 4), false)
	await _wait(0.1)
	var n := r.state.moves
	await _wait(0.4)
	_check("letting go stops", r.state.moves == n)
	_touch(0, stick, true)
	await _drag(0, stick, stick + Vector2(-50, 0))
	_touch(1, _mid(r._power), true)
	await _wait(0.1)
	_check("the power works while the stick is held", r.state.turn == 1)
	_touch(1, _mid(r._power), false)
	_touch(0, stick, false)
	await _wait(0.1)
	r.restart()
	var middle := r.size * Vector2(0.5, 0.45)
	_touch(0, middle, true)
	await _drag(0, middle, middle + Vector2(3, 70))
	_check("a slow swipe shows the next dimension", r.show_.peek == 2 and r.state.dim == 3)
	_touch(0, middle + Vector2(3, 70), false)
	await _wait(0.1)
	_check("letting go shifts", r.state.dim == 2 and r.show_.peek == 0)
	var tap := _mid(r._undo)
	_touch(0, tap, true)
	await _wait(0.05)
	_touch(0, tap, false)
	await _wait(0.1)
	_check("Undo gives it back", r.state.dim == 3 and r.state.shifts == 4)

	r = await _open("between")
	var stack := r._slider.get_global_rect()
	_touch(0, stack.get_center(), true)
	await _drag(0, stack.get_center(), stack.position + Vector2(30, 14))
	await _wait(1.2)
	_touch(0, stack.position, false)
	_check("the layers slide (%d)" % r.state.at.w, r.state.at.w == r.room.size.w - 2)

	r = await _open("passing")
	r.do(Rules.SHIFT + 4)
	await _wait(1.6)
	stick = _mid(r._stick)
	_touch(0, stick, true)
	await _drag(0, stick, stick + Vector2(3, -50))
	_touch(0, stick + Vector2(3, -50), false)
	await _wait(0.1)
	_check("in a room that lies open, up on the stick is the next row (%d)" % r.state.at.w, r.state.at.w > 1 and r.state.at.z == 1)
	r.restart()
	r.do(Rules.SHIFT + 4)
	await _wait(1.6)
	for i in 6:
		r.do(Rules.RIGHT)
	_check("a ball in the way of one of the three stops all", r.show_.bumped.has(r.state.at.w) and r.state.at.x < 5)
	var high := r.on_screen(Vector3(r.state.at.x, 1, 1) + r.show_.rise(4))
	_touch(0, high, true)
	await _wait(0.05)
	_touch(0, high, false)
	await _wait(1.4)
	_check("a tap on a row goes there (%s)" % r.state.at, r.state.at.w == 4)

	r = await _open("up")
	_key(KEY_RIGHT, true)
	await _wait(0.05)
	_key(KEY_RIGHT, false)
	await _wait(0.1)
	_check("arrow key is one step", r.state.moves == 1)
	_key(KEY_2, true)
	await _wait(0.4)
	_check("holding 2 shows 2D", r.show_.peek == 2)
	_key(KEY_2, false)
	await _wait(0.1)
	_check("and doesn't go", r.state.dim == 1 and r.show_.peek == 0)
	_key(KEY_2, true)
	await _wait(0.05)
	_key(KEY_2, false)
	await _wait(0.1)
	_check("a short press goes", r.state.dim == 2)
	r.help()
	_check("first the idea", r._note.text == r.room.nudge)
	r.help()
	await _until(func() -> bool: return r._demo != null)
	_check("a hint is a clip", r._demo != null)
	var mine := [r.state, r._past.size()]
	_key(KEY_RIGHT, true)
	_key(KEY_RIGHT, false)
	await _until(func() -> bool: return r.state != mine[0])
	_check("Nova goes: %s" % r._note.text, r.state != mine[0])
	await _until(func() -> bool: return r._demo == null)
	_check("and it counts for nothing", r._demo == null and r.state == mine[0] and r._past.size() == mine[1])

	await _coins()
	Settings.tap = true
	r = await _open("drifter")
	_check("tap to move has no joystick", not r._stick.visible)
	var there: Vector2 = main.world.rig.unproject_position(Vector3(4, 0.5, 1))
	_touch(0, there, true)
	await _wait(0.05)
	_touch(0, there, false)
	await _wait(1.4)
	_check("he walks to the tap (%s)" % r.state.at, r.state.at.x == 4 and r.state.at.z == 1)
	r = await _open("count")
	var nova := r._on_screen(r.state)
	_touch(0, nova, true)
	await _wait(0.05)
	_touch(0, nova, false)
	await _wait(0.1)
	_check("a tap on Nova waits", r.state.beat == 1 and r.state.at == Rules.begin(r.room).at)
	Settings.tap = false
	r = await _open("up")
	var s := Solver.new(r.room, r.state)
	s.run(-1)
	for a in s.acts:
		r.do(a)
	await _wait(1.8)
	_check("winning brings the card up", r._over != null and Game.done.has("up"))
	main.next(r.index)
	await _wait(0.4)
	_check("the next room opens", main.screen.room.id == "thin")
	var flat := 0
	while Game.rooms[flat].world < 2:
		flat += 1
	main.enter(flat, flat - 1)
	await _wait(0.4)
	_check("a new world starts with its scene", main.screen is ComicScreen)
	Game.done["keeper"] = Game.done["up"]
	_check("free play waits for the last boss", not Game.is_free())
	Game.done["builder"] = Game.done["up"]
	_check("and opens after it", Game.is_free())
	main.open_free()
	await _wait(0.4)
	r = main.screen
	r.do(Rules.LEFT)
	for i in 5:
		r.do(Rules.RIGHT)
	r.do(Rules.LEFT)
	r.do(Rules.SHIFT + 3)
	_check("free play counts nothing", r.state.dim == 3 and r.state.shifts == 9 and r._over == null)
	r._open_plan()
	await _wait(0.1)
	var stand: Button = r._over.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "The bare thread")[0]
	stand.pressed.emit()
	await _wait(0.1)
	_check("the map leads anywhere", r.state.at.x == 18 and r._over == null)
	_check("where a light waits and the Keeper talks", r._story.text.contains("Keeper"))
	r.do(Rules.LEFT)
	r.do(Rules.RIGHT)
	_check("a light stays found", Game.lights & 4 == 4)
	main.next(Game.rooms.size() - 1)
	await _wait(0.4)
	main.screen.back()
	await _wait(0.1)
	_check("the end asks what becomes of the walls", main.screen._choice.visible)
	main.screen._choice.get_child(1).pressed.emit()
	await _wait(0.4)
	_check("and shows it", Game.ending() == "leave" and main.screen.scene == "leave")
	main.screen.back()
	await _wait(0.4)
	_check("and then the map", main.screen is MapScreen)
	r = await _open("king")
	for what: int in [Rules.WAIT, Rules.WAIT, 0, 0, 0, 0, 0, 0, Rules.WAIT, Rules.WAIT, Rules.WAIT]:
		r.do(what)
	_check("the count warns of the step that throws him out", r._tide.visible and not r._tide._safe
		and Rules.risks(r.room, r.state).has(Rules.WAIT))
	r.do(Rules.WAIT)
	_check("he is seen to fall, and nothing else moves meanwhile", r.show_.lost > 0 and r.show_.lost_by == "void")
	r.do(Rules.RIGHT)
	_check("a step in the fall does nothing", r.state.moves == 12)
	await _wait(Show.LOST + 0.3)
	_check("then he is back where he began", r.show_.lost <= 0 and r.show_.at.distance_to(Vector3(2, 2, 0)) < 0.1)
	_check("the whole room is on screen", _on_screen(r))
	print("%d problems" % bad)
	get_tree().quit(1 if bad else 0)


## Waits for this to come true, but not for ever.
func _until(true_: Callable) -> void:
	for i in 200:
		if true_.call():
			return
		await _wait(0.05)


func _on_screen(r: RoomScreen) -> bool:
	var rig: Rig = main.world.rig
	var all := get_viewport().get_visible_rect().grow(2)
	for x: float in [-0.5, r.room.size.x - 0.5]:
		if not all.has_point(rig.unproject_position(Vector3(x, 0, 0))):
			return false
	return true
