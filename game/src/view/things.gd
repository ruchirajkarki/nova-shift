class_name Things
extends RefCounted
## The way out, the keys, the lights on the Line, the balls of the Open, and the guides.


class Goal extends Thing:
	var _gem_look := Look.real("gem", {"tint": Look.MINT})
	var _gem := Look.mesh(Shapes.crystal(), _gem_look)
	var _halo := Look.Halo.new(Look.MINT, 4.4, 0.4)
	var _at: Vector4i
	var _here := 0.0
	var _hidden := false

	func _init(stage: Room.Stage, hidden: bool) -> void:
		_at = stage.goal
		_hidden = hidden
		add_child(_gem)
		add_child(_halo)
		position = Vector3(_at.x, _at.y, _at.z)

	func update(show: Show, dt: float) -> void:
		var won := show.state.won
		# Out of this slice it is only a mark: he can see where, not reach it.
		_here = Look.ease_to(_here, 0.0 if won else (1.0 if show.in_slice(_at) else 0.16), 8, dt)
		visible = _here > 0.015 and not _hidden
		var lamp := 0.0 if _hidden or show.dim() == 1 else maxf(0, _here - 0.16)
		var on := show.rise(_at.w)
		RenderingServer.global_shader_parameter_set("goal_at", Vector4(_at.x, _at.y + on.y, _at.z + on.z, lamp))
		if not visible:
			return
		position = Vector3(_at.x, _at.y, _at.z) + show.rise(_at.w)
		var t := show.time
		_gem.basis = Basis.from_euler(Vector3(0.12, show.angle() + t * 0.5, 0.1))
		_gem.position.y = sin(t * 1.3) * 0.12 * (1 - show.spark)
		scale = Vector3.ONE * (1 + show.won * 2.4 if won else 1.0)
		_gem_look.set_shader_parameter("fade", _here)
		_halo.shine(_here * (0.36 + 0.06 * sin(t * 1.8)))


class Keys extends Thing:
	var _keys: Array[Room.Token] = []
	var _bodies: Array[Node3D] = []
	var _looks: Array[ShaderMaterial] = []
	var _halos: Array[Look.Halo] = []
	var _got := PackedFloat32Array()
	var _here := PackedFloat32Array()
	var _up := PackedVector3Array()
	## Whatever he brought along is his from the first picture on.
	var _met := false

	func _init(stage: Room.Stage) -> void:
		_keys = stage.keys
		for key in _keys:
			var body := Node3D.new()
			var metal := Look.real("plain", {"tint": Color("f2b04c"), "rough": 0.24, "fire": Color("4a2405")})
			if stage.free:
				# Out here they open nothing. They are only lights.
				var gem := Look.mesh(Shapes.shard(_bodies.size()), metal)
				gem.scale = Vector3.ONE * 0.6
				body.add_child(gem)
			else:
				_cut_key(body, metal)
			var p := key.at(0)
			body.position = Vector3(p.x, p.y, p.z)
			add_child(body)
			var halo := Look.Halo.new(Look.AMBER, 2.6, 0.4)
			add_child(halo)
			_bodies.append(body)
			_looks.append(metal)
			_halos.append(halo)
			_got.append(0)
			_here.append(1)
			_up.append(Vector3.ZERO)

	func _cut_key(body: Node3D, metal: ShaderMaterial) -> void:
		var bow := Look.mesh(Shapes.torus(0.24, 0.07, 28), metal)
		bow.rotation.x = PI / 2
		bow.position.y = 0.34
		body.add_child(bow)
		var rod := CylinderMesh.new()
		rod.top_radius = 0.055
		rod.bottom_radius = 0.055
		rod.height = 0.72
		rod.radial_segments = 10
		var stem := Look.mesh(rod, metal)
		stem.position.y = -0.22
		body.add_child(stem)
		for tooth: Vector2 in [Vector2(-0.5, 0.24), Vector2(-0.33, 0.17)]:
			var shape := BoxMesh.new()
			shape.size = Vector3(tooth.y, 0.09, 0.09)
			var node := Look.mesh(shape, metal)
			node.position = Vector3(tooth.y / 2, tooth.x, 0)
			body.add_child(node)

	func update(show: Show, dt: float) -> void:
		for i in _keys.size():
			var p := _keys[i].at(show.state.beat)
			var has := 1.0 if show.state.keys & (1 << i) else 0.0
			if show.is_far(p) or (_met and has and _got[i] > 0.999):
				_bodies[i].hide()
				_halos[i].shine(0)
				continue
			_got[i] = Look.ease_to(_got[i], has, 7, dt) if _met else has
			_here[i] = Look.ease_to(_here[i], 1.0 if show.in_slice(p) else 0.2, 8, dt)
			var body := _bodies[i]
			# In an open room it hangs in the row it is in.
			body.position -= _up[i]
			_up[i] = show.rise(p.w)
			if has:
				body.position = body.position.lerp(show.spot() - _up[i], 1 - exp(-7 * dt))
			else:
				body.position = Vector3(
					Look.ease_to(body.position.x, p.x, 6, dt),
					p.y + sin(show.time * 1.9 + i) * 0.1 * (1 - show.spark),
					Look.ease_to(body.position.z, p.z, 6, dt)
				)
			body.position += _up[i]
			body.visible = _got[i] < 0.97
			body.rotation = Vector3(0, show.angle() + sin(show.time * 0.9) * 0.9, 0.3)
			body.scale = Vector3.ONE * maxf(0.001, (1 - _got[i]) * (1 - show.spark * 0.25))
			_looks[i].set_shader_parameter("fade", _here[i])
			_halos[i].position = body.position
			_halos[i].shine((1 - _got[i]) * _here[i] * 0.42)
		_met = true


