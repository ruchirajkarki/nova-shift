class_name Shapes
extends RefCounted
## Shapes made here, each once and shared: a block whose bevel never stretches, the edges
## of a box, a leaf, and the pieces of the map.

static var _made := {}


static func _once(name: String, make: Callable) -> Mesh:
	if not _made.has(name):
		_made[name] = make.call()
	return _made[name]


static func quad() -> Mesh:
	return _once("quad", func() -> Mesh: return QuadMesh.new())


## A square lying down, one across.
static func sheet() -> Mesh:
	return _once("sheet", func() -> Mesh:
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE
		return plane)


static func _surface(kind: int, points: PackedVector3Array, leans: PackedVector3Array,
		index: PackedInt32Array, uv := PackedVector2Array()) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = points
	if not leans.is_empty():
		a[Mesh.ARRAY_NORMAL] = leans
	if not uv.is_empty():
		a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(kind, a)
	return mesh


## Unit corners, and which way each point leans from its corner. block.gdshaderinc puts
## the size in, so a wall can fold without a new mesh.
static func block() -> Mesh:
	return _once("block", _make_block)


static func _make_block() -> Mesh:
	const STEPS := 2
	const N := STEPS * 2 + 2
	var corner := PackedVector3Array()
	var lean := PackedVector3Array()
	var index := PackedInt32Array()
	for face: Array in [[0, 1, 2, 1], [0, 1, 2, -1], [1, 2, 0, 1], [1, 2, 0, -1], [2, 0, 1, 1], [2, 0, 1, -1]]:
		var u: int = face[0]
		var v: int = face[1]
		var w: int = face[2]
		var dir: int = face[3]
		var base := corner.size()
		for j in N:
			for i in N:
				var a := _spot(i, STEPS)
				var b := _spot(j, STEPS)
				var c := Vector3.ZERO
				c[u] = a.x
				c[v] = b.x
				c[w] = dir
				var r := Vector3.ZERO
				r[u] = a.y
				r[v] = b.y
				r[w] = dir
				corner.append(c)
				lean.append(r.normalized())
		for j in N - 1:
			for i in N - 1:
				var p := base + j * N + i
				if dir > 0:
					index.append_array([p, p + N, p + 1, p + 1, p + N, p + N + 1])
				else:
					index.append_array([p, p + 1, p + N, p + 1, p + N + 1, p + N])
	return _surface(Mesh.PRIMITIVE_TRIANGLES, corner, lean, index)


static func _spot(i: int, steps: int) -> Vector2:
	var low := i <= steps
	var k := 1.0 - float(i) / steps if low else float(i - steps - 1) / steps
	var side := -1.0 if low else 1.0
	return Vector2(side, side * tan(k * PI / 4))


## Twelve thin bars along the edges of a box, for frame.gdshader.
static func frame() -> Mesh:
	return _once("frame", _make_frame)


static func _make_frame() -> Mesh:
	var corner := PackedVector3Array()
	var lean := PackedVector3Array()
	var index := PackedInt32Array()
	for axis in 3:
		var u := (axis + 1) % 3
		var v := (axis + 2) % 3
		for su: int in [-1, 1]:
			for sv: int in [-1, 1]:
				# Two crossed strips read as a bar from every side.
				for flat: int in [u, v]:
					var base := corner.size()
					for end: int in [-1, 1]:
						for side: int in [-1, 1]:
							var c := Vector3.ZERO
							c[axis] = end
							c[u] = su
							c[v] = sv
							var r := Vector3.ZERO
							r[flat] = side
							corner.append(c)
							lean.append(r)
					index.append_array([base, base + 1, base + 2, base + 1, base + 3, base + 2])
	return _surface(Mesh.PRIMITIVE_TRIANGLES, corner, lean, index)


static func leaf() -> Mesh:
	return _once("leaf", _make_leaf)


static func _make_leaf() -> Mesh:
	var points := PackedVector3Array()
	var leans := PackedVector3Array()
	var uv := PackedVector2Array()
	var index := PackedInt32Array()
	const N := 6
	for i in N + 1:
		var t := float(i) / N
		var wide := 0.34 * t * (1 - t) * 2.2
		var y := 0.22 * 2 * t * (1 - t) + 0.95 * t * t
		for side: int in [-1, 1]:
			points.append(Vector3(side * wide, y, absf(wide) * 0.5))
			leans.append(Vector3(side * 0.45, 0, 0.9).normalized())
			uv.append(Vector2(side * 0.5 + 0.5, t))
		if i:
			var p := i * 2
			index.append_array([p - 2, p - 1, p, p - 1, p + 1, p])
	return _surface(Mesh.PRIMITIVE_TRIANGLES, points, leans, index, uv)


