class_name RoomScreen
extends Control
## One room being played: the rules, the history for undo, and the buttons over the picture.

const _COIN := preload("res://art/marks/coin.svg")
## A minute without getting closer, and the hint button lights up.
const STUCK_AFTER := 60.0
const LOOK_EVERY := 5.0
## Points of swipe for each dimension.
const SWIPE := 64.0
## Hold a number this long to look without going.
const PEEK_AFTER := 0.24

var main: Node
var index := 0
var room: Room
var state: State
var show_: Show

var _past: Array[State] = []
var _asked := 0
var _restarts := 0
var _stuck := 0.0
var _closest := INF
var _look_in := LOOK_EVERY
var _solver: Solver
var _want_hint := false
## The words of the first hint stay up this long before its clip begins.
var _read := 0.0
var _way_on: Solver
var _demo: Demo
## Steps still to go to where he tapped.
var _walk := PackedInt32Array()
var _walk_in := 0.0
var _finger_mark := Finger.new()
var _won_for := 0.0
## He has just been caught, and is not back yet.
var _gone := false
var _carded := false
var _over: Control
## Teaches what is new here, or null.
var _coach: Coach
## What he did last, and how many hint clips he has seen.
var last_act := -1
var hints_seen := 0

var _area := Control.new()
var _title: Label
var _count: Label
var _held: Label
var _folds := HBoxContainer.new()
var _folds_shown := Vector2i(-1, -1)
var _undo: Button
var _restart: Button
var _hint: Button
var _menu: Button
var _tools := HBoxContainer.new()
var _ladder: DimLadder
var _stick := Stick.new()
var _power := PowerButton.new()
var _slider := LayerSlider.new()
var _wait: Button
var _tide := TideCount.new()
## Darkens the picture under the words, wherever the floor happens to be.
## What darkens the picture behind the words below, and behind the buttons above.
var _under := TextureRect.new()
var _top := TextureRect.new()
var _story: Label
var _how: Label
var _note: Label
var _note_box := PanelContainer.new()
var _keys := Repeater.new()
var _down: Array[int] = []
var _digit := 0
var _digit_for := 0.0
var _digit_peek := false

var _finger := -2
var _from := Vector2.ZERO
var _kind := ""
var _lean := Vector2.ZERO
var _to := 0


func _init(m: Node, r: Room, i: int) -> void:
	main = m
	index = i
	room = r
	state = Rules.begin(room)
	show_ = Show.new(room, state)
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

	_area.set_anchors_preset(PRESET_FULL_RECT)
	_area.gui_input.connect(_on_area)
	add_child(_area)

	_title = Ui.shadow(Ui.heading(room.title, 21))
	add_child(_title)
	_count = Ui.shadow(Ui.label("", 15, Color(Ui.CHALK, 0.85)))
	add_child(_count)
	_folds.add_theme_constant_override("separation", 2)
	_folds.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_folds)
	_held = Ui.shadow(Ui.label("", 15, Ui.WARM))
	add_child(_held)

	_undo = Ui.quiet_button("Undo", undo)
	_restart = Ui.quiet_button("Restart", restart)
	_hint = Ui.quiet_button("Hint", help)
	_hint.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_constant_override("icon_max_width", 16)
	_hint.add_theme_constant_override("h_separation", 3)
	_menu = Ui.quiet_button("Menu", pause)
	for b: Button in [_undo, _restart, _hint, _menu]:
		b.focus_mode = FOCUS_NONE
		_tools.add_child(b)
	_tools.add_theme_constant_override("separation", 0)
	add_child(_tools)

	_ladder = DimLadder.new(Settings.touch)
	_ladder.chosen.connect(func(d: int) -> void: do(Rules.SHIFT + d))
	_ladder.visible = room.dims.size() > 1
	add_child(_ladder)
	_slider.steps.step.connect(do)
	add_child(_slider)
	_stick.steps.step.connect(do)
	_stick.visible = Settings.touch
	add_child(_stick)
	_power.used.connect(do.bind(Rules.POWER))
	add_child(_power)
	_wait = Ui.quiet_button("Wait a beat", do.bind(Rules.WAIT))
	_wait.focus_mode = FOCUS_NONE
	if Settings.touch:
		var edge := Ui.box(Color(Ui.PAPER, 0.7), 24, Color(Ui.AMBER, 0.5))
		edge.set_content_margin_all(13)
		_wait.add_theme_stylebox_override("normal", edge)
	add_child(_wait)
	add_child(_tide)

	_shade(_under, 0.74, 0.45)
	_shade(_top, 0.62, 1.0)
	_top.flip_v = true
	_story = Ui.shadow(Ui.heading(room.story, 19))
	_story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_story)
	_how = Ui.shadow(Ui.label("", 15, Color(Ui.CHALK, 0.86), true))
	_how.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_how)
	var paper := Ui.box(Color(Ui.PAPER, 0.88))
	paper.set_content_margin_all(9)
	paper.content_margin_left = 14
	paper.content_margin_right = 14
	_note_box.add_theme_stylebox_override("panel", paper)
	_note_box.mouse_filter = MOUSE_FILTER_IGNORE
	_note = Ui.label("", 15, Ui.CHALK, true)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note_box.add_child(_note)
	_note_box.hide()
	add_child(_note_box)
	_keys.step.connect(do)
	add_child(_keys)
	add_child(_finger_mark)


## Darker towards the bottom, all of it from this far down.
func _shade(into: TextureRect, dark: float, full: float) -> void:
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color(Ui.INK, 0), Color(Ui.INK, dark)])
	fade.gradient.offsets = PackedFloat32Array([0, full])
	fade.fill_to = Vector2(0, 1)
	fade.width = 4
	fade.height = 64
	into.texture = fade
	into.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	into.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(into)
	move_child(into, _area.get_index() + 1)


