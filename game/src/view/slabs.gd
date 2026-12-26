class_name Slabs
extends Node3D
## Everything square: floors, walls, gates, doors and moving blocks, folding along with the
## room. Walls are laid from sculpted stones. Where the room is cut through them, a block of
## sawn stone fills the cut.


class Slab:
	var box: Box4
	var gate: Room.Gate
	var mover: Room.Mover
	var hatch: Room.Hatch
	var key := -1
	## The block: all there is of a gate or a pane, and the inside of a wall.
	var core: MeshInstance3D
	var core_look: ShaderMaterial
	var wall: MeshInstance3D
	var wall_look: ShaderMaterial
	var tint := Color.WHITE
	var chalk: MeshInstance3D
	var chalk_look: ShaderMaterial
	var rock: MeshInstance3D
	## How much light it keeps off the floor.
	var dark := 1.0
	## Where it is drawn, on its way to where it belongs.
	var low := Vector3.ZERO
	var high := Vector3.ZERO
	var middle := Vector3.ZERO
	var here := 0.0
	var near := 0.0
	var open := 0.0
	var laid := false
	var shown := -1.0
	var pips: Array[Look.Halo] = []


## How much further the shadows of a room are followed, away from the sun above all.
const BEYOND := Vector4(-1, -7, 8, 1)
const PIECE := 5
const CLEAR := {"glass": 0.3, "door": 0.62, "hatch": 0.5}
## Dark stone, and leaves for one of them.
const GUARDIAN := Color("8d7b7c")
const HEDGE := Color("5d7a4a")

var _slabs: Array[Slab] = []
var _place: Look.Place
var _kit: Dictionary
## Nobody can walk round anything here: the whole room is one page.
var _page := false
var _shades: Shades
var _orb_layers := PackedFloat32Array()
## The one layer this is, in a room that shows its layers in rows, or -1.
var _row := -1
var _meshes := {}
var _cuts := {}


## `like` has the same stones laid already.
func _init(show: Show, row := -1, like: Slabs = null) -> void:
	var stage := show.stage()
	_row = row
	if like:
		_meshes = like._meshes
		_cuts = like._cuts
	_place = Look.place(show.room.chapter)
	_kit = Look.KITS[_place.kit]
	_page = show.room.size.z == 1
	_lay_ground(stage)
	for wall in stage.walls:
		# On the Line a guardian is the wall.
		if wall.look != "guardian" or show.room.world > 1:
			for piece in _pieces(wall) if _row >= 0 and stage.free and not CLEAR.has(wall.look) else [wall]:
				_add(show, wall.look, piece)
	for gate in stage.gates:
		_add(show, "gate", gate).gate = gate
	for door in stage.doors:
		_add(show, "door", door).key = door.key
	for mover in stage.movers:
		_add(show, mover.look, mover.box(show.state.beat)).mover = mover
	for beam in stage.beams:
		_add(show, "guardian", beam)
	for hatch in stage.hatches:
		_add(show, "hatch", hatch).hatch = hatch
	for s in _slabs:
		if s.gate:
			s.open = 0.0 if s.gate.shut(show.state.beat) else 1.0
			for i in 4:
				var pip := Look.Halo.new(Look.CHALK, 0.5, 0.0)
				s.pips.append(pip)
				add_child(pip)


## The floor that shadows fall on, if this room has one all the way across.
func _lay_ground(stage: Room.Stage) -> void:
	if _page or stage.free:
		return
	var part := stage.part
	var all := Vector4(INF, INF, -INF, -INF)
	for wall in stage.walls:
		if _is_floor(wall):
			all = Vector4(
				minf(all.x, maxi(wall.from.x, part.from.x) - 0.5), minf(all.y, maxi(wall.from.z, part.from.z) - 0.5),
				maxf(all.z, mini(wall.to.x, part.to.x) + 0.5), maxf(all.w, mini(wall.to.z, part.to.z) + 0.5)
			)
	if all.x < INF:
		# In a real place the shadows go on, over the edge and across its floor.
		_shades = Shades.new(all + BEYOND if _place.scenery else all)
		add_child(_shades)


static func _in_part(stage: Room.Stage, box: Box4) -> bool:
	return not stage.cropped or box.touches(stage.part)


## A wall as long as the part of the room that is shown, with whole stones at its ends.
static func _crop(wall: Room.Wall, part: Box4) -> Room.Wall:
	var out := Room.Wall.new(wall.from, wall.to)
	out.look = wall.look
	for axis in 3:
		out.from[axis] = maxi(wall.from[axis], part.from[axis])
		out.to[axis] = mini(wall.to[axis], part.to[axis])
	return out


