class_name Masonry
extends RefCounted
## Walls, floors and blocks laid from a kit of sculpted stones, one mesh for each.

const KIT := preload("res://art/real/stones.glb")
## The same with uneven sides and worn edges, for places where no mason has been for long.
const ROUGH := preload("res://art/real/stones-rough.glb")
## How long and how deep each stone of the kit is, in cells. All are one high.
const SIZES: Array[Vector2i] = [
	Vector2i(3, 2), Vector2i(3, 2), Vector2i(2, 2), Vector2i(2, 2),
	Vector2i(3, 1), Vector2i(2, 1), Vector2i(2, 1), Vector2i(1, 1), Vector2i(1, 1),
]

## How far from a joint it gets darker, and how dark it is right there.
const JOINT := 0.32
const DARK := 0.4

static var _kits := {}
## The last few blocks laid, for when a room starts over.
static var _laid := {}

var _at := PackedVector3Array()
var _normal := PackedVector3Array()
var _tangent := PackedFloat32Array()
var _uv := PackedVector2Array()
var _colour := PackedColorArray()
var _index := PackedInt32Array()
var _from: Array
var _random := RandomNumberGenerator.new()


static func _kit(rough: bool) -> Array:
	if not _kits.has(rough):
		var all := (ROUGH if rough else KIT).instantiate()
		var stones := []
		for i in SIZES.size():
			stones.append((all.find_child("stone%d" % i, true, false) as MeshInstance3D).mesh.surface_get_arrays(0))
		all.free()
		_kits[rough] = stones
	return _kits[rough]


## A block of this many cells, round its own middle. Where nobody can walk round it, `page`
## leaves the back out and gives it a second row of depth.
static func block(size: Vector3i, seed_: int, page: bool, rough := false) -> ArrayMesh:
	var key := [size, seed_, page, rough]
	if _laid.has(key):
		return _laid[key]
	if _laid.size() > 60:
		_laid.clear()
	var made := Masonry.new()
	made._from = _kit(rough)
	made._random.seed = seed_ * 7919 + size.x * 31 + size.y
	var deep := 2 if page and size.z == 1 else size.z
	for row in size.y:
		made._course(Vector3i(size.x, size.y, deep), row, page)
	_laid[key] = made._mesh()
	return _laid[key]


## One layer: the biggest stones that fit, wherever there is still room.
func _course(size: Vector3i, row: int, page: bool) -> void:
	var taken := PackedByteArray()
	taken.resize(size.x * size.z)
	var last := -1
	var along_z := row % 2 == 1 and size.z > size.x
	for z in size.z:
		for x in size.x:
			if taken[z * size.x + x]:
				continue
			var wide := 1
			while x + wide < size.x and wide < 3 and not taken[z * size.x + x + wide]:
				wide += 1
			var deep := 1
			while z + deep < size.z and deep < 3 and not taken[(z + deep) * size.x + x]:
				deep += 1
			var some: Array[Vector2i] = []
			for i in SIZES.size():
				var s := SIZES[i]
				# Lengthwise, and turned a quarter.
				if i != last and s.x <= wide and s.y <= deep and _free(taken, size, x, z, s.x, s.y):
					some.append(Vector2i(i, 0))
				if i != last and s.x != s.y and s.y <= wide and s.x <= deep and _free(taken, size, x, z, s.y, s.x):
					some.append(Vector2i(i, 1))
			if some.is_empty():
				some.append(Vector2i(7 + _random.randi() % 2, 0))
			var pick := _pick(some, x == 0 and row % 2 == 1, along_z, size.x - x)
			last = pick.x
			var s := SIZES[pick.x]
			var foot := Vector2i(s.y, s.x) if pick.y else s
			for j in foot.y:
				for i in foot.x:
					taken[(z + j) * size.x + x + i] = 1
			_set_stone(size, Vector3i(x, row, z), foot, pick, page)


static func _free(taken: PackedByteArray, size: Vector3i, x: int, z: int, wide: int, deep: int) -> bool:
	for j in deep:
		for i in wide:
			if taken[(z + j) * size.x + x + i]:
				return false
	return true