func _ready() -> void:
	main.world.open(show_)
	Sound.restart()
	resized.connect(_lay_out)
	Settings.changed.connect(_refresh)
	Sound.say("room-%s" % room.id)
	var lessons := _to_learn()
	if lessons:
		_coach = Coach.new(self, lessons)
		_coach.finished.connect(_lay_out)
		add_child(_coach)
	_refresh()
	Ui.rise(_story, 0.2)
	Ui.rise(_how, 0.5)
	Sound.say(Words.said_how(room.id), true)
	if not Words.HOW.has(room.id) and _sideways():
		Sound.say("sideways", true)


## What is new to him here.
func _to_learn() -> Array[Lesson]:
	return Lessons.story(self)


func _record() -> void:
	Game.record(room, state)


func _stage() -> Room.Stage:
	return room.stages[state.stage]


## What the player does with a button, a key or the joystick.
func do(what: int) -> void:
	_walk.clear()
	_act(_up_the_rows(what))


## In a room that lies open and is no deeper than he is, up on the stick can only mean the row
## that is up there on the screen.
func _up_the_rows(what: int) -> int:
	if show_.by_rows() and state.dim == 4 and _stage().depth() == 3:
		if what == Rules.FAR:
			return Rules.ANA
		if what == Rules.NEAR:
			return Rules.KATA
	return what


## Are all its layers on the screen, once he has settled?
func _lies_open() -> bool:
	return show_.by_rows() and (state.dim == 4 or not room.dims.has(4))


## How wide the slider is, or 0 for the small one.
func _slider_wide() -> float:
	if not show_.by_rows():
		return 0
	# Between the joystick and the button of a power there is less room for it.
	return 84.0 if _power.visible else 108.0


func _act(what: int) -> void:
	if state.won or _over or _demo or show_.lost > 0:
		return
	var old := state
	var o := Rules.act(room, old, what)
	if not o.ok:
		var words := Words.no(o.why, what, old)
		if show_.by_rows() and o.why == Rules.WALL and old.dim == 4:
			var rows := Rules.blocked_rows(room, old, what)
			show_.bump_into(rows)
			if not rows.is_empty() and not rows.has(old.at.w):
				words = Words.ONE_OF_YOU
		if words:
			_say(words)
		if what != Rules.SHIFT + old.dim:
			show_.say("refuse")
			Sound.play("refuse", 0.7)
		return
	_past.append(old)
	last_act = what
	state = o.state
	_say("")
	show_.step(o)
	_gone = show_.lost > 0
	_sounds(old, what, o)
	if state.won:
		_peek(0)
		_record()
	_refresh()


func _sounds(old: State, what: int, o: Rules.Outcome) -> void:
	if o.has("hit"):
		Sound.play("hit")
		Settings.shake(60)
		for e: Array in o.events:
			if e[0] == "hit":
				_say(Words.CAUGHT[e[2]])
	elif what == Rules.POWER:
		Sound.play(PowerButton.NAMES[old.dim - 1])
		show_.say("power")
		Settings.shake(20)
	elif what > Rules.SHIFT:
		Sound.play("up" if what - Rules.SHIFT > old.dim else "down")
		Settings.shake(14)
	elif what == Rules.WAIT:
		Sound.play("wait")
	elif what == Rules.ANA or what == Rules.KATA:
		Sound.play("slide", 1, 1.12 if what == Rules.ANA else 0.9)
	else:
		Sound.play(["step1", "step2", "step3", "step4"][what], 0.6, randf_range(0.98, 1.02))
	if o.has("fell") and o.value("fell") > 1:
		Sound.play("land", 1, 1, 0.13)
	if old.held and not state.held:
		Sound.play("resume")
	if o.has("gone"):
		Sound.play("gate")
	if o.has("key"):
		Sound.play("key")
		Settings.shake(20)
		if _stage().doors:
			Sound.play("door", 1, 1, 0.38)
	if o.has("stage"):
		Sound.play("crack")
		Settings.shake(90)
		_say(Words.MORE[room.stages.size() - state.stage])
	# Gates count out loud: the next tick is higher when one is about to change.
	if what < Rules.SHIFT and state.beat != old.beat and not state.won:
		var changed := false
		var soon := false
		for g in _stage().gates:
			changed = changed or g.shut(old.beat) != g.shut(state.beat)
			soon = soon or g.shut(state.beat) != g.shut(state.beat + 1)
		if changed:
			Sound.play("gate", 0.55)
		elif soon:
			Sound.play("tick", 0.7, 1.2)
	if state.won:
		Sound.play("crack" if room.boss == "big" else "solve")
		if room.boss == "big":
			Sound.play("solve", 1, 1, 0.7)
		Settings.shake(60)


func undo() -> void:
	if _past.is_empty() or state.won or _over or _demo:
		return
	_walk.clear()
	state = _past.pop_back()
	_say("")
	show_.jump_to(state)
	Sound.play("tap")
	_refresh()


func restart() -> void:
	if _past.is_empty() or _demo:
		return
	_walk.clear()
	if not state.won:
		_restarts += 1
	_closest = INF
	_stuck = 0
	if _restarts >= 2:
		_light(true)
	state = Rules.begin(room)
	_past.clear()
	_say("")
	_close()
	_won_for = 0
	_carded = false
	show_.jump_to(state)
	Sound.play("page")
	if _coach:
		_coach.again()
	_refresh()