## The flying lights on the Line, with a dot for each of the next beats: full when it burns.
class Lamps extends Thing:
	class Pulse:
		var core: MeshInstance3D
		var core_look: ShaderMaterial
		var shell: MeshInstance3D
		var shell_look: ShaderMaterial
		var halo: Look.Halo
		var dots: Array[Look.Halo] = []
		var lit := 1.0

	var _lamps: Array[Room.Lamp] = []
	var _pulses: Array = []

	func _init(stage: Room.Stage) -> void:
		_lamps = stage.lamps
		for lamp in _lamps:
			var most := lamp.reach / absi(lamp.speed) / lamp.every + 1 if lamp.speed else 1
			var each: Array[Pulse] = []
			for i in most:
				var p := Pulse.new()
				p.core_look = Look.glow(Look.ROSE, 1.1)
				p.core = Look.mesh(Shapes.capsule(0.34, maxf(0.05, lamp.length - 0.75)), p.core_look)
				p.core.rotation.z = PI / 2
				p.shell_look = Look.material(Look.FRAME_SHADER, {
					"size_half": Vector3((lamp.length - 0.08) / 2, 0.55, 0.25), "thick": 0.014,
				})
				p.shell = Look.mesh(Shapes.frame(), p.shell_look)
				p.shell.custom_aabb = AABB(Vector3(-2, -1, -1), Vector3(4, 2, 2))
				p.halo = Look.Halo.new(Look.ROSE, 1, 0.7)
				p.halo.scale = Vector3(lamp.length + 3.4, 3.6, 1)
				for n in 3:
					var dot := Look.Halo.new(Look.ROSE, 0.42 if n else 0.56, 0.0)
					p.dots.append(dot)
					add_child(dot)
				add_child(p.core)
				add_child(p.shell)
				add_child(p.halo)
				each.append(p)
			_pulses.append(each)

	func update(show: Show, dt: float) -> void:
		var state := show.state
		for n in _lamps.size():
			var lamp := _lamps[n]
			var each: Array[Pulse] = _pulses[n]
			for i in each.size():
				var p := each[i]
				var age := state.beat % lamp.every + i * lamp.every
				var seen := show.dim() == 1 and absi(lamp.speed) * age <= lamp.reach
				var front := lamp.at + lamp.speed * (age - show.lag)
				var middle := front - (-1 if lamp.speed < 0 else 1) * (lamp.length - 1) / 2.0
				p.lit = Look.ease_to(p.lit, 1.0 if lamp.burns(age) else 0.0, 20, dt)
				var where := Vector3(middle, state.at.y, 0)
				p.core.position = where
				p.shell.position = where
				p.halo.position = where
				p.core.visible = seen
				p.shell.visible = seen
				var flick := 0.93 + 0.07 * sin(show.time * 17 + i * 3)
				var tint := Look.ROSE.lerp(Color("b9c2bd"), show.hush * 0.75)
				p.core_look.set_shader_parameter("tint", Color(tint, 0.04 + p.lit * 0.96))
				var s := 0.72 + 0.28 * p.lit * flick
				p.core.scale = Vector3(s, s, s)
				p.shell_look.set_shader_parameter("tint", Color(Look.ROSE, 0.18 + (1 - p.lit) * 0.5))
				p.halo.shine(p.lit * 0.75 * flick * (1 - show.hush * 0.5) if seen else 0.0)
				for d in 3:
					var dot := p.dots[d]
					dot.position = where + Vector3((-1 if lamp.speed > 0 else 1) * (d - 1) * 0.42, 1.35, 0)
					dot.shine((0.95 if lamp.burns(age + 1 + d) else 0.22) if seen else 0.0)