## Mostly large ones, and never a joint right above another.
func _pick(some: Array[Vector2i], short: bool, along_z: bool, left: int) -> Vector2i:
	var best := some[0]
	var most := -INF
	for s in some:
		var size := SIZES[s.x]
		var wide := size.y if s.y else size.x
		var score := size.x * size.y + _random.randf() * 2.6
		if s.y == (0 if along_z else 1):
			score -= 1.5
		if short and wide == 3 or left - wide == 1 and left > 2:
			score -= 5
		if score > most:
			most = score
			best = s
	return best


func _set_stone(size: Vector3i, cell: Vector3i, foot: Vector2i, pick: Vector2i, page: bool) -> void:
	# Which of its sides have another stone against them. Nobody ever sees those.
	var hidden := [
		cell.x > 0, cell.x + foot.x < size.x,
		true, cell.y + 1 < size.y,
		page or cell.z > 0, cell.z + foot.y < size.z,
	]
	if hidden[0] and hidden[1] and hidden[3] and hidden[4] and hidden[5]:
		return
	var turn := (PI / 2 if pick.y else 0.0) + (PI if _random.randf() < 0.5 else 0.0)
	var basis := Basis(Vector3.UP, turn)
	basis = basis.rotated(Vector3.BACK, _random.randfn(0, 0.011)).rotated(Vector3.UP, _random.randfn(0, 0.008))
	var place := Vector3(
		cell.x + foot.x / 2.0 - size.x / 2.0,
		cell.y + 0.5 - size.y / 2.0 + clampf(_random.randfn(0, 0.022), -0.05, 0.05),
		cell.z + foot.y / 2.0 - size.z / 2.0
	)
	if page:
		place.z += _random.randf_range(-0.07, 0.07)
	var shade := _random.randf_range(0.78, 1.1)
	var warm := _random.randf_range(-0.05, 0.05)
	_lay(
		_from[pick.x], Transform3D(basis, place), Color(shade * (1 + warm), shade, shade * (1 - warm)), hidden,
		Vector3(foot.x, 1, foot.y) / 2
	)


func _lay(from: Array, to: Transform3D, tint: Color, hidden: Array, half: Vector3) -> void:
	var points: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = from[Mesh.ARRAY_NORMAL]
	var tangents: PackedFloat32Array = from[Mesh.ARRAY_TANGENT]
	var uvs: PackedVector2Array = from[Mesh.ARRAY_TEX_UV]
	var turned := PackedVector3Array()
	var side := PackedInt32Array()
	for n in normals:
		var t := to.basis * n
		turned.append(t)
		side.append(_side(t))
	# Only the points that some drawn side needs.
	var kept := PackedInt32Array()
	kept.resize(points.size())
	kept.fill(-1)
	var all: PackedInt32Array = from[Mesh.ARRAY_INDEX]
	for k in range(0, all.size(), 3):
		var a := side[all[k]]
		if a >= 0 and hidden[a] and side[all[k + 1]] == a and side[all[k + 2]] == a:
			continue
		for m in 3:
			var i := all[k + m]
			if kept[i] < 0:
				kept[i] = _at.size()
				_at.append(to * points[i])
				_normal.append(turned[i])
				var t := to.basis * Vector3(tangents[i * 4], tangents[i * 4 + 1], tangents[i * 4 + 2])
				_tangent.append_array([t.x, t.y, t.z, tangents[i * 4 + 3]])
				_uv.append(uvs[i])
				_colour.append(tint * _dim(to.basis * points[i], hidden, half))
			_index.append(kept[i])


## How much light is left at this point of a stone: less and less towards a stone beside it.
static func _dim(p: Vector3, hidden: Array, half: Vector3) -> float:
	var dark := 0.0
	for axis in 3:
		if hidden[axis * 2 + (1 if p[axis] > 0 else 0)]:
			dark = maxf(dark, 1 - (half[axis] - absf(p[axis])) / JOINT)
	return 1 - DARK * dark * dark


## Left, right, down, up, away, towards us; or -1 on a rounded edge.
static func _side(n: Vector3) -> int:
	for axis in 3:
		if absf(n[axis]) > 0.7:
			return axis * 2 + (1 if n[axis] > 0 else 0)
	return -1


func _mesh() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _at
	a[Mesh.ARRAY_NORMAL] = _normal
	a[Mesh.ARRAY_TANGENT] = _tangent
	a[Mesh.ARRAY_TEX_UV] = _uv
	a[Mesh.ARRAY_COLOR] = _colour
	a[Mesh.ARRAY_INDEX] = _index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return mesh
