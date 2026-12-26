class_name GuideScreen
extends RoomScreen
## The guide for a new player: three small rooms to try things in, before the story. It can
## be skipped at any time, and played again from How to play.

var _part := 0


func _init(m: Node, part: int) -> void:
	_part = part
	super(m, Game.guide[part], part)
	_restart.hide()
	_undo.visible = part == 1
	_hint.visible = part == 2
	var skip := Ui.quiet_button("Skip guide", _leave.bind(false))
	skip.focus_mode = FOCUS_NONE
	_tools.add_child(skip)
	_tools.move_child(skip, _menu.get_index())
	# There is no riddle here to give an idea of: the first hint is already the clip.
	_asked = 1


func _to_learn() -> Array[Lesson]:
	return Lessons.guide(room.id)


func _tally() -> String:
	return "%d of %d" % [_part + 1, Game.guide.size()]


## Nothing here counts, or costs anything.
func _record() -> void:
	pass


func _hint_price() -> int:
	return 0


func _pay_hint() -> void:
	pass


func _open_card() -> void:
	if _part + 1 < Game.guide.size():
		main.open_guide(_part + 1)
		return
	Game.had_guide(true)
	Sound.say("guide-done")
	var all := _sheet()
	all.add_child(Ui.heading("You are ready", 30))
	all.add_child(Ui.label(Words.READY, 17, Color(Ui.CHALK, 0.9), true))
	all.add_child(Ui.label("This guide is always in the menu, under How to play.", 15, Color(Ui.CHALK, 0.65), true))
	all.add_child(Ui.space(6))
	var on := Ui.main_button("Start the story" if Game.done.is_empty() else "Go on", _leave.bind(true))
	all.add_child(on)
	if not Settings.touch:
		on.grab_focus.call_deferred()


## Into the story when he has only just begun, and otherwise back to where he was.
func _leave(finished: bool) -> void:
	Sound.play("tap")
	Game.had_guide(finished)
	if Game.done.is_empty():
		main.play()
	else:
		main.open_menu()
