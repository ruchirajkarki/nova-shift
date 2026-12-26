class_name KingFigure
extends Thing
## The Folded King in bronze: three pleated collars round one eye. He lifts his gaze and
## narrows his eye as the count runs out. When he is nearly beaten the collars fold back and
## leave a slit as high as a line.

const FIGURE := preload("res://art/real/king.glb")
const MIDDLE := Vector3(15.1, 7, 0)

var _fans: Array[MeshInstance3D] = []
var _looks: Array[ShaderMaterial] = []
var _eye_look := Look.real("eye", {
	"iris": Color("b0642a"), "lid": Color("4a2c18"),
	"wide": 0.74, "pupil": 0.36, "slit": 1.0, "glint": 0.991,
})
var _eye := Look.mesh(Shapes.sphere(48), _eye_look)
var _dark := Look.mesh(Shapes.sphere(24), Look.glow(Color("050303")))
var _halo := Look.Halo.new(Look.AMBER, 7, 0.0)
var _over := 1.0
var _open := 0.9
var _part := 0.0
var _hurt := 0.0
var _gaze := Vector2.ZERO


func _init() -> void:
	var all := FIGURE.instantiate()
	for i in 3:
		var fan := all.find_child("fan%d" % i, true, false) as MeshInstance3D
		fan.get_parent().remove_child(fan)
		var look := Look.skinned("metal", "king")
		fan.owner = null
		fan.material_override = look
		fan.custom_aabb = AABB(Vector3.ONE * -8, Vector3.ONE * 16)
		_looks.append(look)
		_fans.append(fan)
		add_child(fan)
	all.free()
	_eye.scale = Vector3.ONE * 1.16
	_dark.scale = Vector3(1.32, 1.32, 0.3)
	for node: Node3D in [_dark, _eye, _halo]:
		add_child(node)
	position = MIDDLE


func update(show: Show, dt: float) -> void:
	var state := show.state
	var left := Rules.until_tide(show.room, state)
	var last := state.stage == show.room.stages.size() - 1
	var body := 1 - show.spark if not last else 1.0
	_over = Look.ease_to(_over, -state.fall, 7, dt)
	_hurt = Look.ease_to(_hurt, 0.0, 1.6, dt)
	if show.shake > 1.2:
		_hurt = 1.0
	_part = Look.ease_to(_part, 0.62 if last else 0.0, 1.8, dt)
	# He shuts his eye for the moment in which he turns the room over.
	var goal := 0.12 if left == 1 else (0.62 if left == 2 else 0.95)
	if show.won > 0:
		goal = 0.0
	_open = Look.ease_to(_open, goal, 9, dt)
	var eye_at := Vector3(0, 0, 1.55)
	if last:
		# Out of the way of the line, watching what comes along it.
		eye_at = Vector3(-0.1, 3.1, 1.9)
	_eye.position = _eye.position.lerp(eye_at, 1 - exp(-2.2 * dt)) if _eye.position != Vector3.ZERO else eye_at
	_dark.position = Vector3(0, 0, 0.95)
	_dark.visible = not last
	var to := show.at - position - _eye.position
	_gaze = _gaze.lerp(Vector2(clampf(to.x / 9, -1, 1), clampf(to.y * signf(_over) / 7, -1, 1)), 1 - exp(-6 * dt))
	_eye.rotation = Vector3(0, -0.25, (1 - _over) * PI / 2)
	_eye_look.set_shader_parameter("look", _gaze)
	_eye_look.set_shader_parameter("open", _open)
	var breath := sin(show.time * 0.9)
	for i in 3:
		var fan := _fans[i]
		var tight := (0.05 if left == 1 else 0.0) + _hurt * 0.08 * sin(show.time * 40 + i)
		fan.position.z = 1.2 + breath * 0.03 * (i + 1) + show.won * -0.4
		fan.scale = Vector3(1, 1 - tight * 0.4, 1 + tight * 2 + breath * 0.02 * i)
		_looks[i].set_shader_parameter("part", _part * (1 + i * 0.16) + show.won * 0.5)
		_looks[i].set_shader_parameter("flash", _hurt * 1.5)
	_halo.position = _eye.position + Vector3(0, 0, 0.6)
	_halo.shine(0.10 * body + (0.16 if left == 1 else 0.0))
