class_name NovaFigure
extends NovaBody
## Nova as a living thing: a little ember salamander on two legs. Nothing here is a recorded
## movement. Every bone is set from how he is moving, so he can stop and turn in any step.

const EYES := [Vector3(-0.325, 0.475, 0.475), Vector3(0.325, 0.475, 0.475)]
const EYE := 0.215

var _bones: Skeleton3D
var _of := {}
var _rest := {}
var _skin := Look.skinned("skin", "nova")
var _balls: Array[ShaderMaterial] = []
var _others: Array[Other] = []
var _pace := 0.0
var _phase := 0.0
var _was := Vector3.ZERO
var _fast := Vector3.ZERO
## The soft parts hang behind: where they are bent to, and how fast that changes.
var _bend := Vector2.ZERO
var _bend_by := Vector2.ZERO
var _glance := Vector2.ZERO
var _glance_to := Vector2.ZERO
var _glance_in := 1.0


func _init() -> void:
	super()
	var all := FIGURE.instantiate()
	_bones = all.find_children("*", "Skeleton3D", true, false)[0]
	var mesh: MeshInstance3D = all.find_children("*", "MeshInstance3D", true, false)[0]
	mesh.material_override = _skin
	mesh.custom_aabb = AABB(Vector3.ONE * -2, Vector3.ONE * 4)
	_figure.add_child(all)
	for i in _bones.get_bone_count():
		var name_ := _bones.get_bone_name(i).replace("_", ".")
		_of[name_] = i
		_rest[name_] = _bones.get_bone_rest(i)
	var head := BoneAttachment3D.new()
	head.bone_name = _bones.get_bone_name(_of["head"])
	_bones.add_child(head)
	for i in 2:
		_others.append(Other.new(mesh, _bones))
	var joint := _bones.get_bone_global_rest(_of["head"]).origin
	for at: Vector3 in EYES:
		var look := Look.real("eye")
		var ball := Look.mesh(Shapes.sphere(24), look)
		ball.scale = Vector3.ONE * EYE
		ball.position = at - joint
		ball.rotation.y = signf(at.x) * 0.3
		_balls.append(look)
		head.add_child(ball)


## In an open room there are three of him, one in each layer he fills, all doing the same. The
## other two borrow his bones, so they cost nothing but their own points.
class Other:
	var body: MeshInstance3D
	var look := Look.material(preload("res://shaders/other.gdshader"))
	var halo := Look.Halo.new(Look.EMBER, 3.4, 0.0)
	var here := 0.0

	func _init(from: MeshInstance3D, bones: Skeleton3D) -> void:
		body = Look.mesh(from.mesh, look)
		body.skin = from.skin
		body.custom_aabb = from.custom_aabb
		body.top_level = true
		bones.add_child(body)
		body.skeleton = NodePath("..")
		halo.top_level = true
		bones.add_child(halo)


func _show_others(show: Show, dt: float) -> void:
	for i in 2:
		var o := _others[i]
		var side := 1 if i else -1
		var on := show.in_rows() and show.dim() == 4 and not show.state.thin and show.lost <= 0
		o.here = Look.ease_to(o.here, 1.0 if on else 0.0, 7, dt)
		var by := show.rise(show.layer + side) - show.rise(show.layer)
		var bad := show.bump if show.bumped.has(show.state.at.w + side) else 0.0
		o.body.visible = o.here > 0.03 and show.open > 0.05
		o.halo.visible = o.body.visible
		if not o.body.visible:
			continue
		var from := _bones.global_transform
		from.origin += by + Vector3(sin(bad * 34) * bad * 0.14, 0, 0)
		o.body.global_transform = from
		o.look.set_shader_parameter("fade", o.here * show.open)
		o.look.set_shader_parameter("bad", bad)
		o.halo.global_position = global_position + by + Vector3(0, -0.5, 0)
		o.halo.shine(o.here * show.open * (0.2 + bad * 0.5))


func _turn(bone: String, x: float, y := 0.0, z := 0.0) -> void:
	_bones.set_bone_pose_rotation(_of[bone], Quaternion.from_euler(Vector3(x, y, z)))


