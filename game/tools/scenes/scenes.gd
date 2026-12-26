extends Node3D
## Sets up the pictures of the story scenes with the game's own actors, stones and places,
## and photographs them. tools/scenes/scenes.sh does all of them and shrinks them.
##   SHOTS=<folder> godot tools/scenes/scenes.tscn -- flat-1 deep-3 ...

const SIZE := {
	"flat-1": Vector2(600, 150), "flat-2": Vector2(200, 330), "flat-3": Vector2(400, 330),
	"deep-1": Vector2(400, 250), "deep-2": Vector2(200, 250), "deep-3": Vector2(600, 250),
	"open-1": Vector2(400, 250), "open-2": Vector2(200, 250), "open-3": Vector2(600, 250),
	"builder-1": Vector2(300, 250), "builder-2": Vector2(300, 250), "builder-3": Vector2(600, 250),
	"end-1": Vector2(600, 250), "end-2": Vector2(300, 250), "end-3": Vector2(300, 250),
	"tear-1": Vector2(600, 250), "tear-2": Vector2(600, 250),
	"leave-1": Vector2(600, 250), "leave-2": Vector2(600, 250),
	"nova": Vector2(200, 250), "court": Vector2(256, 256),
}
## The chapter whose place each world is pictured in, and how that world hangs behind the map.
const CHAPTER := [0, 0, 2, 4, 9]
const PAGE := ["", "line", "flat", "deep", "open"]
## Points of the photograph for each point of the page.
const SHARP := 4.0

var _set: Node3D
var _view := SubViewport.new()
var _camera := Camera3D.new()
var _place: Look.Place
var _scenery: Scenery


func _ready() -> void:
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_view.own_world_3d = true
	add_child(_view)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Look.SPACE
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 2.2
	var world := WorldEnvironment.new()
	world.environment = env
	_view.add_child(world)
	_view.add_child(_camera)
	_camera.make_current()
	RenderingServer.global_shader_parameter_set("clock", 3.1)
	RenderingServer.global_shader_parameter_set("hush", 0.0)
	for name_ in OS.get_cmdline_user_args():
		seed(7)
		if _set:
			_set.queue_free()
		_set = Node3D.new()
		_view.add_child(_set)
		_view.size = Vector2i(SIZE[name_] * SHARP)
		_view.transparent_bg = name_ == "nova"
		RenderingServer.global_shader_parameter_set("goal_at", Vector4(0, 0, 0, 0))
		RenderingServer.global_shader_parameter_set("nova_glow", 0.0)
		RenderingServer.global_shader_parameter_set("nova_shade", 0.0)
		call(name_.replace("-", "_"))
		if _scenery:
			_scenery.update(0, _camera)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		_view.get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("SHOTS"), name_])
	get_tree().quit()


## Nova by himself with nothing behind him, for the map and the icon.
func nova() -> void:
	_look(4, Vector3(0, -0.2, 0), 7.2, 0.06)
	_set.get_child(0).free()
	_nova(Vector3.ZERO, 0.3)


## The Deep with nobody in it, for tools/map_pictures.py.
func court() -> void:
	_look(3, Vector3(0, 4, 0), 34, 0.16, 0.5, 40, -0.5)


## Which world it is in, and where the camera stands: what it looks at, from how far, from
## how high and from which side.
func _look(world: int, at: Vector3, far: float, lift := 0.0, turn := 0.0, wide := 26.0, ground := -1.5) -> void:
	_place = Look.place(CHAPTER[world])
	RenderingServer.global_shader_parameter_set("from_above", _place.above)
	RenderingServer.global_shader_parameter_set("from_below", _place.below)
	RenderingServer.global_shader_parameter_set("sun", _place.sun)
	RenderingServer.global_shader_parameter_set("around", _place.around)
	var back := Vector3(sin(turn) * cos(lift), sin(lift), cos(turn) * cos(lift))
	var across := Vector3(cos(turn), 0, -sin(turn))
	_camera.transform = Transform3D(Basis(across, back.cross(across), back), at + back * far)
	_camera.fov = wide
	_camera.far = 900
	_scenery = null
	if _place.scenery:
		_scenery = Scenery.new(_place.scenery)
		_scenery.position.y = ground + 0.5
		_set.add_child(_scenery)
		return
	var round_ := world > 2
	var look := Look.material(
		preload("res://shaders/round.gdshader") if round_ else preload("res://shaders/far.gdshader"),
		{"picture": _place.picture, "wide": _place.wide}
	)
	var sky := Look.mesh(Shapes.sphere(64) if round_ else Shapes.quad(), look)
	if round_:
		look.render_priority = Material.RENDER_PRIORITY_MAX
		sky.scale = Vector3.ONE * 400
		sky.position = _camera.position
	else:
		sky.sorting_offset = -10
		sky.scale = Vector3(Space.BACK, Space.BACK, 1) * 0.8
		sky.position = Vector3(at.x, at.y, -16)
	_set.add_child(sky)