func help() -> void:
	if state.won or _over or _demo or show_.lost > 0:
		return
	_walk.clear()
	Sound.play("tap")
	var price := _hint_price()
	if price > Game.coins:
		_need_coins()
		return
	_light(false)
	_stuck = 0
	_restarts = 0
	_asked += 1
	# First the idea, and then a clip of the next stretch from exactly here.
	var looking := "Looking for a way…"
	if price:
		looking = "Looking for a way. This hint costs %d of your %s." % [price, Ui.plural(Game.coins, "coin")]
	_say(room.nudge if _asked == 1 else looking)
	_read = 3.0 if _asked == 1 else 0.0
	_way_on = null
	_want_hint = true
	_search()


func _hint_price() -> int:
	return Game.hint_price(room)


func _pay_hint() -> void:
	Game.pay_hint(room)


## A hint costs more than he has. Nothing starts by itself: he can watch an ad, or go back.
func _need_coins() -> void:
	_peek(0)
	_down.clear()
	_keys.hold(-1)
	var all := _sheet()
	all.add_child(Ui.heading("Another hint?", 30))
	all.add_child(Coins.new(func() -> void:
		_close()
		help()))
	all.add_child(Ui.quiet_button("Back to the room", func() -> void:
		Sound.play("tap")
		_close(), 16))


## Plays the next stretch of the way, with nothing of it counted.
func _watch(by: Solver) -> void:
	var acts := Demo.part(room, state, by.acts)
	if acts.is_empty():
		_say(Words.hint(by.acts, state, by.sure))
		return
	_pay_hint()
	_peek(0)
	show_.lean = Vector2.ZERO
	_down.clear()
	_keys.hold(-1)
	_stick.let_go()
	_slider.let_go()
	var mine := state
	_demo = Demo.new(self, acts)
	_demo.ended.connect(func() -> void:
		_demo.queue_free()
		_demo = null
		state = mine
		show_.jump_to(state)
		hints_seen += 1
		_say("Now you. Press Hint again to see what comes next.")
		_refresh())
	add_child(_demo)
	_refresh()


## For the clip: one act, seen and heard, that isn't the player's.
func show_act(what: int) -> void:
	var old := state
	var o := Rules.act(room, old, what)
	state = o.state
	show_.step(o)
	_sounds(old, what, o)
	_refresh()


## For the clip: where a player would press for this, and the words for it.
func point(finger: Finger, what: int, times: int) -> void:
	var run := PackedInt32Array()
	run.resize(times)
	run.fill(what)
	_say(Words.hint(run, state))
	Sound.say(Words.said_move(what, state))
	if not Settings.touch:
		finger.key(Words.KEYS[what], Vector2(size.x / 2, _note_box.position.y - 34))
	elif what > Rules.SHIFT and what != Rules.POWER:
		finger.point(_ladder.middle_of(what - Rules.SHIFT))
	elif what == Rules.POWER:
		finger.point(_power.position + _power.size / 2)
	elif what == Rules.ANA or what == Rules.KATA:
		finger.point(_slider.position + _slider.middle_of(state.at.w + (times if what == Rules.ANA else -times)))
	elif what == Rules.WAIT and _wait.visible:
		finger.point(_wait.position + _wait.size / 2)
	elif Settings.tap:
		var s := state
		for i in times:
			s = Rules.act(room, s, what).state
		finger.point(_on_screen(s))
	else:
		finger.point(_stick.position + _stick.toward(what, state.dim >= 3))


## Where a place he could stand at is on the screen.
func _on_screen(s: State) -> Vector2:
	return on_screen(Vector3(s.at.x, s.at.y, s.at.z) + show_.rise(s.at.w))


func on_screen(at: Vector3) -> Vector2:
	return main.world.rig.unproject_position(at)


## Shows, over and over, what a hand does for this.
func gesture(finger: Finger, what: int) -> void:
	var button := button_at(what)
	if not Settings.touch:
		finger.key({Lesson.UNDO: "Z", Lesson.HINT: "H"}.get(what, Words.KEYS.get(what, "")), _coach.below(), true)
	elif button.has_area():
		# A little below, so that its name can still be read.
		var under := Vector2(button.get_center().x, button.end.y + 20)
		finger.again(under, under)
	elif what == Rules.POWER:
		_press_here(finger, _power)
	elif what > Rules.SHIFT:
		var rungs := room.dims.find(what - Rules.SHIFT) - room.dims.find(state.dim)
		var middle := size * Vector2(0.5, 0.55)
		var by := Vector2(0, -(SWIPE * rungs + 40 * signi(rungs)) / 2)
		finger.again(middle - by, middle + by)
	elif (what == Rules.ANA or what == Rules.KATA) and _stick.visible and _up_the_rows(Rules.FAR) == Rules.ANA:
		var to := Rules.FAR if what == Rules.ANA else Rules.NEAR
		finger.again(_stick.position + _stick.size / 2, _stick.position + _stick.toward(to, true))
	elif what == Rules.ANA or what == Rules.KATA:
		var from := _slider.middle_of(state.at.w)
		var to := _slider.middle_of(clampi(state.at.w + (3 if what == Rules.ANA else -3), 0, room.size.w - 1))
		finger.again(_slider.position + from, _slider.position + to)
	elif what == Rules.WAIT and _wait.visible:
		_press_here(finger, _wait)
	elif Settings.tap:
		var s := state
		for i in 0 if what == Rules.WAIT else 3:
			var o := Rules.act(room, s, what)
			if not o.ok:
				break
			s = o.state
		finger.again(_on_screen(s), _on_screen(s))
	else:
		finger.again(_stick.position + _stick.size / 2, _stick.position + _stick.toward(what, state.dim >= 3))


