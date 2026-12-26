extends Node
## Holds the picture and the screen over it, and goes from one screen to the next.

var world := WorldView.new()
var screen: Control
var _layer := CanvasLayer.new()
var _root := Control.new()
var _shade := ColorRect.new()


func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	get_tree().quit_on_go_back = false
	add_child(world)
	add_child(_layer)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = Ui.theme()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_root)
	# Hides the seam between two rooms.
	var over := CanvasLayer.new()
	over.layer = 5
	_shade.color = Ui.INK
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(_shade)
	add_child(over)
	world.slow.connect(func() -> void:
		Settings.lighter()
		world.tune())
	Settings.changed.connect(world.tune)
	get_tree().root.size_changed.connect(_scale)
	_scale()
	WarmUp.new(world.rig)
	Game.loaded.connect(func() -> void:
		if screen is MenuScreen:
			open_menu())
	Page.tell("ready")
	open_menu()


## The screens are laid out in points that are about as big on every device.
func _scale() -> void:
	var root := get_tree().root
	var k := 1.0
	if OS.has_feature("web"):
		k = float(JavaScriptBridge.eval("window.devicePixelRatio || 1", true))
	elif OS.has_feature("mobile"):
		k = DisplayServer.screen_get_dpi() / 160.0
	elif OS.has_environment("NOVA_ZOOM"):
		# For pictures as sharp as a phone's, in a window.
		k = float(OS.get_environment("NOVA_ZOOM"))
	var short := minf(root.size.x, root.size.y)
	k = clampf(k, short / 900.0, short / 330.0)
	if not is_equal_approx(root.content_scale_factor, k):
		root.content_scale_factor = k


## The part of the screen that no camera hole or round corner covers, in points.
func safe() -> Rect2:
	var root := get_tree().root
	var all := root.get_visible_rect()
	if not OS.has_feature("mobile"):
		return all
	var k := root.content_scale_factor
	var free := Rect2(DisplayServer.get_display_safe_area())
	var from := (free.position - Vector2(root.position)) / k
	return Rect2(from, free.size / k).intersection(all)


func _swap(next: Control) -> void:
	if screen:
		screen.queue_free()
	Sound.hush()
	screen = next
	_root.add_child(next)
	world.visible = not (next is MapScreen or next is ComicScreen)
	world.set_process(world.visible)
	_shade.modulate.a = 1
	_shade.show()
	var t := _shade.create_tween()
	t.tween_property(_shade, "modulate:a", 0.0, 0.4)
	t.tween_callback(_shade.hide)


func open_menu() -> void:
	_swap(MenuScreen.new(self))


func open_map() -> void:
	_swap(MapScreen.new(self))


func open_room(i: int) -> void:
	# In a page on a phone a room needs the whole screen, or the stick ends up below the edge.
	if Page.framed and Settings.touch and not Page.full:
		fill()
	_swap(RoomScreen.new(self, Game.rooms[i], i))


## One of the small rooms to learn in.
func open_guide(i := 0) -> void:
	if Page.framed and Settings.touch and not Page.full:
		fill()
	_swap(GuideScreen.new(self, i))


func open_free() -> void:
	_swap(FreeScreen.new(self))


## `to` is the room it leads to. Below zero it goes back to the map.
func open_scene(scene: String, to: int) -> void:
	_swap(ComicScreen.new(self, scene, func(choice: String) -> void:
		Game.saw(scene)
		if choice:
			Game.choose(choice)
			open_scene(choice, -1)
		elif to < 0:
			open_map()
		else:
			open_room(to)))


func play() -> void:
	Sound.play("up")
	if Game.is_new():
		open_guide()
		return
	var i := Game.next_room()
	if i < 0:
		open_map()
	else:
		enter(i, i - 1)


## Into a room, by way of the scene that leads to its world if he hasn't seen it.
func enter(i: int, from: int) -> void:
	var room := Game.rooms[i]
	var scene := "" if from < 0 else Game.scene_before(room, Game.rooms[from])
	Game.last = room.id
	Game.save()
	if scene and not Game.scenes.has(scene):
		open_scene(scene, i)
	else:
		open_room(i)


func next(i: int) -> void:
	if Game.trial and not Game.is_open(i + 1):
		open_map()
	elif i + 1 < Game.rooms.size():
		enter(i + 1, i)
	else:
		open_scene("end", -1)


## On a computer or in a page the game can fill the screen. On a phone it already does.
func can_fill() -> bool:
	return not OS.has_feature("mobile")


func is_full() -> bool:
	if Page.framed:
		return Page.full
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN


func fill() -> void:
	if Page.framed:
		Page.tell("fill")
		return
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_WINDOWED if is_full() else DisplayServer.WINDOW_MODE_FULLSCREEN
	)


func _exit_tree() -> void:
	Solver.stop_all()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		get_tree().quit()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back()


func _back() -> void:
	if not screen.call("back") and OS.has_feature("mobile"):
		get_tree().quit()


func _unhandled_key_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		_back()
		get_viewport().set_input_as_handled()