func _put(node: Node3D, at: Vector3, turn := Vector3.ZERO, size := 1.0) -> Node3D:
	node.position = at
	node.rotation = turn
	node.scale = Vector3.ONE * size
	_set.add_child(node)
	return node


## `how` sets what Show knows about him: spark, twin, yaw, since_move.
func _nova(at: Vector3, yaw: float, how := {}, pose := {}) -> NovaFigure:
	var show := Show.new(Game.rooms[-1], Rules.begin(Game.rooms[-1]))
	show.at = at
	show.spark = 0.0
	show.flat = 0.0
	show.upright = 1.0
	show.state.dim = 3
	for key: String in how:
		show.set(key, how[key])
	var nova := NovaFigure.new()
	_set.add_child(nova)
	if how.has("yaw") or show.spark == 0:
		show.yaw = yaw
		show.turn = yaw * 2 / PI
	for i in 40:
		show.time += 0.02
		nova.update(show, 0.02, _camera)
	for bone: String in pose:
		nova._turn(bone, pose[bone].x, pose[bone].y, pose[bone].z)
	nova._shade.hide()
	RenderingServer.global_shader_parameter_set("nova_at", at)
	return nova


func _stones(size: Vector3i, at: Vector3, turn := Vector3.ZERO, tint := Color.WHITE) -> Node3D:
	var look := Look.skinned("stone", "stone-" + _place.kit, {"tint": _place.walls * tint})
	return _put(Look.mesh(Masonry.block(size, int(at.x * 3) + size.x, false), look), at, turn)


## A floor hanging in the air.
func _isle(size: Vector3i, at: Vector3) -> void:
	_stones(size, at)
	_put(Look.mesh(Shapes.underside(size.x + 0.9, size.z + 0.9, at.x), Look.skinned("rock", "rock", {
		"tint": _place.stone, "across": 4.0,
	})), at - Vector3(0, 0.44, 0))


func _one_of(kind: String, at: Vector3, yaw: float, look := Vector2.ZERO, open := 0.8, roll := 0.0) -> Node3D:
	var folk := Movers.Folk.new({"kind": kind, "at": [0, 0, 0, 0]})
	for eye in folk._eyes:
		eye.look(open, look.x, look.y)
	return _put(folk, at, Vector3(0, yaw, roll))


func _keeper(at: Vector3, cracks: float, open: float) -> void:
	var body := Guardians.sculpture("keeper", {"fire": Look.ROSE * 0.5, "rough": 0.42, "cracks": cracks, "flash": 0.4})
	var eye := Guardians.Eye.new(1.05, Color("4a2c30"), false)
	eye.position = Guardians.OnTheLine.EYE
	eye.rotation.y = -0.35
	eye.look(open, -0.6, 0)
	body.add_child(eye)
	_put(body, at)


func _builder(at: Vector3, yaw: float, stone: float, size := 1.9, look := Vector2(-0.5, -0.1)) -> void:
	var builder := Guardians.Builder.new()
	builder._figure.rotation.y = yaw
	builder._figure.scale = Vector3.ONE * size
	builder._stone.scale = Vector3.ONE * maxf(0.001, stone)
	builder._halo.shine(0.25 if stone > 0 else 0.0)
	for eye in builder._eyes:
		eye.look(0.7, look.x, look.y)
	_put(builder, at)


func _glow(at: Vector3, tint: Color, size: Vector2, strength: float) -> void:
	var halo := Look.Halo.new(tint, 1, strength)
	_put(halo, at)
	halo.scale = Vector3(size.x, size.y, 1)


func _line(from: float, to: float) -> void:
	var rod := CylinderMesh.new()
	rod.top_radius = 0.035
	rod.bottom_radius = 0.035
	rod.height = to - from
	_put(Look.mesh(rod, Look.glow(Color(Look.EMBER, 0.8), 1.2)), Vector3((from + to) / 2, 0, 0), Vector3(0, 0, PI / 2))