## The outline of a room's map piece. The same in the room and on the map.
static func shard_points(seed_: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 7:
		var a := i / 7.0 * TAU
		var r := 0.36 + 0.14 * sin(seed_ * 7.3 + i * 2.4) + 0.05 * cos(seed_ + i * 5.1)
		out.append(Vector2(cos(a), sin(a)) * r)
	return out


static func shard(seed_: int) -> Mesh:
	var points := PackedVector3Array()
	var leans := PackedVector3Array()
	var index := PackedInt32Array()
	var edge := shard_points(seed_)
	var n := edge.size()
	for side: int in [1, -1]:
		# A flat face, a slope all round it, and between the two sides a thin rim.
		var base := points.size()
		points.append(Vector3(0, 0, side * 0.075))
		leans.append(Vector3(0, 0, side))
		for p in edge:
			points.append(Vector3(p.x * 0.86, p.y * 0.86, side * 0.07))
			leans.append(Vector3(0, 0, side))
		for i in n:
			var a := base + 1 + i
			var b := base + 1 + (i + 1) % n
			index.append_array([base, b, a] if side > 0 else [base, a, b])
		var rim := points.size()
		for p in edge:
			var out := Vector3(p.x, p.y, 0).normalized()
			points.append(Vector3(p.x * 0.86, p.y * 0.86, side * 0.07))
			leans.append((out + Vector3(0, 0, side)).normalized())
			points.append(Vector3(p.x, p.y, 0))
			leans.append((out + Vector3(0, 0, side * 0.3)).normalized())
		for i in n:
			var a := rim + i * 2
			var b := rim + ((i + 1) % n) * 2
			var q := [a, b, a + 1, b, b + 1, a + 1]
			if side < 0:
				q.reverse()
			index.append_array(q)
	return _surface(Mesh.PRIMITIVE_TRIANGLES, points, leans, index)


## A cut stone with six sides, longer below than above.
static func crystal() -> Mesh:
	return _once("crystal", func() -> Mesh:
		var points := PackedVector3Array()
		var colors := PackedColorArray()
		var rings := [[0.95, 0.0], [0.42, 0.43], [-0.25, 0.5], [-1.1, 0.0]]
		for r in 3:
			for i in 6:
				var q: Array[Vector3] = []
				for step: Array in [[r, i], [r, i + 1], [r + 1, i + 1], [r + 1, i]]:
					var ring: Array = rings[step[0]]
					var a: float = step[1] * TAU / 6 + 0.25 * sin((step[1] % 6) * 2.4)
					q.append(Vector3(cos(a) * ring[1], ring[0] + 0.05 * sin((step[1] % 6) * 4.1) * signf(ring[1]), sin(a) * ring[1]))
				for n: int in [0, 1, 2, 0, 2, 3]:
					points.append(q[n])
					colors.append(Color.WHITE)
		return _facets(points, colors))


static func torus(radius: float, thick: float, parts := 64) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = radius - thick
	t.outer_radius = radius + thick
	t.rings = parts
	t.ring_segments = 10
	return t


static func sphere(parts := 24) -> Mesh:
	return _once("sphere%d" % parts, func() -> Mesh:
		var s := SphereMesh.new()
		s.radius = 1
		s.height = 2
		s.radial_segments = parts
		s.rings = parts / 2
		return s)


static func capsule(radius: float, length: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = radius
	c.height = length + radius * 2
	c.radial_segments = 24
	c.rings = 6
	return c


static func _noise(p: Vector3, seed_: float) -> float:
	return (
		sin(p.x * 1.7 + seed_) * cos(p.z * 1.3 - seed_ * 0.7)
		+ 0.55 * sin(p.x * 3.9 - p.z * 3.1 + seed_ * 2.3)
		+ 0.35 * cos(p.x * 7.1 + p.z * 6.3 + p.y * 5.0 + seed_)
	) / 1.9


## Points given three at a time, each three with one flat side.
static func _facets(points: PackedVector3Array, colors: PackedColorArray) -> ArrayMesh:
	var leans := PackedVector3Array()
	for i in range(0, points.size(), 3):
		var n := (points[i + 2] - points[i]).cross(points[i + 1] - points[i]).normalized()
		leans.append_array([n, n, n])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = points
	a[Mesh.ARRAY_NORMAL] = leans
	a[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return mesh


## The rock under a floor of this size, hanging down from y 0. Broken off, not built.
static func underside(wide: float, deep: float, seed_: float) -> ArrayMesh:
	var nx := clampi(int(wide / 0.7), 4, 34)
	var nz := clampi(int(deep / 0.7), 4, 34)
	var reach := minf(minf(wide, deep), 9.0)
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	for j in nz + 1:
		for i in nx + 1:
			var u := float(i) / nx
			var v := float(j) / nz
			var p := Vector3((u - 0.5) * wide, 0, (v - 0.5) * deep)
			var rim := minf(minf(u, 1 - u) * wide, minf(v, 1 - v) * deep)
			var rough := _noise(p * 0.5, seed_)
			var small := _noise(p * 1.3, seed_ + 9)
			var bulge := pow(clampf(rim / (reach * 0.5), 0, 1), 0.7)
			var down := bulge * reach * (0.24 + 0.13 * rough) + (0.22 + 0.16 * small if rim > 0.01 else 0.0)
			# It broke along its beds, so it hangs in steps.
			var step := down / 0.55
			down = (floorf(step) + smoothstep(0.25, 0.8, fposmod(step, 1.0))) * 0.55
			if rim > 0.01:
				p.x += small * 0.22
				p.z += _noise(p, seed_ + 5) * 0.22
			p.y = -maxf(0, down)
			points.append(p)
			colors.append(Color(clampf(down / (reach * 0.42), 0, 1), 0, 0))
	var index := PackedInt32Array()
	var leans := PackedVector3Array()
	leans.resize(points.size())
	for j in nz:
		for i in nx:
			var k := j * (nx + 1) + i
			var q := [k, k + 1, k + nx + 2, k + nx + 1]
			for t: Array in ([[0, 1, 2], [0, 2, 3]] if (i + j) % 2 else [[0, 1, 3], [1, 2, 3]]):
				var x: int = q[t[0]]
				var y: int = q[t[1]]
				var z: int = q[t[2]]
				var n := (points[z] - points[x]).cross(points[y] - points[x])
				index.append_array([x, y, z])
				for m: int in [x, y, z]:
					leans[m] += n
	for i in leans.size():
		leans[i] = leans[i].normalized()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = points
	a[Mesh.ARRAY_NORMAL] = leans
	a[Mesh.ARRAY_COLOR] = colors
	a[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return mesh


## A lump of rock about one across.
static func rock(seed_: int) -> Mesh:
	return _once("rock%d" % seed_, func() -> Mesh:
		var ball := SphereMesh.new()
		ball.radius = 1
		ball.height = 2
		ball.radial_segments = 9
		ball.rings = 5
		var from := ball.get_mesh_arrays()
		var at: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
		var points := PackedVector3Array()
		var colors := PackedColorArray()
		for i: int in from[Mesh.ARRAY_INDEX]:
			var p := at[i]
			points.append(p * (0.72 + 0.34 * _noise(p * 1.4, seed_ * 1.9)) * Vector3(1, 0.8, 0.9))
			colors.append(Color(0, 0, 0))
		return _facets(points, colors))


## A sheet of paper hills, this wide, with a lighter strip along its cut edge.
static func hills(wide: float, tall: float, seed_: float, tint: Color) -> ArrayMesh:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var edge := tint.lightened(0.22)
	var before := Vector2.ZERO
	const N := 90
	for i in N + 1:
		var x := (float(i) / N - 0.5) * wide
		var y := tall * (
			0.5 + 0.3 * sin(x * 0.055 + seed_) + 0.16 * sin(x * 0.13 + seed_ * 2.7)
			+ 0.07 * absf(fposmod(x * 0.11 + seed_, 2.0) - 1)
		)
		var now := Vector2(x, y)
		if i:
			for strip: Array in [[0.0, -0.2, edge], [-0.2, -60.0, tint]]:
				var a := Vector3(before.x, before.y + strip[0], 0)
				var b := Vector3(now.x, now.y + strip[0], 0)
				var c := Vector3(now.x, now.y + strip[1], 0)
				var d := Vector3(before.x, before.y + strip[1], 0)
				points.append_array([a, b, c, a, c, d])
				for n in 6:
					colors.append(strip[2])
		before = now
	return _facets(points, colors)