## A long wall in pieces, so that no more of it is drawn than the strip round him needs.
func _pieces(wall: Room.Wall) -> Array:
	if not _cuts.has(wall):
		var all := []
		for x in range(wall.from.x, wall.to.x + 1, PIECE):
			for y in range(wall.from.y, wall.to.y + 1, PIECE):
				for z in range(wall.from.z, wall.to.z + 1, PIECE):
					var from := Vector4i(x, y, z, 0)
					all.append(_crop(wall, Box4.new(from, from + Vector4i.ONE * (PIECE - 1))))
		_cuts[wall] = all
	return _cuts[wall]


static func _is_floor(box: Box4) -> bool:
	return box is Room.Wall and box.look == "stone" and box.from.y == 0 and box.to.y == 0


func _core_of(kind: String) -> ShaderMaterial:
	if CLEAR.has(kind):
		var tint: Color = {"glass": _place.glass, "door": Look.AMBER, "hatch": Look.CHALK}[kind]
		return Look.real("glass", {"tint": tint, "body": CLEAR[kind], "bevel": 0.05})
	if kind == "gate":
		return Look.skinned("block", "iron", {
			"own": 1.0, "rough": 0.42, "metal": 0.7, "bevel": 0.05, "seam": Look.CHALK * 1.1,
			"tint": Color(3.6, 3.4, 3.2),
		})
	return Look.skinned("block", "cut", {"bevel": 0.02, "tint": _place.walls * _kit.cut})


func _add(show: Show, kind: String, box: Box4) -> Slab:
	var s := Slab.new()
	if _row >= 0 and not box is Room.Mover and (box.from.w > _row or box.to.w < _row or not _in_part(show.stage(), box)):
		# Not in this layer, now or ever: nothing to draw.
		s.box = box
		return s
	if _row >= 0 and box is Room.Wall and show.stage().cropped:
		box = _crop(box as Room.Wall, show.stage().part)
	s.box = box
	s.core_look = _core_of(kind)
	s.core = Look.mesh(Shapes.block(), s.core_look)
	add_child(s.core)
	if CLEAR.has(kind):
		s.dark = 0.35
	elif kind != "gate":
		_build(show, s, kind)
	s.chalk_look = Look.material(Look.FRAME_SHADER, {"tint": Color(Look.CHALK, 0), "dashes": 1.0})
	s.chalk = Look.mesh(Shapes.frame(), s.chalk_look)
	s.chalk.visible = false
	add_child(s.chalk)
	_slabs.append(s)
	return s


## A wall of real stones round the block.
func _build(show: Show, s: Slab, kind: String) -> void:
	var size := s.box.to - s.box.from + Vector4i.ONE
	var tint := _place.walls
	s.wall_look = Look.skinned("stone", "stone-" + _place.kit)
	if kind == "guardian":
		tint = tint * (HEDGE if show.room.id == "hedge" else GUARDIAN)
		if show.room.id != "hedge":
			s.wall_look.set_shader_parameter("seam", Look.ROSE * 0.8)
	s.tint = tint
	if _row >= 0:
		# In a narrow row a black shadow would look like a hole.
		s.dark = 0.5
	s.wall_look.set_shader_parameter("tint", tint)
	# The same stones for the same wall, whichever of its layers this is.
	var seed_ := s.box.from.x + (_slabs.size() if _row < 0 else size.x)
	if not _meshes.has(s.box):
		_meshes[s.box] = Masonry.block(Vector3i(size.x, size.y, size.z), seed_, _page, _kit.rough)
	s.wall = Look.mesh(_meshes[s.box], s.wall_look)
	add_child(s.wall)
	if _shades and _is_floor(s.box):
		s.dark = 0
		s.wall_look.set_shader_parameter("shade", _shades.get_texture())
		s.wall_look.set_shader_parameter("shaded", _shades.part)
	elif _shades:
		s.wall_look.set_shader_parameter("stands", 1.0)
	if _row < 0 and not _place.scenery and s.box.from.y == 0 and s.box.to.y == 0 and not _page and mini(size.x, size.z) >= 2:
		s.rock = Look.mesh(
			Shapes.underside(size.x + 0.9, size.z + 0.9, s.box.from.x + 2.0),
			Look.skinned("rock", "rock", {"tint": tint * _kit.rock, "across": 4.0})
		)
		add_child(s.rock)


## Is this gate, hatch or door open right now? Walls never are.
func _is_open(s: Slab, show: Show) -> bool:
	if s.gate:
		return not s.gate.shut(show.state.beat)
	if s.hatch:
		return Rules.pressed(show.stage(), show.state, s.hatch.plate)
	return s.key >= 0 and show.state.keys & (1 << s.key) != 0


