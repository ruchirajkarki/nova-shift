class_name Space
extends Node3D
## What the rooms float in, drifting dust, and in the wide worlds pieces of rock adrift. The
## Line and the Flat stand in front of one picture, the Deep and the Open in the middle of one.

const ROCKS := 26
## Across the picture behind a page.
const BACK := 70.0
const PICTURE := {
	1: preload("res://art/real/gorge.webp"), 2: preload("res://art/real/canyon.webp"),
	3: preload("res://art/real/deep.webp"), 4: preload("res://art/real/open.webp"),
}

var _look: ShaderMaterial
var _back: MeshInstance3D
var _dust_look := Look.material(preload("res://shaders/dust.gdshader"))
var _rocks: MultiMeshInstance3D
var _drift := 0.0
var _middle := Vector3.ZERO
var _round := false


func _init(room: Room, many: int) -> void:
	var size := room.size
	_middle = Vector3(size.x, size.y, size.z) / 2
	_round = room.world > 2
	_look = Look.material(
		preload("res://shaders/round.gdshader") if _round else preload("res://shaders/far.gdshader"),
		{"picture": PICTURE[room.world]}
	)
	if Look.spot:
		_stand_in(Look.spot)
		return
	if _round:
		_look.render_priority = Material.RENDER_PRIORITY_MAX
		_back = Look.mesh(Shapes.sphere(64), _look)
		_back.scale = Vector3.ONE * 400
		_add_rocks(Look.place(room.world))
	else:
		_back = Look.mesh(Shapes.quad(), _look)
		_back.sorting_offset = -10
		_back.scale = Vector3(BACK, BACK, 1)
		_back.position = Vector3(_middle.x, _middle.y - 1, -16)
	add_child(_back)
	_add_dust(many, size)


func _add_dust(many: int, size: Vector4i) -> void:
	var all := MultiMesh.new()
	all.transform_format = MultiMesh.TRANSFORM_3D
	all.use_custom_data = true
	all.mesh = Shapes.quad()
	all.instance_count = many
	for i in many:
		var p := Vector3(
			randf_range(-0.5, 0.5) * (size.x + 16) + size.x / 2.0,
			randf_range(-9, 9) + size.y / 2.0,
			randf_range(-9, 9) + size.z / 2.0
		)
		all.set_instance_transform(i, Transform3D(Basis(), p))
		all.set_instance_custom_data(i, Color(randf(), 0, 0, 0))
	var dust := MultiMeshInstance3D.new()
	dust.multimesh = all
	dust.material_override = _dust_look
	dust.custom_aabb = AABB(Vector3.ONE * -500, Vector3.ONE * 1000)
	add_child(dust)


func _add_rocks(place: Look.Place) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 11
	var all := MultiMesh.new()
	all.transform_format = MultiMesh.TRANSFORM_3D
	all.mesh = Shapes.rock(2)
	all.instance_count = ROCKS
	for i in ROCKS:
		var a := i * 2.39996
		var r := 34 + i * 3.6
		var size := random.randf_range(0.7, 2.8) * (1 + i * 0.05)
		var turn := Basis.from_euler(Vector3(random.randf(), random.randf(), random.randf()) * TAU)
		all.set_instance_transform(i, Transform3D(
			turn.scaled(Vector3.ONE * size), Vector3(cos(a) * r, random.randf_range(-36, 6), sin(a) * r)
		))
	_rocks = MultiMeshInstance3D.new()
	_rocks.multimesh = all
	_rocks.material_override = Look.skinned("rock", "rock", {
		"tint": place.stone, "air": place.air, "haze": 0.5, "across": 6.0,
	})
	_rocks.position = _middle
	add_child(_rocks)


func update(show: Show, dt: float, camera: Rig) -> void:
	_drift += dt * (1 - show.hush)
	_dust_look.set_shader_parameter("drift", _drift)
	_dust_look.set_shader_parameter("falling", show.upright)
	_look.set_shader_parameter("dim", 1 - show.spark * 0.45)
	if not _round:
		_back.position.x = lerpf(camera.position.x, _middle.x, 0.9)
		return
	_back.position = camera.position
	if Look.spot:
		return
	_rocks.visible = show.dim() >= 3
	if camera.span:
		# Too big a place to stand still in: what is far goes along.
		_rocks.position.x = show.at.x
	_rocks.rotation.y = _drift * 0.004


## A real place all round the room, from its picture and its shape.
func _stand_in(spot: String) -> void:
	_round = true
	_back = MeshInstance3D.new()
	add_child(_back)
	var from := Look.places + "out/%s/" % spot
	var points := FileAccess.get_file_as_bytes(from + "points.f32").to_float32_array()
	const N := 480
	const K := 270
	var at := PackedVector3Array()
	var uv := PackedVector2Array()
	var index := PackedInt32Array()
	for j in K:
		for i in N:
			var p := (j * N + i) * 3
			at.append(Vector3(points[p], points[p + 1], points[p + 2]))
			uv.append(Vector2((i + 0.5) / N, (j + 0.5) / K))
			if i < N - 1 and j < K - 1:
				var q := j * N + i
				index.append_array([q, q + N, q + 1, q + 1, q + N, q + N + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = at
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = index
	var normals := PackedVector3Array()
	normals.resize(at.size())
	normals.fill(Vector3.UP)
	arrays[Mesh.ARRAY_NORMAL] = normals
	var ground := ArrayMesh.new()
	ground.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var of: Dictionary = Look.spots[spot]
	var node := Look.mesh(ground, Look.placed("ground", {
		"plate": Look.photo(from + "plate.png"), "gain": of.gain, "shade": Vector3(of.shade[0], of.shade[1], of.shade[2]),
	}))
	node.custom_aabb = AABB(Vector3.ONE * -500, Vector3.ONE * 1000)
	add_child(node)
	var lamp := DirectionalLight3D.new()
	var d := Vector3(of.sun[0], of.sun[1], of.sun[2]).normalized()
	lamp.basis = Basis.looking_at(-d)
	lamp.light_color = Color(of.light[0], of.light[1], of.light[2]).linear_to_srgb()
	lamp.light_energy = of.power / PI
	lamp.shadow_enabled = true
	lamp.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	lamp.directional_shadow_max_distance = 75
	lamp.shadow_blur = of.get("blur", 1.0)
	lamp.shadow_bias = 0.04
	lamp.shadow_normal_bias = 1.0
	add_child(lamp)
