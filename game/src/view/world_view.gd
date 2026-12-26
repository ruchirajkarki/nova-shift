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
var _slabs: Slabs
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
	if Look.spot:
		var sky := Sky.new()
		var wide := PanoramaSkyMaterial.new()
		wide.panorama = ImageTexture.create_from_image(Image.load_from_file(Look.places + "out/%s/around.exr" % Look.spot))
		sky.sky_material = wide
		sky.radiance_size = Sky.RADIANCE_SIZE_256
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_sky_contribution = 1.0
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
		env.tonemap_mode = Environment.TONE_MAPPER_AGX
		env.tonemap_exposure = Look.spots[Look.spot].get("exposure", 1.5)
		env.adjustment_enabled = true
		env.adjustment_brightness = Look.spots[Look.spot].get("lift", 1.0)
		env.tonemap_agx_white = Look.spots[Look.spot].get("white", 16.3)
		env.tonemap_agx_contrast = Look.spots[Look.spot].get("con", 1.1)
		ProjectSettings.set_setting("rendering/lights_and_shadows/directional_shadow/size", 4096)
		RenderingServer.directional_shadow_atlas_set_size(4096, true)
		RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_HIGH)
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
	Look.lite = Settings.quality().lite
	for old in _parts.get_children():
		old.queue_free()
	var size := show.room.size
	_space = Space.new(show.room, Settings.quality().dust)
	_nova = NovaFigure.new()
	_sparks = Things.Sparks.new()
	for part: Node3D in [_space, _nova, _nova.trail, _sparks]:
		_parts.add_child(part)
	_things = []
	_slabs = null
	var place := Look.place(show.room.world)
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
	if show_ and Look.lite != Settings.quality().lite:
		open(show_)
	else:
		_start_count()


func _start_count() -> void:
	_skip = SKIP
	_count = 0
	_spent = 0


func _build_stage() -> void:
	_stage = show_.state.stage
	if _slabs:
		_slabs.queue_free()
	for i in range(_things.size() - 1, -1, -1):
		if _things[i].has_meta("stage"):
			_things[i].queue_free()
			_things.remove_at(i)
	_slabs = Slabs.new(show_)
	_parts.add_child(_slabs)
	var stage := show_.stage()
	for thing: Thing in [
		Things.Goal.new(stage, show_.room.id == "keeper" or stage.free),
		Things.Keys.new(stage),
		Things.Lamps.new(stage),
		Things.Balls.new(stage),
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
	RenderingServer.global_shader_parameter_set("clock", fmod(show_.time, 3600.0))
	RenderingServer.global_shader_parameter_set("hush", show_.hush)
	RenderingServer.global_shader_parameter_set("nova_at", show_.at)
	var size := get_viewport().get_visible_rect().size
	rig.follow(show_, dt, size.x / maxf(1, size.y))
	_nova.update(show_, dt, rig)
	_slabs.update(show_, dt)
	for thing in _things:
		thing.update(show_, dt)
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
