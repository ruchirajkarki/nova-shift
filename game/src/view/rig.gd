class_name Rig
extends Camera3D
## The camera: level with the line, square to the page, leaning in from above in the Deep.

## Room kept clear for the buttons, as shares of the picture: top, bottom, side.
var top := 0.12
var bottom := 0.2
var side := 0.05
## Pushes the room to the right by this share, away from a menu on the left.
var push := 0.0
## Cells to show around him in a place too big for one picture, or 0 for all of the room.
var span := 0.0
## How far the camera is from the room.
var away := 40.0

var _lift := 0.0
var _swing := 0.0
var _low := Vector3.ZERO
var _high := Vector3.ZERO
var _fresh := true


func _init() -> void:
	fov = 26
	near = 1
	far = 900


## Go straight there next time.
func cut() -> void:
	_fresh = true


func follow(show: Show, dt: float, aspect: float) -> void:
	var d := show.dim()
	var state := show.state
	var size := show.room.size
	var line := 2 if Rules.line_axis(state.turn) else 0
	var deep := d >= 3
	var k := 1.0 if _fresh or show.still else 1 - exp(-5.2 * dt)
	var rows := show.in_rows()
	_lift = lerpf(_lift, ((0.85 if span else (0.72 if rows else 0.62)) if deep else (0.1 if d == 2 else 0.0)) + (show.lean.y if deep else 0.0), k)
	_swing = lerpf(_swing, ((-0.1 if rows else -0.34) + show.lean.x) if deep else 0.0, k)
	var turned := show.angle() + _swing

	# What has to be in the picture.
	var part := show.stage().part
	var low := Vector3(part.from.x - 0.5, part.from.y - 0.5, part.from.z - 0.5)
	var high := Vector3(part.to.x + 0.5, part.to.y + 0.5, part.to.z + 0.5)
	if d == 1:
		low.y = state.at.y - 2.4
		high.y = state.at.y + 2.4
	if deep:
		# Empty air above the walls doesn't need a place in the picture.
		high.y = minf(high.y, (high.y if show.is_roofed() else 3.6) if show.by_rows() else 5.5)
	else:
		var other := 2 - line
		low[other] = state.at[other] - 0.4
		high[other] = low[other] + 0.8
	if span:
		for axis in [0, 2] if deep else [line]:
			var wide := Show.STRIP if rows and axis != line else span
			low[axis] = show.at[axis] - wide / 2
			high[axis] = show.at[axis] + wide / 2
		low.y = show.at.y - (2.5 if rows else 3.0)
		high.y = show.at.y + (1.5 if rows else 4.0)
	var half := tan(deg_to_rad(fov) / 2)
	_low = _low.lerp(low, k)
	_high = _high.lerp(high, k)

	var back := Vector3(sin(turned) * cos(_lift), sin(_lift), cos(turned) * cos(_lift))
	var across := Vector3(cos(turned), 0, -sin(turned))
	var up := back.cross(across)
	# All the rows of an open room, from the first to the last.
	var start := show.rise(show.first)
	var last := show.rise(show.rows_seen() - 1)
	var middle := (_low + _high + last) / 2 + start
	var sx := half * aspect * (1 - side * 2 - absf(push))
	var sy := half * (1 - top - bottom)
	var reach := 4.0
	for i in 16 if show.by_rows() else 8:
		var c := Vector3(
			_high.x if i & 1 else _low.x, _high.y if i & 2 else _low.y, _high.z if i & 4 else _low.z
		) - middle + start + (last if i & 8 else Vector3.ZERO)
		var z := c.dot(back)
		reach = maxf(reach, maxf(absf(c.dot(across)) / sx + z, absf(c.dot(up)) / sy + z))
	away = reach if _fresh else lerpf(away, reach, k)
	_fresh = false
	# Leaning a little towards him keeps the picture alive without losing the room.
	var aim := middle.lerp(show.spot(), 0.0 if rows else 0.06 if deep else 0.03)
	aim += up * ((top - bottom) * half * away)
	aim -= across * (push * half * aspect * away)
	var from := aim + back * away
	if show.shake > 0:
		var s := show.shake * show.shake * 0.28
		from += across * (sin(show.time * 61) * s) + up * (cos(show.time * 53) * s)
	transform = Transform3D(Basis(across, up, back), from)