## Where a lesson's button is, or an empty place for whatever isn't one.
func button_at(what: int) -> Rect2:
	var button: Button = {Lesson.UNDO: _undo, Lesson.HINT: _hint}.get(what)
	return button.get_global_rect().grow_individual(0, -8, 0, -8) if button else Rect2()


func _press_here(finger: Finger, c: Control) -> void:
	var at := c.get_global_rect().get_center()
	finger.again(at, at)


## Is he in the middle of doing something?
func is_busy() -> bool:
	return _finger != -2 or _stick.is_held() or not _walk.is_empty() or not _down.is_empty() or show_.lost > 0


## Something else has the screen: a hint, a page, or the end of the room.
func is_watching() -> bool:
	return _demo != null or _over != null or _want_hint or _way_on != null or state.won


func folds_at() -> Rect2:
	return _folds.get_global_rect()


func light_hint() -> void:
	_light(true)


## Tap to move: he goes to the place under the finger, or as near as he can get.
func _go_to(at: Vector2) -> void:
	_finger_mark.tap(at)
	var rig: Rig = main.world.rig
	var nova := _on_screen(state)
	# On Nova himself, who is about two cells wide and three tall, it is a wait.
	var cell := rig.unproject_position(Vector3(state.at.x, state.at.y, state.at.z) + rig.basis.x).x - nova.x
	if absf(at.x - nova.x) < maxf(cell, 12) and absf(at.y - nova.y) < maxf(cell * 1.6, 20):
		if _stage().has_time():
			do(Rules.WAIT)
		return
	var from := rig.project_ray_origin(at)
	var ray := rig.project_ray_normal(at)
	var here := Vector3(state.at.x, state.at.y, state.at.z)
	var goal := _stage().goal
	var place := Vector3(goal.x, goal.y, goal.z) + show_.rise(goal.w)
	var row := goal.w if show_.in_rows() else -1
	# The light itself is a place too, though it hangs above the floor.
	if rig.unproject_position(place).distance_to(at) > 34:
		var body := Rules.body_of(state)
		var sheet := Plane(rig.basis.z, here)
		if show_.in_rows():
			row = _row_at(from, ray)
			here += show_.rise(row)
			sheet = Plane(Vector3.UP, (body.from.y - 0.5 if state.fall < 0 else body.to.y + 0.5) + show_.rise(row).y)
		elif state.dim >= 3:
			sheet = Plane(Vector3.UP, body.from.y - 0.5 if state.fall < 0 else body.to.y + 0.5)
		var hit: Variant = sheet.intersects_ray(from, ray)
		if hit == null:
			return
		place = hit
	if row >= 0:
		place -= show_.rise(row)
	_walk = Walker.way(room, state, place, row)
	_walk_in = 0
	if _walk.is_empty():
		show_.say("refuse")
		Sound.play("refuse", 0.7)


func _middle_of_rows() -> float:
	return (_stage().part.from.z + _stage().part.to.z) / 2.0


## The row under the finger: the one whose floor, or the air a body high above it, is there.
func _row_at(from: Vector3, ray: Vector3) -> int:
	var best := state.at.w
	var least := INF
	var back := show_.back()
	for w in room.size.w:
		if not show_.sees(w):
			continue
		var up := show_.rise(w)
		var hit: Variant = Plane(back, up.dot(back) + (_middle_of_rows() if not _stage().free else show_.at.dot(back))).intersects_ray(from, ray)
		if hit == null:
			continue
		var off := absf((hit as Vector3).y - up.y - state.at.y + 0.5)
		if off < least:
			least = off
			best = w
	return best


func _light(on: bool) -> void:
	if on and not _hint.has_meta("lit"):
		Sound.play("lit")
	if on:
		_hint.set_meta("lit", true)
		var s := Ui.box(Ui.AMBER)
		s.content_margin_left = 10
		s.content_margin_right = 10
		_hint.add_theme_stylebox_override("normal", s)
		_hint.add_theme_color_override("font_color", Ui.BARK)
		_hint.add_theme_constant_override("outline_size", 0)
	elif _hint.has_meta("lit"):
		_hint.remove_meta("lit")
		_hint.add_theme_stylebox_override("normal", Ui.quiet_button("", func() -> void: pass).get_theme_stylebox("normal"))
		_hint.add_theme_color_override("font_color", Color(Ui.CHALK, 0.88))
		_hint.add_theme_constant_override("outline_size", 4)


func _say(words: String) -> void:
	_want_hint = false
	_way_on = null
	_note.text = words
	_note_box.visible = words != ""
	if words and words == room.nudge:
		Sound.say("nudge-" + room.id)
	else:
		Sound.remark(Words.said(words))
	_place_words()


func _peek(dim: int) -> void:
	var can := dim if dim and dim != state.dim and room.dims.has(dim) and not state.won else 0
	if show_.peek == can:
		return
	show_.peek = can
	_mood()
	_ladder.set_to(room.dims, state.dim, can, state.shifts)


func _mood() -> void:
	Sound.feel({
		"dim": show_.dim(), "held": state.held > 0, "flipped": state.fall > 0, "thin": state.thin,
		"boss": room.boss == "big",
	})


## What stands under the name of the room.
func _tally() -> String:
	return Ui.plural(state.moves, "move")


