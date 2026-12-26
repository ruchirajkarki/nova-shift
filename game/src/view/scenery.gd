class_name Scenery
extends Node3D
## A real place round the room: its floor, its walls, what stands and grows there, and the sky.
## It was lit once, in Blender (tools/places), and never changes. What would stand between the
## room and the camera is left out.

const FROM := "res://art/places/"
## The hour of a place, where it isn't bright day: the light in the shadow of the room, the sky, the water.
const HOURS := {
	"court-evening": {
		"shaded_light": Color(0.10, 0.09, 0.14),
		"top": Color("39477f"), "low": Color("e79a6c"), "cloud": Color("f0a889"),
		"deep": Color("16303a"),
	},
}
## What stands further than this towards the camera, seen from the room's middle, is in the
## way, unless it is so low that it hides none of the room.
const NEAR := 8.0
## The same for a whole side of a place, whose near end is much nearer than its middle.
const NEAR_SIDE := 4.0
const LOW := 5.0
const ROOM := 9.5
## How much more than the picture is kept standing, so that not every little move is a new look.
const SPARE := 3.0


## One shape, at every spot where it stands.
class Stand:
	var spots: PackedVector3Array = []
	var all := MultiMesh.new()
	var here := -1
	var tall := 0.0
	var middle := Vector3.ZERO
	var reach := 0.0
	var close := NEAR

	## Puts it wherever it is in the picture and not in the way of somebody looking from `back`.
	func show_from(back: Vector3, sides: Array[Plane]) -> void:
		var level := Vector2(back.x, back.z).normalized()
		# Something low hides only what is right behind it, unless one looks along the floor.
		var clear := ROOM + tall * sqrt(1 - back.y * back.y) / back.y if tall < LOW and back.y > 0.3 else INF
		var bits := 0
		for i in spots.size():
			var near := Vector2(spots[i].x, spots[i].z).dot(level)
			if (near < close or near > clear) and _is_seen(spots[i] + middle, sides):
				bits |= 1 << i
		if bits == here:
			return
		here = bits
		var many := 0
		for i in spots.size():
			if bits & (1 << i):
				all.set_instance_transform(many, Transform3D(Basis(), spots[i]))
				many += 1
		all.visible_instance_count = many

	func _is_seen(at: Vector3, sides: Array[Plane]) -> bool:
		for side in sides:
			if side.distance_to(at) > reach:
				return false
		return true


var _name: String
var _stands: Array[Stand] = []
var _floor: ShaderMaterial
var _sky: MeshInstance3D
## Where the camera was when what is in the way was last looked at.
var _from := Transform3D(Basis(), Vector3.INF)


func _init(name_: String) -> void:
	_name = name_
	var shapes: Node = (load(FROM + _name + ".glb") as PackedScene).instantiate()
	var known := {}
	for shape: MeshInstance3D in shapes.get_children():
		if not known.has(shape.mesh):
			known[shape.mesh] = _add(shape.mesh, shape.name.get_slice("-", 0))
		(known[shape.mesh] as Stand).spots.append(shape.position)
	shapes.free()
	for stand in _stands:
		stand.all.instance_count = stand.spots.size()
	var hour: Dictionary = HOURS.get(_name, {})
	_sky = Look.mesh(Shapes.sphere(24), Look.material(Look.shader("place_sky"), hour))
	if hour:
		_floor.set_shader_parameter("shaded_light", hour.shaded_light)
	(_sky.material_override as ShaderMaterial).render_priority = Material.RENDER_PRIORITY_MAX
	_sky.scale = Vector3.ONE * 400
	add_child(_sky)


## What the place wears, at this hour. The stuff itself is the same at any.
func _picture(what: String) -> Texture2D:
	if what == "tile":
		return load("%s%s-tile.webp" % [FROM, _name.get_slice("-", 0)])
	return load("%s%s-%s.webp" % [FROM, _name, what])


## The first part of a shape's name says what it wears.
func _add(mesh: Mesh, wears: String) -> Stand:
	var look: ShaderMaterial
	var close := NEAR
	match wears:
		"floor", "ground":
			look = Look.material(Look.shader("place_" + wears), {
				"tile": _picture("tile"), "light": _picture("light"),
			})
			# After whatever stands on it, so that nothing is worked out twice.
			look.render_priority = 1
			if wears == "floor":
				_floor = look
		"water", "points":
			look = Look.material(Look.shader("place_" + wears), HOURS.get(_name, {}) if wears == "water" else {})
		_:
			look = Look.material(Look.shader("place_lit"), {"picture": _picture(wears)})
			if wears == "sides":
				close = NEAR_SIDE
	var stand := Stand.new()
	stand.all.transform_format = MultiMesh.TRANSFORM_3D
	stand.all.mesh = mesh
	var box := mesh.get_aabb()
	stand.tall = box.end.y
	stand.close = close
	stand.middle = box.get_center()
	stand.reach = box.size.length() / 2 + SPARE
	_stands.append(stand)
	var node := MultiMeshInstance3D.new()
	node.multimesh = stand.all
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return stand


func update(spark: float, camera: Camera3D) -> void:
	_sky.global_position = camera.global_position
	# Looking down, all of the picture is ground. Even hidden behind it, a sky costs a lot.
	_sky.visible = camera.global_basis.z.y < sin(deg_to_rad(camera.fov / 2 + 1))
	RenderingServer.global_shader_parameter_set("dim", 1 - spark * 0.45)
	var from := camera.global_transform
	if from.origin.distance_to(_from.origin) < 1 and from.basis.z.dot(_from.basis.z) > 0.9996:
		return
	_from = from
	var sides: Array[Plane] = []
	for side in camera.get_frustum():
		sides.append(Plane(side.normal, side.d - side.normal.dot(global_position)))
	for stand in _stands:
		stand.show_from(from.basis.z, sides)


## The shadows a room throws on the floor it stands on.
func stand(shades: Shades) -> void:
	_floor.set_shader_parameter("shade", shades.get_texture())
	_floor.set_shader_parameter("shaded", shades.part)
