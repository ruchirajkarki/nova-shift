class_name Shades
extends SubViewport
## The shadows that walls throw on a floor, drawn into a small picture whenever one of the
## walls has moved, so that the floor only has to look them up.

## Points for each cell.
const FINE := 14
const MOST := 24

var part: Vector4
var _look := Look.material(preload("res://shaders/shades.gdshader"))
var _told := 0


func _init(ground: Vector4) -> void:
	part = Vector4(ground.x, ground.y, ground.z - ground.x, ground.w - ground.y)
	size = Vector2i(ceili(part.z * FINE), ceili(part.w * FINE)).clamp(Vector2i.ONE * 8, Vector2i.ONE * 1024)
	disable_3d = true
	render_target_update_mode = SubViewport.UPDATE_ONCE
	var sheet := ColorRect.new()
	sheet.material = _look
	sheet.size = size
	add_child(sheet)
	_look.set_shader_parameter("shaded", part)


## Where every wall is now. `dark` is how much light each keeps off.
func draw(lows: PackedVector3Array, highs: PackedVector3Array, dark: PackedFloat32Array) -> void:
	var told := hash([lows, highs, dark])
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
	render_target_update_mode = SubViewport.UPDATE_ONCE