func _refresh() -> void:
	var stage := _stage()
	var playing := not state.won
	_count.text = _tally()
	_show_folds(0 if stage.free else stage.shifts)
	_held.text = "Held for %s" % Ui.plural(state.held, "step") if state.held else ""
	_undo.disabled = _past.is_empty() or not playing
	_restart.disabled = _undo.disabled
	_hint.disabled = not playing
	var price := _hint_price()
	_hint.text = "Hint %d" % price if price else "Hint"
	_hint.icon = _COIN if price else null
	_ladder.visible = playing and room.dims.size() > 1
	_ladder.set_to(room.dims, state.dim, show_.peek, state.shifts)
	_stick.visible = Settings.touch and playing and not Settings.tap
	_stick.deep = state.dim >= 3
	_stick.waits = stage.has_time()
	if not playing:
		_stick.let_go()
		_slider.let_go()
		_keys.hold(-1)
	var most := stage.powers[state.dim - 1] if playing else 0
	if stage.free:
		most = mini(most, 1)
	_power.set_to(state.dim, mini(state.powers[state.dim - 1], most), most)
	# Under the thumb, down is a wait in the first two worlds and a step in the others.
	_wait.visible = playing and stage.has_time() and (not _stick.visible or state.dim >= 3)
	_tide.set_to(Rules.until_tide(room, state) if playing and show_.lost <= 0 else 0, _on_solid())
	_slider.visible = playing and state.dim == 4
	if _slider.visible:
		var open := PackedByteArray()
		var was := Rules.body_of(state)
		for w in room.size.w:
			var at := state.at
			at.w = w
			open.append(int(Rules.fits(room, state, Rules.body_box(at, 4, state.turn, state.thin), was)))
		_slider.set_to(room.size.w, state.at.w, state.thin, open, (28 if size.x > size.y else 30) if show_.by_rows() else (18 if size.y < 440 else 24), _slider_wide())
		_slider.warn(_drifters(state.beat), _drifters(state.beat + 1))
	elif state.dim != 4:
		_slider.let_go()
	if _coach:
		_coach.look()
	var fresh := playing and not _demo and (state.moves < 4 or Sound.speaking() and state.moves < 12)
	_story.visible = fresh and not _note_box.visible
	# What the coach says stands at the top.
	_how.text = "" if _coach else Words.how(room.id)
	if _how.text == "" and not _coach and _sideways():
		_how.text = Words.SIDEWAYS
	_how.visible = _story.visible and _how.text != ""
	if _lies_open():
		# He has read it by now, and the rows need the place.
		_story.visible = false
	_under.visible = _story.visible and _story.text != "" or _how.visible and not _lies_open()
	_mood()
	_lay_out()


## A long room is small on a phone held upright.
func _sideways() -> bool:
	return Settings.touch and size.x < size.y and state.dim < 3 and room.size.x > 21


## Would he land on something if down turned over here?
func _on_solid() -> bool:
	return state.dim == 1 or not _stage().tide or Rules.thrown_to(room, state) != Rules.NOWHERE


