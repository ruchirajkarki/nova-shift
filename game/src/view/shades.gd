class_name Shades
extends SubViewport
## The shadows that walls throw on a floor, drawn into a small picture whenever one of the
## walls has moved, so that the floor only has to look them up.

## Points for each cell, and fewer where there are more cells to draw.
const FINE := 14.0
const MOST := 24
const ORBS := 3

var part: Vector4
var _look := Look.material(preload("res://shaders/shades.gdshader"))
var _told := 0


func _init(ground: Vector4) -> void:
	part = Vector4(ground.x, ground.y, ground.z - ground.x, ground.w - ground.y)
	var fine := FINE if part.z * part.w < 300 else 10.0
	size = Vector2i(ceili(part.z * fine), ceili(part.w * fine)).clamp(Vector2i.ONE * 8, Vector2i.ONE * 1024)
	disable_3d = true
	render_target_update_mode = SubViewport.UPDATE_ONCE
	var sheet := ColorRect.new()
	sheet.material = _look
	sheet.size = size
	add_child(sheet)
	_look.set_shader_parameter("shaded", part)


## Where every wall is now, and the floor they stand on. `dark` is how much light each keeps off.
## `orbs` are the balls as they are cut here: where each is, and how large.
func draw(lows: PackedVector3Array, highs: PackedVector3Array, dark: PackedFloat32Array, foot: Vector4,
		orbs: PackedVector4Array) -> void:
	var told := hash([lows, highs, dark, foot, orbs])
	if told == _told:
		return
	_told = told
	var many := mini(MOST, lows.size())
	lows.resize(MOST)
	highs.resize(MOST)
	dark.resize(MOST)
	_look.set_shader_parameter("lows", lows)
	_look.set_shader_parameter("highs", highs)
	_look.set_shader_parameter("dark", dark)
	_look.set_shader_parameter("many", many)
	_look.set_shader_parameter("foot", foot)
	orbs.resize(ORBS)
	_look.set_shader_parameter("orbs", orbs)
	render_target_update_mode = SubViewport.UPDATE_ONCE