## A ball of the Open: what you see is the slice of it that crosses this layer.
class Balls extends Thing:
	class Orb:
		var ball: Room.Ball
		var mesh: MeshInstance3D
		var look: ShaderMaterial
		var ghosts: Array[MeshInstance3D] = []
		var layer := 0.0
		## The layer it is cut by in a room that shows them in rows, or -1 for his.
		var row := -1
		var here := 0.0

		func size(at: float) -> float:
			var off := at - layer
			return sqrt(maxf(0, ball.r * ball.r - off * off))

	var _orbs: Array[Orb] = []

	func _init(stage: Room.Stage, rows: int) -> void:
		for n in stage.balls.size() * rows:
			var ball := stage.balls[n % stage.balls.size()]
			var o := Orb.new()
			o.ball = ball
			@warning_ignore("integer_division")
			o.row = n / stage.balls.size() if rows > 1 else -1
			o.layer = ball.layer(0)
			o.look = Look.skinned("ball", "rock", {
				"tint": Color("ff8a78") if ball.moving else Color("d9d2c4"), "fire": 1.0 if ball.moving else 0.0,
				"across": 5.0,
			})
			o.mesh = Look.mesh(Shapes.sphere(48), o.look)
			o.mesh.position = Vector3(ball.at)
			add_child(o.mesh)
			for i in 2:
				var ring := Look.mesh(Shapes.quad(), Look.material(preload("res://shaders/ring.gdshader")))
				ring.position = Vector3(ball.at)
				o.ghosts.append(ring)
				add_child(ring)
			_orbs.append(o)

	func update(show: Show, dt: float) -> void:
		var state := show.state
		var box := Rules.body_of(state)
		for o in _orbs:
			o.layer = Look.ease_to(o.layer, o.ball.layer(state.beat), 9, dt)
			if o.row >= 0:
				_update_row(show, o, dt)
				continue
			var r := o.size(show.layer)
			o.mesh.visible = r > 0.02
			o.mesh.scale = Vector3.ONE * maxf(0.001, r)
			o.look.set_shader_parameter("w", show.layer - o.layer)
			for i in 2:
				# What his body would meet one layer each way.
				var at := box.to.w if i else box.from.w
				var s := 0.0 if at == state.at.w else o.size(at)
				var ring := o.ghosts[i]
				ring.visible = show.dim() == 4 and s > 0.05
				if ring.visible:
					ring.basis = Basis(Vector3.UP, show.angle()) * Basis.from_scale(Vector3.ONE * s * 2)
					var look := ring.material_override as ShaderMaterial
					look.set_shader_parameter("radius", s)
					look.set_shader_parameter("tint", Color(Look.CHALK, 0.6 * show.twin))


	## The slice of it in one layer of an open room. A dashed ring is what it will be a beat from now.
	func _update_row(show: Show, o: Orb, dt: float) -> void:
		var on := show.in_rows() or o.row == show.state.at.w
		o.here = 1.0 if on else Look.ease_to(o.here, 0.0, 16, dt)
		var r := o.size(o.row) * o.here
		if show.is_far(Vector4i(o.ball.at.x, o.ball.at.y, o.ball.at.z, o.row)):
			r = 0
		var at := Vector3(o.ball.at) + show.rise(o.row)
		o.mesh.position = at
		o.mesh.visible = r > 0.02
		o.mesh.scale = Vector3.ONE * maxf(0.001, r)
		o.look.set_shader_parameter("w", o.row - o.layer)
		var off := o.row - o.ball.layer(show.state.beat + 1)
		var next := sqrt(maxf(0, o.ball.r * o.ball.r - off * off))
		var ring := o.ghosts[0]
		o.ghosts[1].visible = false
		ring.visible = o.ball.moving and show.open > 0.5 and next > r + 0.1
		if ring.visible:
			ring.position = at
			ring.basis = Basis(Vector3.UP, show.angle()) * Basis.from_scale(Vector3.ONE * next * 2)
			var look := ring.material_override as ShaderMaterial
			look.set_shader_parameter("radius", next)
			look.set_shader_parameter("tint", Color(Look.ROSE, 0.9))