## The layers that moving shapes are in at this beat.
func _drifters(beat: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for ball in _stage().balls:
		if ball.moving:
			out.append(ball.layer(beat))
	return out


## One small map for each shift, and the used ones folded.
func _show_folds(all: int) -> void:
	var now := Vector2i(state.shifts, all)
	if now == _folds_shown:
		return
	_folds_shown = now
	for old in _folds.get_children():
		_folds.remove_child(old)
		old.queue_free()
	for i in all:
		_folds.add_child(Ui.mark("fold" if i < state.shifts else "fold-used", 20, Color("ffcf9a")))


func _lay_out() -> void:
	var safe: Rect2 = main.safe()
	var low := size.y < 440
	var tall := size.x < size.y
	var a := safe.position + Vector2(12, 8)
	var b := safe.end - Vector2(12, 12)
	_top.size = Vector2(size.x, a.y + 116)
	_tools.reset_size()
	_tools.position = Vector2(b.x - _tools.size.x + 6, a.y - 2)
	_title.position = a + Vector2(4, 0)
	_title.reset_size()
	if tall and _title.size.x > _tools.position.x - a.x - 8:
		# No room beside the buttons: the name goes under them.
		_title.position.y += 44
	_count.reset_size()
	_count.position = Vector2(a.x + 4, _title.position.y + 27)
	_folds.reset_size()
	_folds.position = Vector2(_count.position.x + _count.size.x + 10, _count.position.y + 1)
	_held.reset_size()
	_held.position = Vector2(
		_folds.position.x + (_folds.size.x + 10 if _folds_shown.y else 0.0), _count.position.y
	)
	_ladder.reset_size()
	if Settings.touch or tall:
		_ladder.position = Vector2(a.x, _count.position.y + 32)
	else:
		_ladder.position = Vector2(a.x + 4, size.y * 0.42 - _ladder.size.y / 2)
	_slider.position = Vector2(b.x - _slider.size.x, size.y * (0.44 if not low else 0.38) - _slider.size.y / 2)
	if low and Settings.touch:
		_slider.position = Vector2(b.x - _slider.size.x - 112, b.y - _slider.size.y)
	if show_.by_rows():
		# As big as a thumb needs, and where the thumb is.
		_slider.position = b - _slider.size - (Vector2(_power.size.x + 10, 0) if _power.visible else Vector2.ZERO)
	_stick.reset_size()
	_stick.position = Vector2(a.x + 4, b.y - _stick.size.y - (0 if low else 10))
	_power.reset_size()
	_power.position = Vector2(b.x - _power.size.x, b.y - _power.size.y - (6 if low else 18))
	_wait.reset_size()
	var over := _power.position.y - 8 if _power.visible else b.y
	if show_.by_rows() and _slider.visible and not _power.visible:
		over = _slider.position.y - 8
	_wait.position = Vector2(b.x - _wait.size.x, over - _wait.size.y)
	if tall and show_.by_rows() and _slider.visible and not _power.visible and _stick.visible:
		# Over the joystick, so the rows get all the height.
		_wait.position = Vector2(_stick.position.x + (_stick.size.x - _wait.size.x) / 2, _slider.position.y - 8)
	_tide.reset_size()
	_tide.position = Vector2(
		safe.get_center().x - _tide.size.x / 2,
		size.y * 0.2 + 14 if tall else a.y + (4.0 if low else 14.0)
	)
	var rig: Rig = main.world.rig
	var rows := show_.by_rows()
	var four := state.dim == 4 or _lies_open()
	if tall:
		rig.top = 0.2
		rig.bottom = 0.27 if _stick.visible else 0.2
		if rows and _slider.visible:
			rig.bottom = (size.y - minf(_slider.position.y, _wait.position.y if _wait.visible else INF) + 30) / size.y
			var y := (_ladder.position.y + _ladder.size.y if _ladder.visible else _count.position.y + 24.0) + 10
			if _tide.visible:
				_tide.position.y = y
				y += _tide.size.y + 6
			rig.top = y / size.y
		rig.side = 0.03
		rig.push = -0.13 if four and not rows else 0.0
	else:
		# The corners belong to the buttons and the middle to the room, which may use all of
		# the height. A flat room is square, so it stays clear of the thumbs as well.
		var thumbs := _stick.visible and state.dim == 2
		rig.top = 0.16 if _tide.visible else (0.04 if _lies_open() else 0.08)
		rig.bottom = 0.05 if Settings.touch else 0.12
		rig.side = 0.17 if thumbs else 0.05
		# With a power there are two things on the right.
		rig.push = -0.09 if _lies_open() and _power.visible else 0.0
	show_.reach = 10.0 if tall else 15.0
	show_.apart = Show.RISE if tall else Show.RISE_LOW
	if _coach and _coach.is_on() and rows and four and not tall:
		# Beside the rows, over the slider.
		rig.push = -0.08
		_coach.lay(Rect2(b.x - 296, a.y + 34, 296, 0))
	elif _coach and _coach.is_on():
		rig.top = maxf(rig.top, _lay_coach(a, b, tall) / maxf(1, size.y) + 0.02)
	_place_words()


## The coach's words go under everything at the top of a tall screen, and between the name
## and the buttons of a wide one, if there is room.
func _lay_coach(a: Vector2, b: Vector2, tall: bool) -> float:
	if tall:
		var y := _count.position.y + 34
		if _ladder.visible:
			y = _ladder.position.y + _ladder.size.y + 8
		return _coach.lay(Rect2(a.x, y, b.x - a.x, 0))
	var left := maxf(_title.position.x + _title.size.x, _folds.position.x + _folds.size.x)
	if _ladder.visible:
		left = maxf(left, _ladder.position.x + _ladder.size.x)
	left += 14
	var right := _tools.position.x - 6
	var top := a.y
	if right - left < 300:
		right = b.x
		top += 44
	var wide := minf(right - left, 520)
	var middle := clampf(size.x / 2, left + wide / 2, right - wide / 2)
	return _coach.lay(Rect2(middle - wide / 2, top, wide, 0))


func _place_words() -> void:
	var safe: Rect2 = main.safe()
	var tall := size.x < size.y
	var wide := minf(safe.size.x - (32.0 if tall else 320.0), 560)
	var x := safe.get_center().x - wide / 2
	var y := safe.end.y - (40.0 if _demo else 16.0)
	# The rows of an open room need all of the height, and leave the left side free.
	var beside := _lies_open() and not tall
	if beside:
		x = safe.position.x + 16
		wide = safe.size.x * (0.35 if _stage().free else 0.29)
		y = _stick.position.y - 6 if _stick.visible else safe.end.y - 24
	if tall:
		# Over the buttons, since there is no room between them.
		y = safe.end.y - (176.0 if Settings.touch else 24.0)
		if not Settings.touch and _power.visible:
			y = (_wait if _wait.visible else _power).position.y - 12
		if show_.by_rows() and _slider.visible:
			y = minf(y, (_wait if _wait.visible else _slider).position.y - 10)
	if _note_box.visible:
		var line := _note.get_theme_default_font().get_string_size(_note.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		var w := minf(wide, line + 32)
		_note_box.size = Vector2(w, 0)
		_note.size.x = w - 28
		_note_box.size = Vector2(w, _note.get_line_count() * 22 + 18)
		_note_box.position = Vector2(x + wide / 2 - w / 2, y - _note_box.size.y)
		_story.modulate.a = 0.0
		_how.modulate.a = 0.0
		return
	if _story.modulate.a == 0.0 and _story.visible and state.moves > 0:
		_story.modulate.a = 1
		_how.modulate.a = 1
	if _how.visible:
		_how.size = Vector2(wide, 0)
		y -= _how.get_line_count() * 21
		_how.position = Vector2(x, y)
		y -= 4
	_story.size = Vector2(wide, 0)
	y -= _story.get_line_count() * 27
	_story.position = Vector2(x, y)
	_under.position = Vector2(0, y - 40)
	_under.size = Vector2(size.x, size.y - _under.position.y)


func _process(delta: float) -> void:
	_read -= delta
	if _gone and show_.lost <= 0:
		_gone = false
		_refresh()
	# The guide finishes the sentence first.
	if _way_on and _read <= 0 and (_read < -5 or not Sound.speaking()):
		var by := _way_on
		_way_on = null
		_watch(by)
	if _demo:
		return
	if _walk:
		_walk_in -= delta
		if _walk_in <= 0:
			_walk_in += Repeater.NEXT
			var what := _walk[0]
			_walk.remove_at(0)
			_act(what)
	if _digit and not _digit_peek:
		_digit_for += delta
		if _digit_for > PEEK_AFTER:
			_digit_peek = true
			_peek(_digit)
	if state.won:
		_won_for += delta
		if not _carded and _won_for > (1.9 if room.boss == "big" else 1.1):
			_carded = true
			_open_card()
		return
	if _hint.has_meta("lit"):
		_hint.modulate.a = 0.78 + 0.22 * sin(show_.time * 2.4)
	else:
		_hint.modulate.a = 1
	if _solver:
		if not OS.has_feature("threads") and _solver.run(3000 if _want_hint else 1000):
			_solved(_solver)
		return
	if _over or _past.is_empty() or _stage().free:
		return
	_look_in -= delta
	if _look_in <= 0:
		_look_in = LOOK_EVERY
		_search()


## Looks for the best way on from here, beside the game where that can be done.
func _search() -> void:
	if _solver:
		_solver.stop()
	_solver = Solver.new(room, state)
	if OS.has_feature("threads"):
		_solver.start(_solved)


func _exit_tree() -> void:
	if _solver:
		_solver.stop()


## Is he getting anywhere?
func _solved(s: Solver) -> void:
	# He may have asked again since, or left the room.
	if s != _solver:
		return
	_solver = null
	if _want_hint:
		if s.acts.is_empty():
			_say(Words.hint(s.acts, state, s.sure))
		else:
			_way_on = s
		return
	var left := INF
	if not s.acts.is_empty():
		left = s.acts.size() + 100 * (room.stages.size() - s.first.stage)
	if left < _closest:
		_closest = left
		_stuck = 0
	else:
		_stuck += LOOK_EVERY
	if _stuck >= STUCK_AFTER:
		_stuck = 0
		_light(true)
		Sound.remark("stuck")


# The open middle of the picture: swipe for the dimension, or lean the view.
func _on_area(e: InputEvent) -> void:
	if e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var finger := -1
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		finger = e.index
	if e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		if e.pressed:
			if _finger != -2 or state.won:
				return
			_finger = finger
			_from = e.position
			_kind = "lean" if finger < 0 else ""
			_lean = show_.lean
			_to = 0
		elif finger == _finger:
			_finger = -2
			if _kind == "" and Settings.touch and (Settings.tap or show_.in_rows()) and not _over and not _demo:
				_go_to(e.position)
			elif _kind == "swipe":
				_end_swipe(e.position, e is InputEventScreenTouch and e.canceled)
	elif (e is InputEventScreenDrag or e is InputEventMouseMotion) and finger == _finger:
		var d: Vector2 = e.position - _from
		if _kind == "" and d.length() > 14:
			_kind = "swipe" if absf(d.y) > absf(d.x) else "lean"
		if _kind == "lean":
			show_.lean = Vector2(
				clampf(_lean.x - d.x * 0.006, -0.7, 1.0), clampf(_lean.y + d.y * 0.005, -0.35, 0.6)
			)
		elif _kind == "swipe":
			var i := clampi(room.dims.find(state.dim) + roundi(-d.y / SWIPE), 0, room.dims.size() - 1)
			var goal := room.dims[i]
			if goal == state.dim:
				goal = 0
			if goal != _to:
				_to = goal
				_peek(goal)


func _end_swipe(at: Vector2, canceled: bool) -> void:
	_peek(0)
	if canceled:
		return
	if _to:
		do(Rules.SHIFT + _to)
	elif absf(at.y - _from.y) > 30:
		var i := room.dims.find(state.dim) + (1 if at.y < _from.y else -1)
		if i >= 0 and i < room.dims.size():
			do(Rules.SHIFT + room.dims[i])


const MOVES := {
	KEY_RIGHT: "right", KEY_LEFT: "left", KEY_UP: "up", KEY_DOWN: "down",
	KEY_D: "right", KEY_A: "left", KEY_W: "up", KEY_S: "down", KEY_Q: "kata", KEY_E: "ana",
}


func _way(key: int) -> int:
	match MOVES[key]:
		"right":
			return Rules.RIGHT
		"left":
			return Rules.LEFT
		"ana":
			return Rules.ANA
		"kata":
			return Rules.KATA
		"up":
			return Rules.FAR if state.dim >= 3 else -1
	if state.dim >= 3:
		return Rules.NEAR
	return Rules.WAIT if _stage().has_time() else -1


func _unhandled_key_input(event: InputEvent) -> void:
	var e := event as InputEventKey
	if _over or _demo or e.ctrl_pressed or e.meta_pressed or e.alt_pressed:
		return
	var key := e.keycode
	if MOVES.has(key):
		if e.pressed and not e.echo and not _down.has(key):
			_down.append(key)
		elif not e.pressed:
			_down.erase(key)
		_keys.hold(_way(_down[-1]) if _down else -1)
	elif key >= KEY_1 and key <= KEY_4:
		var d := key - KEY_0
		if e.pressed and not e.echo and not _digit:
			_digit = d
			_digit_for = 0
			_digit_peek = false
		elif not e.pressed and _digit == d:
			_digit = 0
			if _digit_peek:
				_peek(0)
			else:
				do(Rules.SHIFT + d)
	elif e.pressed and not e.echo:
		match key:
			KEY_SPACE:
				do(Rules.POWER)
			KEY_Z, KEY_BACKSPACE:
				undo()
			KEY_R:
				restart()
			KEY_H:
				help()
			KEY_X, KEY_PERIOD:
				if _stage().has_time():
					do(Rules.WAIT)
			KEY_P:
				pause()
			_:
				return
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_down.clear()
		_keys.hold(-1)
		_stick.let_go()
		_slider.let_go()
		_finger = -2
		_digit = 0
		_peek(0)


func back() -> bool:
	if _demo:
		_demo.ended.emit()
	elif _carded and _over:
		main.open_map()
	elif _over:
		_close()
		Sound.play("tap")
	else:
		pause()
	return true


func _close() -> void:
	if _over:
		_over.queue_free()
		_over = null
		_refresh()


## Over a room: go on, start again, or leave it. Nothing moves meanwhile.
func pause() -> void:
	if _over or _demo:
		return
	_walk.clear()
	Sound.play("tap")
	_peek(0)
	_down.clear()
	_keys.hold(-1)
	_pause_page("menu")


## A sheet over the room, and the column to fill it with.
func _sheet() -> VBoxContainer:
	_close()
	var sheet := ColorRect.new()
	sheet.color = Color(Ui.INK, 0.9)
	sheet.set_anchors_preset(PRESET_FULL_RECT)
	_over = sheet
	add_child(sheet)
	_refresh()
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sheet.add_child(scroll)
	var safe: Rect2 = main.safe()
	var middle := CenterContainer.new()
	middle.size_flags_horizontal = SIZE_EXPAND_FILL
	middle.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.add_child(middle)
	var all := VBoxContainer.new()
	all.custom_minimum_size.x = minf(safe.size.x - 40, 420)
	middle.add_child(Ui.pad(all, 0, 16))
	Ui.rise(all)
	return all


func _pause_page(page: String) -> void:
	var all := _sheet()
	var back_ := func() -> void:
		Sound.play("tap")
		_pause_page("menu")
	if page == "settings":
		all.add_child(Panels.settings(back_))
	elif page == "how":
		all.add_child(Panels.how(back_))
	else:
		all.add_child(Ui.heading(room.title, 30))
		var on := Ui.main_button("Go on", func() -> void:
			Sound.play("tap")
			_close())
		all.add_child(on)
		var rows := GridContainer.new()
		rows.columns = 2 if size.y < 440 else 1
		if not _stage().free:
			var again := Ui.row("Start this room again", restart)
			again.disabled = _past.is_empty() or state.won
			rows.add_child(again)
		rows.add_child(Ui.row("How to play", func() -> void:
			Sound.play("tap")
			_pause_page("how")))
		rows.add_child(Ui.row("Settings", func() -> void:
			Sound.play("tap")
			_pause_page("settings")))
		rows.add_child(Ui.row("Rooms", main.open_map))
		rows.add_child(Ui.row("Main menu", main.open_menu))
		if main.can_fill():
			rows.add_child(Ui.row("Leave full screen" if main.is_full() else "Full screen", func() -> void:
				main.fill()
				_close()))
		all.add_child(rows)
		if not Settings.touch:
			on.grab_focus.call_deferred()


func _open_card() -> void:
	var stars := Game.stars_for(room, state)
	var used := state.used_shifts + state.used_powers
	var fewest: int = room.par.shifts + room.par.powers
	var words := [
		"It broke open" if room.boss == "big" else "Map piece found",
		Ui.plural(state.moves, "move") if stars[1]
			else "%s. The star is for %d or fewer" % [Ui.plural(state.moves, "move"), room.moves_for_star()],
		("Shifts and powers used: %d, the fewest there is" % used if used else "No shifts or powers needed")
			if stars[2] else "Shifts and powers used: %d. It can be done with %d" % [used, fewest],
	]
	var holder: Container = CenterContainer.new() if size.x > size.y else VBoxContainer.new()
	if holder is VBoxContainer:
		(holder as VBoxContainer).alignment = BoxContainer.ALIGNMENT_END
	var safe: Rect2 = main.safe()
	holder.position = safe.position + Vector2(16, 16)
	holder.size = safe.size - Vector2(32, 40)
	holder.mouse_filter = MOUSE_FILTER_IGNORE
	_over = holder
	add_child(holder)
	var card := PanelContainer.new()
	var paper := Ui.box(Color(Ui.PAPER, 0.94), 10, Color(Ui.CHALK, 0.2))
	paper.set_content_margin_all(20)
	paper.shadow_color = Color(0, 0, 0, 0.45)
	paper.shadow_size = 22
	card.add_theme_stylebox_override("panel", paper)
	card.custom_minimum_size.x = minf(holder.size.x, 390)
	holder.add_child(card)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 9)
	card.add_child(all)
	all.add_child(Ui.heading(room.title, 26))
	for i in 3:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		var star := Ui.mark("star" if stars[i] else "star-off", 22)
		line.add_child(star)
		var l := Ui.label(words[i], 15, Ui.CHALK if stars[i] else Color(Ui.CHALK, 0.65), true)
		l.size_flags_horizontal = SIZE_EXPAND_FILL
		line.add_child(l)
		all.add_child(line)
		if stars[i]:
			Sound.play("star", 1, 1 + i * 0.122, 0.15 + i * 0.17)
			Ui.rise(star, 0.15 + i * 0.17)
	var best: Dictionary = Game.done[room.id]
	if best.moves < state.moves:
		all.add_child(Ui.label("Your best here is %s." % Ui.plural(best.moves, "move"), 14, Color(Ui.CHALK, 0.65)))
	if room.id == Game.free_data.after:
		all.add_child(Ui.label("Free play is open now. You find it in the main menu.", 15, Ui.WARM, true))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var next := Ui.main_button("Go on" if index == Game.rooms.size() - 1 else "Next room", func() -> void: main.next(index))
	row.add_child(next)
	row.add_child(Ui.quiet_button("Again", restart, 16))
	row.add_child(Ui.quiet_button("Map", main.open_map, 16))
	all.add_child(Ui.space(2))
	all.add_child(row)
	if not Settings.touch:
		next.grab_focus.call_deferred()
	Ui.rise(card)
