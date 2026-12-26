class_name WorldView
extends Node3D
## The 3D picture of one room, and everything that moves in it.

signal slow

## Pictures to time before saying anything, and the first ones to leave out.
const COUNT := 60
const SKIP := 50
## Slower than this and the picture gets lighter.
const SLOW := 1.0 / 45

var show_: Show
var rig := Rig.new()

var _nova: NovaBody
var _space: Space
## One, or one for each layer of a room that shows them in rows.
var _slabs: Array[Slabs] = []
var _sparks: Things.Sparks
var _things: Array[Thing] = []
var _parts := Node3D.new()
var _stage := -1
var _skip := SKIP
var _count := 0
var _spent := 0.0


func _init() -> void:
	# No lamps, no shadow maps, no second pass: real.gdshaderinc works all the light out.
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Look.SPACE
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 2.2
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	add_child(rig)
	add_child(_parts)
	rig.make_current()


## Puts a room on screen.
func open(show: Show) -> void:
	if show_ and show_ != show:
		show_.moment.disconnect(_burst)
	var again := show_ == show
	show_ = show
	var quality := Settings.quality()
	Look.weigh(quality.lite, quality.full)
	for old in _parts.get_children():
		old.queue_free()
	var place := Look.place(show.room.chapter)
	_space = Space.new(show.room, place, quality.dust)
	_nova = NovaFigure.new()
	_sparks = Things.Sparks.new()
	for part: Node3D in [_space, _nova, _nova.trail, _sparks]:
		_parts.add_child(part)
	_things = []
	_slabs = []
	RenderingServer.global_shader_parameter_set("from_above", place.above)
	RenderingServer.global_shader_parameter_set("from_below", place.below)
	RenderingServer.global_shader_parameter_set("sun", place.sun)
	RenderingServer.global_shader_parameter_set("around", place.around)
	var guardian := Guardians.make(show)
	if guardian:
		_things.append(guardian)
		_parts.add_child(guardian)
	_stage = -1
	_build_stage()
	if not again:
		show.moment.connect(_burst)
		rig.span = 17.0 if show.stage().free else 0.0
		rig.cut()
	_start_count()


## The player, or a slow device, asked for another picture.
func tune() -> void:
	var quality := Settings.quality()
	if show_ and (Look.lite != quality.lite or Look.full != quality.full):
		open(show_)
	else:
		_start_count()


func _start_count() -> void:
	_skip = SKIP
	_count = 0
	_spent = 0


func _build_stage() -> void:
	_stage = show_.state.stage
	for old in _slabs:
		old.queue_free()
	_slabs = []
	for i in range(_things.size() - 1, -1, -1):
		if _things[i].has_meta("stage"):
			_things[i].queue_free()
			_things.remove_at(i)
	var by_rows := show_.by_rows()
	var rows := show_.room.size.w if by_rows else 1
	var free := show_.stage().free
	for row in 1 if free else rows:
		_slabs.append(Slabs.new(show_, row if by_rows and not free else -1))
		_parts.add_child(_slabs[row])
	_space.stand(_slabs[0].shades())
	var stage := show_.stage()
	for thing: Thing in [
		Things.Goal.new(stage, show_.room.id == "keeper" or stage.free),
		Things.Keys.new(stage),
		Things.Lamps.new(stage),
		Things.Balls.new(stage, rows),
		Movers.Beams.new(stage),
		Movers.Plates.new(stage),
		Movers.Follower.new(stage),
		Movers.Echo.new(),
		Omens.new(),
		Things.Guides.new(show_),
	]:
		_add(thing)
	if stage.free:
		for folk: Dictionary in Game.free_data.folk:
			_add(Movers.Folk.new(folk))


## Something that goes when this stage does.
func _add(thing: Thing) -> void:
	thing.set_meta("stage", true)
	_things.append(thing)
	_parts.add_child(thing)


func _burst(what: String, at: Vector3) -> void:
	var flat := 0.8 if show_.dim() <= 2 else 0.0
	at -= _sparks.position
	match what:
		"hit":
			_sparks.burst(at, Look.ROSE, 60, 7, flat)
		"gone":
			_sparks.burst(at, Look.CHALK, 60, 5, flat)
		"key":
			_sparks.burst(at, Look.AMBER, 34, 4, flat)
		"goal":
			_sparks.burst(at, Look.MINT, 90, 6, flat)
		"stage":
			_sparks.burst(Vector3(maxf(at.x, 14), at.y, 0), Look.EYE, 80, 8, flat)
		"shift":
			_sparks.burst(at, Look.GLOW, 36, 5, flat)
		"power":
			_sparks.burst(at, Look.CHALK, 22, 3.4, flat)
		"land":
			_sparks.burst(at - Vector3(0, 1.3 * show_.upright, 0), Look.STONE, 14, 1.8, flat)


func _process(delta: float) -> void:
	if not show_:
		return
	_pace(delta)
	var dt := minf(delta, 0.05)
	if show_.state.stage != _stage:
		_build_stage()
	show_.tick(dt)
	if show_.stage().free and show_.is_open() and _slabs.size() == 1:
		# Not before he needs them.
		for row in show_.room.size.w:
			_slabs.append(Slabs.new(show_, row, _slabs[0]))
			_parts.add_child(_slabs[-1])
	RenderingServer.global_shader_parameter_set("clock", fmod(show_.time, 3600.0))
	RenderingServer.global_shader_parameter_set("hush", show_.hush)
	RenderingServer.global_shader_parameter_set("nova_at", show_.spot())
	var size := get_viewport().get_visible_rect().size
	rig.follow(show_, dt, size.x / maxf(1, size.y))
	_nova.update(show_, dt, rig)
	for slabs in _slabs:
		slabs.update(show_, dt)
	for thing in _things:
		thing.update(show_, dt)
	_sparks.position = show_.rise(show_.layer)
	_sparks.update(show_, dt)
	_space.update(show_, dt, rig)


func _pace(delta: float) -> void:
	if _skip > 0:
		_skip -= 1
	elif delta < 0.4:
		# A long gap is an app that was away, not a slow one.
		_spent += delta
		_count += 1
		if _count == COUNT:
			if _spent / COUNT > SLOW:
				slow.emit()
			_count = 0
			_spent = 0