func update(show: Show, dt: float) -> void:
	var speed := 50.0 if show.still else 8.5
	if _row >= 0:
		visible = (show.is_open() and show.sees(_row)) or _row == show.state.at.w and not show.stage().free
		if not visible:
			return
		# A layer comes out from behind the one he was in, whole. When he folds back, the others
		# go where they are: squashed onto his, they would show things that aren't there.
		speed = 1000.0 if show.in_rows() or _row == show.state.at.w or show.still else 16.0
		var to := show.rise(_row)
		if position != to:
			position = to
			for s in _slabs:
				if s.wall_look:
					s.wall_look.set_shader_parameter("lifted", to)
	elif show.stage().free:
		visible = not show.is_open()
		if not visible:
			return
	var strip := _row >= 0 and show.stage().free
	for s in _slabs:
		if strip and show.misses(s.box):
			# A step costs no more here than in a room.
			if s.here > 0:
				s.here = 0
				s.shown = -1
				s.core.hide()
				s.chalk.hide()
				if s.wall:
					s.wall.hide()
			continue
		if s.mover:
			s.box = s.mover.box(show.state.beat)
		var e := show.extent(s.box, _row)
		if s.gate or s.hatch or s.key >= 0:
			_slide_open(s, e, _is_open(s, show), 50.0 if show.still else 15.0, dt)
		# What moves through the layers goes from one row to the next in front of his eyes.
		var pace := 10.0 if s.mover and speed > 100 and not show.still else speed
		s.here = Look.ease_to(s.here, 1.0 if e.here else 0.0, pace if s.laid else 1000.0, maxf(dt, 0.01))
		if s.here > 0.998:
			s.here = 1.0
		_lay(s, e, show, 1.0 if show.still else 1 - exp(-speed * dt))
		_mark(s, e, show, speed, dt)
		if s.gate:
			_count(s, show, e, dt)
	if _shades and (show.dim() >= 3 or _place.scenery):
		_cast(_orbs_of(show, dt))


## The shadows on the floor, and the part of the room they are for.
func shades() -> Shades:
	return _shades


func _cast(orbs: PackedVector4Array) -> void:
	var lows := PackedVector3Array()
	var highs := PackedVector3Array()
	var dark := PackedFloat32Array()
	var foot := Vector4(INF, INF, -INF, -INF)
	for s in _slabs:
		if s.here > 0.5 and _is_floor(s.box):
			foot = Vector4(
				minf(foot.x, s.low.x), minf(foot.y, s.low.z), maxf(foot.z, s.high.x), maxf(foot.w, s.high.z)
			)
		if s.dark > 0 and s.here > 0.02:
			var half := (s.high - s.low) / 2 * s.here
			lows.append((s.low + s.high) / 2 - half)
			highs.append((s.low + s.high) / 2 + half)
			dark.append(s.dark)
	_shades.draw(lows, highs, dark, foot, orbs)


## The balls as this layer cuts them.
func _orbs_of(show: Show, dt: float) -> PackedVector4Array:
	var out := PackedVector4Array()
	var balls := show.stage().balls
	for i in balls.size():
		var ball := balls[i]
		var goal := ball.layer(show.state.beat)
		if i == _orb_layers.size():
			_orb_layers.append(goal)
		_orb_layers[i] = Look.ease_to(_orb_layers[i], goal, 9, dt)
		var off := (float(_row) if _row >= 0 else show.layer) - _orb_layers[i]
		var at := Vector3(ball.at)
		out.append(Vector4(at.x, at.y, at.z, sqrt(maxf(0, ball.r * ball.r - off * off))))
	return out


## Tall ones slide away upwards, small ones pinch shut and open.
func _slide_open(s: Slab, e: Show.Extent, open: bool, speed: float, dt: float) -> void:
	s.open = Look.ease_to(s.open, 1.0 if open else 0.0, speed, dt)
	if s.open > 0.98 and not s.gate:
		e.here = false
	var tall := maxf(0.05, (e.high.y - e.low.y) / 2 * (1 - s.open))
	if e.high.y - e.low.y > 1.5:
		e.low.y = e.high.y - tall * 2
	else:
		var mid := (e.low.y + e.high.y) / 2
		e.low.y = mid - tall
		e.high.y = mid + tall