## One of the worlds, seen from outside: as thin as a page.
func _page(world: int, at: Vector3, turn: float, size: Vector2) -> void:
	var page := Node3D.new()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_texture = load("res://art/sky/%s.webp" % PAGE[world])
	paint.albedo_color = Color(1.9, 1.9, 1.9)
	paint.uv1_scale = Vector3(0.72, 1, 1)
	paint.uv1_offset = Vector3(0.14, 0, 0)
	var face := MeshInstance3D.new()
	face.mesh = QuadMesh.new()
	(face.mesh as QuadMesh).size = size
	face.material_override = paint
	face.position.z = 0.13
	page.add_child(face)
	var half := Vector3(size.x / 2 + 0.12, size.y / 2 + 0.12, 0.11)
	var edge := Look.mesh(Shapes.block(), Look.skinned("block", "cut", {"size_half": half, "bevel": 0.03, "own": 1.0}))
	edge.custom_aabb = AABB(-half, half * 2)
	page.add_child(edge)
	_put(page, at, Vector3(0, turn, 0))


## Light through a crack, standing up.
func _crack(at: Vector3, tall: float) -> void:
	_glow(at, Look.GLOW, Vector2(tall * 0.5, tall * 1.5), 0.5)
	_glow(at, Look.EYE, Vector2(0.9, tall * 1.7), 0.9)
	_glow(at, Look.EYE, Vector2(0.5, tall * 1.3), 1.0)


func flat_1() -> void:
	_look(1, Vector3(6, 0.2, 0), 26, 0, 0, 14)
	_line(-12, 6)
	_nova(Vector3(-2.5, 0, 0), 0, {"spark": 1.0})
	_keeper(Vector3(6.2, 0, 0), 3, 0.35)
	_glow(Vector3(12, 0, 2.2), Look.GLOW, Vector2(9, 5), 0.35)


func flat_2() -> void:
	_look(2, Vector3(0, 6, 0), 46)
	_nova(Vector3(-1.2, 0.6, 0), 0, {"spark": 0.8})
	_stones(Vector3i(5, 1, 3), Vector3(-5, -1.6, 0))
	_stones(Vector3i(4, 1, 3), Vector3(4, 2.4, 0))
	_stones(Vector3i(3, 1, 3), Vector3(-3.5, 7.4, 0))
	_stones(Vector3i(4, 1, 3), Vector3(3, 12.4, 0))
	_glow(Vector3(0, 8, -4), Look.EYE, Vector2(5, 26), 0.35)


func flat_3() -> void:
	_look(2, Vector3(0.6, 1.5, 0), 27, 0.12)
	_stones(Vector3i(6, 1, 3), Vector3(-4.5, -1, 0))
	_stones(Vector3i(7, 2, 3), Vector3(5, -0.5, 0))
	_nova(Vector3(-3.4, 1.02, 0), 0.75)
	_one_of("flat", Vector3(2.7, 1.9, 0.3), -0.55, Vector2(-0.6, 0.2), 1.0)
	_one_of("flat", Vector3(4.4, 1.9, -0.3), -0.4, Vector2(-0.6, 0.2), 0.75, 0.05)
	_one_of("king", Vector3(6.0, 1.9, 0.2), -0.45, Vector2(-0.6, 0.1), 0.9)


func deep_1() -> void:
	_look(2, Vector3(0.6, 1.1, 0), 20, 0.10)
	_stones(Vector3i(12, 1, 3), Vector3(0, -1, 0))
	_stones(Vector3i(2, 8, 3), Vector3(6, 3.5, 0))
	_one_of("flat", Vector3(-3.2, 0.9, 0.2), 0.35, Vector2(0.4, 0.1), 0.25, 0.32)
	_one_of("flat", Vector3(-0.9, 0.9, -0.2), 0.1, Vector2(0.3, 0.3), 0.15, -0.22)
	_one_of("king", Vector3(1.5, 0.9, 0.2), -0.3, Vector2(-0.4, 0.2), 0.3, 0.18)


func deep_2() -> void:
	_look(3, Vector3(0.5, 0.3, 0), 13, 0.16)
	_stones(Vector3i(3, 6, 2), Vector3(-2.5, 1, 1.0))
	_stones(Vector3i(6, 1, 6), Vector3(1, -2, -1))
	var nova := _nova(Vector3(0.75, 0.05, -0.2), 0.35)
	nova.rotation.z = -0.36
	nova.position += Vector3(0.1, 0.12, 0)


