class_name Omens
extends Thing
## What is about to happen, shown before it does: where he lands when down turns over, and
## which steps would get him caught. Nothing in this game may hit a player unseen.

const DOTS := 24
const WAYS := [Rules.RIGHT, Rules.LEFT, Rules.FAR, Rules.NEAR, Rules.WAIT, Rules.ANA, Rules.KATA]

var _dots: Array[Look.Halo] = []
var _frame_look := Look.material(Look.FRAME_SHADER, {"tint": Color(Look.CHALK, 0), "dashes": 1.0, "thick": 0.05})
## Where each of him comes down. There are three of him in an open room.
var _frames: Array[MeshInstance3D] = []
var _marks: Array[MeshInstance3D] = []
var _mark_look := Look.glow(Look.ROSE, 1.2)
var _bad := Look.Halo.new(Look.ROSE, 3.4, 0.0)
var _state: State
var _lands := Rules.NOWHERE
var _left := 0
var _risks := PackedInt32Array()


func _init() -> void:
	for i in DOTS:
		var dot := Look.Halo.new(Look.CHALK, 0.34, 0.0)
		_dots.append(dot)
		add_child(dot)
	for i in 3:
		var frame := Look.mesh(Shapes.frame(), _frame_look)
		_frames.append(frame)
		add_child(frame)
	add_child(_bad)
	var arrow := PrismMesh.new()
	arrow.size = Vector3(0.62, 0.5, 0.12)
	for i in WAYS.size():
		var mark := Look.mesh(arrow, _mark_look)
		_marks.append(mark)
		add_child(mark)


func _look_ahead(show: Show) -> void:
	_state = show.state
	var on := not show.state.won and show.lost <= 0
	_left = Rules.until_tide(show.room, _state) if on and show.state.dim > 1 else 0
	_lands = Rules.thrown_to(show.room, _state) if _left else Rules.NOWHERE
	_risks = Rules.risks(show.room, _state) if on else PackedInt32Array()


func update(show: Show, _dt: float) -> void:
	if _state != show.state:
		_look_ahead(show)
	_fall_line(show)
	_warn(show)


func _fall_line(show: Show) -> void:
	var on := _left > 0 and show.lost <= 0 and not show.peek
	var three := show.in_rows() and show.state.dim == 4 and not show.state.thin
	for i in 3:
		_frames[i].visible = on and _lands != Rules.NOWHERE and (i == 0 or three)
	var lift := show.rise(show.layer)
	var safe := _lands != Rules.NOWHERE
	var tint: Color = Look.CHALK if safe else Look.ROSE
	# The nearer it is, the plainer.
	var strength := clampf(1.15 - _left * 0.16, 0.3, 1.0)
	var way := -show.state.fall
	var from := show.at.y + way * 1.7
	var to := _lands.y - way * 1.5 if safe else (show.room.size.y + 0.5 if way > 0 else -1.5)
	var long := (to - from) * way
	for i in DOTS:
		var dot := _dots[i]
		var along := i * 0.62 + fmod(show.time * 0.9, 0.62)
		if not on or along > long:
			dot.shine(0)
			continue
		dot.position = Vector3(show.at.x, from + way * along, show.at.z) + lift
		if dot.tint.r != tint.r:
			dot.tint = Color(tint, -1)
		dot.shine(strength * (0.75 if safe else 0.95))
	_bad.position = Vector3(show.at.x, to, show.at.z) + lift
	_bad.shine((0.45 + 0.25 * sin(show.time * 6)) * strength if on and not safe else 0.0)
	if _frames[0].visible:
		var half := Vector3(1.46, 1.46, 0.3)
		for i in 3:
			_frames[i].position = Vector3(_lands.x, _lands.y, _lands.z) + show.rise(_lands.w + [0, 1, -1][i])
			_frames[i].custom_aabb = AABB(-half, half * 2)
		_frame_look.set_shader_parameter("size_half", half)
		_frame_look.set_shader_parameter("tint", Color(tint, strength * 0.7))


## A red arrow for each step that ends badly, and one overhead for standing still.
func _warn(show: Show) -> void:
	var beat := 0.75 + 0.25 * sin(show.time * 7)
	_mark_look.set_shader_parameter("tint", Color(Look.ROSE, beat))
	var angle := show.angle()
	var on := show.lost <= 0 and not show.peek
	for i in WAYS.size():
		var mark := _marks[i]
		var what: int = WAYS[i]
		mark.visible = on and _risks.has(what) and (i < 5 or show.in_rows())
		if not mark.visible:
			continue
		if i == 4:
			mark.basis = Basis(Vector3.UP, angle) * Basis(Vector3.BACK, PI)
			mark.position = show.spot() + Vector3(0, 2.05 if show.dim() > 1 else 1.3, 0)
			continue
		if i > 4:
			# To the next row, on the side he isn't walking to.
			var by := (show.rise(1) - show.rise(0)) * (0.42 if i == 5 else -0.42)
			mark.position = show.spot() + by + Vector3(-1.5, 0.4, 0)
			mark.basis = Basis(Vector3.BACK, 0.0 if i == 5 else PI)
			continue
		var turn: float = angle + [0.0, PI, PI / 2, -PI / 2][i]
		var out := Vector3(cos(turn), 0, -sin(turn))
		mark.position = show.spot() + out * 2.15
		if show.dim() >= 3:
			mark.position.y -= 1.2
			mark.basis = Basis(Vector3.UP, turn - PI / 2) * Basis(Vector3.RIGHT, -PI / 2)
		else:
			mark.basis = Basis(Vector3.UP, angle) * Basis(Vector3.BACK, -PI / 2 if i == 0 else PI / 2)