func _lay(s: Slab, e: Show.Extent, show: Show, k: float) -> void:
	if s.laid and s.low == e.low and s.high == e.high and s.shown == s.here:
		return
	if s.here < 0.02 or not s.laid:
		k = 1.0
	s.laid = true
	s.shown = s.here
	s.low = s.low.lerp(e.low, k)
	s.high = s.high.lerp(e.high, k)
	var goal := Vector3(s.box.from.x + s.box.to.x, s.box.from.y + s.box.to.y, s.box.from.z + s.box.to.z) / 2
	s.middle = s.middle.lerp(goal, k)
	if s.low.distance_squared_to(e.low) + s.high.distance_squared_to(e.high) < 1e-5:
		s.low = e.low
		s.high = e.high
		s.middle = goal
	var there := s.here > 0.02
	var whole := false
	if s.wall:
		s.wall.visible = there
		whole = _cut(s)
	s.core.visible = there
	if s.rock:
		s.rock.visible = there and show.dim() >= 3
		s.rock.position = Vector3(s.middle.x, s.low.y + 0.06, s.middle.z)
		s.rock.scale = Vector3.ONE * maxf(0.01, s.here)
	if not s.core.visible:
		return
	# A hair smaller than its cells, so neighbours keep a seam between them. Inside a whole wall
	# it is what lies between the stones.
	var seam := 0.26 if whole else (0.09 if s.wall else 0.03)
	if s.wall:
		s.core_look.set_shader_parameter("tint", s.tint * (_kit.fill if whole else _kit.cut))
	var low := s.low
	var high := s.high
	if _row >= 0 and show.stage().free and s.wall and not whole:
		# It only fills the cut: its own stones stay on top.
		for axis in 3:
			low[axis] += 0.0 if low[axis] > s.box.from[axis] - 0.49 else 0.2
			high[axis] -= 0.0 if high[axis] < s.box.to[axis] + 0.49 else 0.2
	var half := (high - low - Vector3.ONE * seam) / 2 * (0.4 + 0.6 * s.here)
	if s.here < 1:
		half *= s.here
	s.core_look.set_shader_parameter("size_half", half)
	s.core.custom_aabb = AABB(-half, half * 2)
	s.core.position = (low + high) / 2


## Keeps of a wall only what this slice has of it. True when that is all of it.
func _cut(s: Slab) -> bool:
	var half := Vector3(s.box.to.x - s.box.from.x, s.box.to.y - s.box.from.y, s.box.to.z - s.box.from.z) / 2
	half += Vector3.ONE * 0.5
	var low := s.low - s.middle
	var high := s.high - s.middle
	if _page:
		low.z = -half.z
		high.z = half.z
	var middle := (low + high) / 2
	low = middle.lerp(low, s.here)
	high = middle.lerp(high, s.here)
	var whole := true
	for axis in 3:
		# Stones stick out a little where they were not cut.
		if low[axis] <= -half[axis] + 0.001:
			low[axis] = -half[axis] - 1
		else:
			low[axis] += 0.04
			whole = false
		if high[axis] >= half[axis] - 0.001:
			high[axis] = half[axis] + 1
		else:
			high[axis] -= 0.04
			whole = false
	s.wall.position = s.middle
	s.wall_look.shader = Look.shader("real_stone" if whole else "real_stone_cut")
	s.wall_look.set_shader_parameter("low", low)
	s.wall_look.set_shader_parameter("high", high)
	return whole


## A dashed outline for what is in the next layer, or where a moving block is about to be.
func _mark(s: Slab, e: Show.Extent, show: Show, speed: float, dt: float) -> void:
	var to := e
	var near := e.near
	if s.mover and not show.state.held:
		var ahead := s.mover.box(show.state.beat + 1)
		if ahead.from != s.box.from:
			to = show.extent(ahead, _row)
			# In rows: only where it isn't yet.
			near = near or to.here and not (_row >= 0 and e.here and ahead.from.w != s.box.from.w) or to.near
	s.near = Look.ease_to(s.near, 1.0 if near else 0.0, speed, dt)
	s.chalk.visible = s.near > 0.02
	if not s.chalk.visible:
		return
	var size := to.high - to.low
	s.chalk.position = (to.low + to.high) / 2
	s.chalk.custom_aabb = AABB(-size / 2, size)
	s.chalk_look.set_shader_parameter("size_half", size / 2)
	s.chalk_look.set_shader_parameter("tint", Color(Look.CHALK, s.near * 0.5))


## One dot for each beat until a gate changes.
func _count(s: Slab, show: Show, e: Show.Extent, dt: float) -> void:
	var beat := show.state.beat
	var now := s.gate.shut(beat)
	var left := 1
	while left < 9 and s.gate.shut(beat + left) == now:
		left += 1
	var y := show.state.at.y
	for i in 4:
		var pip := s.pips[i]
		pip.position = Vector3(
			s.core.position.x + (i - (mini(left, 4) - 1) / 2.0) * 0.34,
			y + 1.25 if show.dim() == 1 else maxf(e.high.y, y) + 0.45,
			s.core.position.z + 0.6
		)
		var on := i < left and s.here > 0.5
		pip.shine(Look.ease_to(pip.tint.a, (0.9 if now else 0.4) if on else 0.0, 14, dt))
