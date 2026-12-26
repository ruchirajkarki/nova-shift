class_name Look
extends RefCounted
## How Nova Shift looks: warm black space, pale stone, smoked glass, and one warm living
## light. Colour always means something: ember is Nova, mint the way out, amber keys, rose
## a guardian's light, chalk what you can't touch yet.

const SPACE := Color("0b0c0a")
const STONE := Color("cfc8b8")
const GUARDIAN := Color("4a3a3c")
const EMBER := Color("ff7a2f")
const GLOW := Color("ffb46b")
const EYE := Color("fff1d6")
const MINT := Color("a9ecc9")
const AMBER := Color("f0b545")
const ROSE := Color("f0647c")
const CHALK := Color("e9e6da")

## How each world is lit and built: the light from above and below, its sun, its stone, its
## glass, its air, and what stands all round it.
class Place:
	var above: Color
	var below: Color
	var sun: Color
	var stone: Color
	var glass: Color
	var air: Color
	var around: Texture2D
	## The real place this chapter is in, or nothing where rooms still float in a picture.
	var scenery := ""

	func _init(name: String, a: String, b: String, light: String, s: String, g: String, far: String) -> void:
		around = load("res://art/real/around-%s.webp" % name)
		above = Color(a)
		below = Color(b)
		sun = Color(light)
		stone = Color(s)
		glass = Color(g)
		air = Color(far)

	static func real(name: String, a: String, b: String, light: String, s: String, g: String) -> Place:
		var made := Place.new("open", a, b, light, s, g, a)
		made.scenery = name
		made.around = load("res://art/places/%s-around.webp" % name)
		return made


## Where a room is: in the real place of its chapter, or in the picture of its world.
static func place(room: Room) -> Place:
	if room.chapter == 4 and room.world == 3:
		return Place.real("court", "b4c8ea", "a89a86", "fff0d6", "fff0da", "6cc2a8")
	return world(room.world)


static func world(number: int) -> Place:
	match number:
		1:
			return Place.new("line", "c9b7a2", "2a1c18", "ffd9ae", "a89c94", "8d8378", "3a2015")
		2:
			return Place.new("flat", "f3e6cd", "274058", "fff3df", "ffffff", "9fc0cc", "29506c")
		3:
			return Place.new("deep", "e8f2e2", "174440", "fff6e0", "cfdccb", "8fd0bd", "1b4a42")
	return Place.new("open", "e6e0f0", "3a3a5c", "ffe2bd", "f4ece6", "b9c4ee", "5c5878")


## True where the picture has to be light: no bumps, no mirrors.
static var lite := false
## True where there is power to spare: polished floors.
static var full := false
static var _shaders := {}


## How heavy a picture may be.
static func weigh(is_lite: bool, is_full: bool) -> void:
	lite = is_lite
	full = is_full


## One of the sculpted look's shaders, in full or without what a slow phone can't carry.
static func shader(name: String) -> Shader:
	var level := "LITE" if lite else ("FULL" if full else "")
	var key := name + level
	if not _shaders.has(key):
		var from: Shader = load("res://shaders/%s.gdshader" % name)
		if lite or full and "FULL" in from.code:
			var code := from.code
			var line := code.find("\n", code.find("shader_type"))
			from = Shader.new()
			from.code = code.insert(line, "\n#define " + level)
		_shaders[key] = from
	return _shaders[key]


static func real(name: String, values := {}) -> ShaderMaterial:
	return material(shader("real_" + name), values)


## With the pictures of one sculpture or one stuff.
static func skinned(name: String, pictures: String, values := {}) -> ShaderMaterial:
	var m := real(name, values)
	m.set_shader_parameter("skin", load("res://art/real/%s-skin.webp" % pictures))
	m.set_shader_parameter("lines", load("res://art/real/%s-lines.webp" % pictures))
	return m


const FRAME_SHADER := preload("res://shaders/frame.gdshader")
const HALO_SHADER := preload("res://shaders/halo.gdshader")
const GLOW_SHADER := preload("res://shaders/glow.gdshader")


static func ease_to(now: float, goal: float, speed: float, dt: float) -> float:
	return goal + (now - goal) * exp(-speed * dt)


static func material(from: Shader, values := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = from
	for key: String in values:
		m.set_shader_parameter(key, values[key])
	return m


static func mesh(shape: Mesh, look: Material, shadow := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = look
	node.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	return node


static func glow(color: Color, power := 1.0) -> ShaderMaterial:
	return material(GLOW_SHADER, {"tint": color, "power": power})


## A patch of light that always faces the camera.
class Halo extends MeshInstance3D:
	var tint: Color

	func _init(color: Color, size := 1.0, strength := 1.0) -> void:
		mesh = Shapes.quad()
		tint = Color(color, strength)
		material_override = Look.material(HALO_SHADER, {"tint": tint})
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sorting_offset = 2.0
		scale = Vector3.ONE * size

	func shine(strength: float) -> void:
		visible = strength > 0.01
		if absf(tint.a - strength) < 0.002:
			return
		tint.a = strength
		(material_override as ShaderMaterial).set_shader_parameter("tint", tint)