func deep_3() -> void:
	_look(3, Vector3(1.5, -0.6, 0), 40, 0.42, -0.3, 26, -9)
	_isle(Vector3i(8, 1, 7), Vector3(-5.5, -1, 0))
	_isle(Vector3i(5, 1, 5), Vector3(5.5, 1, -4))
	_isle(Vector3i(4, 1, 4), Vector3(13, -3, 1))
	_isle(Vector3i(3, 1, 3), Vector3(12, 4, -10))
	_stones(Vector3i(1, 5, 7), Vector3(-9, 2, 0))
	_nova(Vector3(-4.6, 1.0, 1), 0.5, {}, {"head": Vector3(-0.35, 0, 0)})


func open_1() -> void:
	_look(3, Vector3(0, 1.2, 0), 24, 0.2)
	_isle(Vector3i(14, 1, 5), Vector3(0, -2, 0))
	var sizes := [0.28, 0.8, 1.5, 0.8, 0.28]
	for i in 5:
		var ball := Look.mesh(Shapes.sphere(48), Look.skinned("ball", "rock", {"tint": Color("d9d2c4"), "across": 5.0, "w": i * 1.3}))
		_put(ball, Vector3((i - 2) * 2.45, 3.3 - absf(i - 2) * 0.35, 0), Vector3.ZERO, sizes[i])
	_one_of("deep", Vector3(-1.5, -0.1, 0.6), 0.2, Vector2(0.1, 0.8), 1.0)
	_one_of("deep", Vector3(1.4, -0.1, 0.3), -0.25, Vector2(-0.1, 0.8), 1.0)


func open_2() -> void:
	_look(4, Vector3(0.1, 0.25, 0), 9.5, 0.08)
	_nova(Vector3(0, 0, 0), 0.12, {"twin": 0.75}, {
		"arm.l": Vector3(-1.15, 0, 0.35), "hand.l": Vector3(-0.35, 0, 0.1), "head": Vector3(-0.1, 0.2, 0.1),
	})


func open_3() -> void:
	_look(4, Vector3(0, 0.6, 0), 24, 0.22)
	_isle(Vector3i(18, 1, 5), Vector3(0, -2, 0))
	for i in 7:
		if i != 3:
			var ghost := Look.mesh(NovaBody.shape(), Look.material(NovaBody.TWIN, {"fade": 1.0 - absf(i - 3) * 0.2}))
			_put(ghost, Vector3((i - 3) * 2.3, 0.02, absf(i - 3) * -0.35), Vector3(0, 0.12 * (3 - i), 0))
	_nova(Vector3(0, 0.02, 0), 0.0, {"twin": 0.5}, {"head": Vector3(0, 0.4, 0)})


func builder_1() -> void:
	_look(4, Vector3(0, 0, 0), 26, 0.06)
	for i in 4:
		_page(i + 1, Vector3(-4.0 + i * 2.7, 0, -i * 1.5 + 2), 0.85, Vector2(4.6, 6.4))


func builder_2() -> void:
	_look(4, Vector3(0.4, 1.2, 0), 29, 0.05)
	_isle(Vector3i(11, 1, 6), Vector3(0, -5, 0))
	_builder(Vector3(1.8, 1.9, 0), -0.7, 0.4)
	_stones(Vector3i(3, 3, 2), Vector3(-3.2, -3, 0.6))
	_stones(Vector3i(2, 2, 2), Vector3(-3.7, -0.5, 0.6))


func builder_3() -> void:
	_look(4, Vector3(0.5, 0.6, 0), 30, 0.12)
	_isle(Vector3i(9, 1, 5), Vector3(-6.5, -2, 0))
	_isle(Vector3i(8, 1, 6), Vector3(8, -2.4, -3))
	_stones(Vector3i(3, 5, 2), Vector3(10.3, 0.6, -3.6))
	_builder(Vector3(6.6, 1.7, -3), -0.95, 0.0, 1.05, Vector2(-0.3, 0))
	_nova(Vector3(-5.8, 0.02, 0.4), 0.95)


func end_1() -> void:
	_look(4, Vector3(0, 2.3, 0), 36, 0.08)
	_isle(Vector3i(17, 1, 6), Vector3(0, -2, 0))
	_builder(Vector3(-3.6, 5.0 - 0.35, 0), 0.95, 0.42, 1.72, Vector2(0.4, -0.3))
	_nova(Vector3(3.0, 0.02, 0.5), -0.95, {}, {"head": Vector3(-0.3, 0, 0)})