func update(show: Show, dt: float, camera: Camera3D) -> void:
	super(show, dt, camera)
	RenderingServer.global_shader_parameter_set("nova_shade", (1 - show.spark) * show.form)
	if show.by_rows():
		_show_others(show, dt)
	if not _figure.visible or dt <= 0:
		return
	_figure.position.y = (show.form * (1 - show.spark) - 1) * 0.4
	_skin.set_shader_parameter("fire", 1.0 + show.won * 1.5 + show.hush * -0.6)

	var went := show.at - _was
	_was = show.at
	if went.length() > 3:
		went = Vector3.ZERO
	var along := Vector2(went.x, went.z).length()
	var fast := went / dt
	var push := (fast - _fast) * 0.02
	_fast = _fast.lerp(fast, 1 - exp(-14 * dt))
	_pace = Look.ease_to(_pace, clampf(along / dt / 5.6, 0, 1.25), 11, dt)
	_phase += along * 2.15
	var up := _fast.y * show.upright
	var air := clampf(absf(up) / 9 - 0.12, 0, 1)
	_soft(dt, push.length() * 0.8 + _pace * 0.35, up * 0.05)

	var t := show.time
	var walk := _pace * (1 - air)
	var swing := sin(_phase) * walk
	var lift := absf(cos(_phase)) * walk
	var breath := sin(t * 2.1)
	var rest := clampf((show.since_move - 9) / 0.6, 0, 1)
	var hips: Transform3D = _rest["hips"]
	_bones.set_bone_pose_position(_of["hips"], hips.origin + Vector3(0, lift * 0.075 - walk * 0.045 - rest * 0.05, 0))
	_turn("hips", walk * 0.10 - air * 0.12, swing * 0.16, sin(_phase) * walk * 0.05)
	_turn("chest", walk * 0.06 + breath * 0.012 + rest * 0.08, swing * -0.26, 0)
	var chest := 1 + breath * 0.016
	_bones.set_bone_pose_scale(_of["chest"], Vector3(chest, 1, chest))
	_bones.set_bone_pose_scale(_of["head"], Vector3(1 / chest, 1, 1 / chest))
	for side: int in [1, -1]:
		var end := ".l" if side > 0 else ".r"
		var leg := swing * side
		var knee := maxf(0, sin(_phase + side * PI / 2 + PI / 2 * side)) * walk
		_turn("leg" + end, -leg * 0.78 + air * (0.5 if side > 0 else -0.35), 0, side * air * 0.12)
		_turn("foot" + end, leg * 0.45 + knee * 0.5 + air * 0.4)
		_turn("arm" + end, leg * 0.7 - air * 1.1 + breath * 0.02, 0, side * (0.06 + air * 1.0 + rest * -0.05))
		_turn("hand" + end, -0.12 - walk * 0.35 - air * 0.3, 0, side * 0.05)
		_turn("gill" + end, _bend.x * 0.8 + sin(t * 1.7 + side) * 0.05, side * _bend.x * -0.5, side * (_bend.y - air * 0.3))
		_turn("crest" + end, _bend.x * -0.7 - _bend.y * 0.3, 0, side * (_bend.y * 0.5 + sin(t * 1.3 + side) * 0.02))
	_turn("crest", _bend.x * -0.8 - _bend.y * 0.3)
	_turn("tail", 0.1 + _bend.x * 0.4 + _bend.y * 0.5, sin(_phase - 0.6) * walk * 0.3 + sin(t * 1.1) * 0.12)
	_turn("tail.2", _bend.x * 0.4 + _bend.y * 0.4, sin(_phase - 1.3) * walk * 0.35 + sin(t * 1.1 - 0.8) * 0.18)
	_turn("tail.3", _bend.x * 0.3, sin(_phase - 2.0) * walk * 0.4 + sin(t * 1.1 - 1.6) * 0.25)
	_look_about(show, dt, swing, breath, rest)


## A spring for the crests, the gills and the tail.
func _soft(dt: float, back: float, drop: float) -> void:
	var goal := Vector2(clampf(back, 0, 0.7), clampf(drop, -0.7, 0.7))
	_bend_by += ((goal - _bend) * 130 - _bend_by * 9) * dt
	_bend += _bend_by * dt


func _look_about(show: Show, dt: float, swing: float, breath: float, rest: float) -> void:
	_glance_in -= dt
	if _glance_in < 0:
		_glance_in = randf_range(0.7, 2.8)
		_glance_to = Vector2(randf_range(-0.7, 0.7), randf_range(-0.35, 0.4)) if randf() < 0.6 else Vector2.ZERO
	_glance = _glance.lerp(_glance_to * (1 - minf(_pace, 1)), 1 - exp(-7 * dt))
	_turn("head", -0.05 - _pace * 0.06 - _glance.y * 0.22 + rest * 0.12, swing * 0.12 + _glance.x * 0.35, breath * 0.015 + _glance.x * 0.06)
	var lid := 0.03 if _blink < 0 else 0.93 - rest * 0.25
	for look in _balls:
		look.set_shader_parameter("look", _glance)
		look.set_shader_parameter("open", lid)
