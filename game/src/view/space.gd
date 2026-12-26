class_name Space
extends Node3D
## What is round a room, and drifting dust. A room stands in a real place, or it floats: the
## Line and the Flat in front of one picture, the Deep and the Open in the middle of one with
## pieces of rock adrift.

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
var _scenery: Scenery


func _init(room: Room, place: Look.Place, many: int) -> void:
	var size := room.size
	_middle = Vector3(size.x, size.y, size.z) / 2
	_add_dust(many, size)
	if place.scenery:
		_scenery = Scenery.new(place.scenery)
		_scenery.position = Vector3(size.x - 1, 0, size.z - 1) / 2
		add_child(_scenery)
		return
	_round = room.world > 2
	_look = Look.material(
		preload("res://shaders/round.gdshader") if _round else preload("res://shaders/far.gdshader"),
		{"picture": place.picture if place.picture else PICTURE[room.world], "wide": place.wide}
	)
	if _round:
		_look.render_priority = Material.RENDER_PRIORITY_MAX
		_back = Look.mesh(Shapes.sphere(64), _look)
		_back.scale = Vector3.ONE * 400
		_add_rocks(place)
	else:
		_back = Look.mesh(Shapes.quad(), _look)
		_back.sorting_offset = -10
		_back.scale = Vector3(BACK, BACK, 1)
		_back.position = Vector3(_middle.x, _middle.y - 1, -16)
	add_child(_back)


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
	if _scenery:
		_scenery.update(show, camera)
		return
	_look.set_shader_parameter("dim", 1 - show.spark * 0.45)
	if not _round:
		_back.position.x = lerpf(camera.position.x, _middle.x, 0.9)
		return
	_back.position = camera.position
	_rocks.visible = show.dim() >= 3
	if camera.span:
		# Too big a place to stand still in: what is far goes along.
		_rocks.position.x = show.at.x
	_rocks.rotation.y = _drift * 0.004


## The shadows of the room, for what it stands on.
func stand(shades: Shades) -> void:
	if _scenery and shades:
		_scenery.stand(shades)