func end_2() -> void:
	_look(4, Vector3(0, 0, 0), 24, 0.3)
	var tints := [Look.EMBER, Color("9fc8ff"), Look.MINT, Color("d7b8ff")]
	for i in 4:
		var at := Vector3(-3.7 + i * 2.5, -2.0 + i * 1.35, -i * 0.9)
		_isle(Vector3i(2, 1, 2), at)
		for side: int in [-1, 1]:
			_stones(Vector3i(1, 2, 2), at + Vector3(side * 0.95, 0.9, 0), Vector3(0, 0, side * -0.18))
		_glow(at + Vector3(0, 1.2, 1.0), tints[i], Vector2(3.4, 3.4), 0.7)
		_glow(at + Vector3(0, 1.2, 1.2), Look.EYE, Vector2(0.7, 0.7), 1.0)


func end_3() -> void:
	_look(4, Vector3(0.9, 2.2, 0), 21, 0.05)
	_isle(Vector3i(9, 1, 6), Vector3(0, -2, 0))
	_stones(Vector3i(2, 10, 5), Vector3(3.6, 3.4, -0.6))
	_nova(Vector3(-1.1, 0.02, 0.6), 1.35, {}, {"head": Vector3(-0.55, 0, 0)})


func tear_1() -> void:
	_look(4, Vector3(0.5, 1.6, 0), 28, 0.14)
	_isle(Vector3i(20, 1, 6), Vector3(1, -2, 0))
	for i in 6:
		var lean := 1.32 - i * 0.24
		var base := Vector3(-0.6 + i * 1.75, -1.5, -0.4)
		_stones(Vector3i(1, 6, 4), base + Vector3(sin(lean) * 3.1, cos(lean) * 3.1 + sin(lean) * 0.45, 0), Vector3(0, 0, -lean))
	for i in 14:
		_put(Look.mesh(Shapes.rock(i % 4), Look.skinned("rock", "rock", {"tint": _place.stone, "across": 3.0})),
			Vector3(randf_range(-1, 10), randf_range(1, 7), randf_range(-3, 1.5)), Vector3(i, i * 2, i * 3), randf_range(0.12, 0.42))
	_nova(Vector3(-5.2, 0.02, 0.5), 1.1, {}, {
		"arm.l": Vector3(-1.5, 0, 0.2), "arm.r": Vector3(-1.5, 0, -0.2), "chest": Vector3(0.25, 0, 0),
	})


func tear_2() -> void:
	_look(4, Vector3(0, 0.9, 0), 25, 0.06)
	_isle(Vector3i(18, 1, 6), Vector3(0, -2, 0))
	_one_of("flat", Vector3(-6.2, -0.1, 0.2), 0.5, Vector2(0.4, 0.5), 1.0, 0.1)
	_one_of("flat", Vector3(-4.3, -0.1, -0.2), 0.3, Vector2(0.5, 0.6), 1.0, -0.12)
	_one_of("king", Vector3(-2.4, -0.1, 0.3), 0.6, Vector2(0.4, 0.4), 1.0)
	_nova(Vector3(1.3, 0.02, 0.5), -0.6)
	_one_of("deep", Vector3(4.6, -0.1, 0), -0.5, Vector2(-0.3, 0.6), 0.9)
	for i in 9:
		var at := Vector3(randf_range(-9, 9), randf_range(3.2, 6), randf_range(-5, 1))
		_glow(at, Look.GLOW, Vector2(1.6, 1.6), 0.6)
		_glow(at, Look.EYE, Vector2(0.35, 0.35), 1.0)


func leave_1() -> void:
	_look(4, Vector3(0, 1.8, 0), 25, 0.07)
	_isle(Vector3i(18, 1, 6), Vector3(0, -2, 0))
	_stones(Vector3i(3, 9, 3), Vector3(2.4, 3, -0.4), Vector3(0, 0, 0.012))
	_stones(Vector3i(3, 9, 3), Vector3(5.75, 3, -0.4), Vector3(0, 0, -0.012))
	_crack(Vector3(4.08, 2.6, 1.2), 6.5)
	_nova(Vector3(-3.0, 0.02, 0.5), 0.9)


func leave_2() -> void:
	_look(1, Vector3(0, 0, 0), 30)
	_line(-20, 20)
	_nova(Vector3(-5, 0, 0), 0, {"spark": 1.0})
	_crack(Vector3(5.5, 0, 0), 7)