## The line itself in 1D, and in 3D and 4D the sheet he would be left with if he went flat.
class Guides extends Thing:
	var _line_look := Look.material(preload("res://shaders/line.gdshader"), {"fade": 0.0})
	var _sheet_look := Look.material(preload("res://shaders/sheet.gdshader"))
	var _line: MeshInstance3D
	var _sheet: MeshInstance3D
	var _line_fade := 0.0
	var _sheet_fade := 0.0

	func _init(show: Show) -> void:
		var size := show.room.size
		var rod := CylinderMesh.new()
		rod.top_radius = 0.035
		rod.bottom_radius = 0.035
		rod.height = maxi(size.x, size.z) + 24
		rod.radial_segments = 8
		rod.rings = 1
		_line = Look.mesh(rod, _line_look)
		_sheet = Look.mesh(Shapes.quad(), _sheet_look)
		_sheet.sorting_offset = 1
		add_child(_line)
		add_child(_sheet)

	func update(show: Show, dt: float) -> void:
		var size := show.room.size
		var axis := Rules.line_axis(show.state.turn)
		_line_fade = Look.ease_to(_line_fade, 1.0 if show.dim() == 1 else 0.0, 8, dt)
		_line.visible = _line_fade > 0.02
		if _line.visible:
			var p := show.at
			p[axis] = size[axis] / 2.0
			_line.position = p + show.rise(show.layer)
			_line.rotation = Vector3(PI / 2, 0, 0) if axis else Vector3(0, 0, PI / 2)
			_line_look.set_shader_parameter("fade", _line_fade)
			_line_look.set_shader_parameter("from", -0.5)
			_line_look.set_shader_parameter("to", size[axis] - 0.5)
			_line_look.set_shader_parameter("axis", 1.0 if axis else 0.0)
		var on := show.dim() >= 3 and show.room.dims.has(2) and not (show.stage().free and show.is_open())
		_sheet_fade = Look.ease_to(_sheet_fade, 1.0 if on else 0.0, 6, dt)
		_sheet.visible = _sheet_fade > 0.02
		if _sheet.visible:
			var part := show.stage().part
			var tall := mini(size.y - 1, part.to.y - part.from.y + 1)
			if show.is_open():
				# No higher than he is, or it would cover the rows behind.
				tall = mini(tall, 4)
			var wide := Vector2(size[axis], tall)
			var p := show.at
			p[axis] = (size[axis] - 1) / 2.0
			p.y = part.from.y + (tall + 1) / 2.0
			_sheet.position = p + show.rise(show.layer)
			_sheet.basis = Basis(Vector3.UP, show.angle()) * Basis.from_scale(Vector3(wide.x, wide.y, 1))
			_sheet_look.set_shader_parameter("fade", _sheet_fade)
			_sheet_look.set_shader_parameter("size", wide)


## A burst of light when something happens.
class Sparks extends Thing:
	const COUNT := 220
	var _all := MultiMesh.new()
	var _look := Look.material(preload("res://shaders/sparks.gdshader"))
	var _next := 0
	var _now := 0.0

	func _init() -> void:
		_all.transform_format = MultiMesh.TRANSFORM_3D
		_all.use_colors = true
		_all.use_custom_data = true
		_all.mesh = Shapes.quad()
		_all.instance_count = COUNT
		for i in COUNT:
			_all.set_instance_custom_data(i, Color(0, 0, 0, -100))
			_all.set_instance_color(i, Color(0, 0, 0, 0))
		var node := MultiMeshInstance3D.new()
		node.multimesh = _all
		node.material_override = _look
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3.ONE * -500, Vector3.ONE * 1000)
		add_child(node)

	func burst(at: Vector3, color: Color, many: int, power: float, flat: float) -> void:
		for n in many:
			var u := randf_range(-1, 1)
			var a := randf() * TAU
			var r := sqrt(1 - u * u)
			var v := power * (0.35 + randf() * 0.75)
			_all.set_instance_transform(_next, Transform3D(Basis(), at))
			_all.set_instance_custom_data(
				_next, Color(cos(a) * r * v, u * v, sin(a) * r * v * (1 - flat), _now)
			)
			_all.set_instance_color(_next, Color(color, (0.55 + randf() * 0.65) / 1.3))
			_next = (_next + 1) % COUNT

	func update(_show: Show, dt: float) -> void:
		_now += dt
		_look.set_shader_parameter("now", _now)
