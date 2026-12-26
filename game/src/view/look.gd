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
	## What it is built of, or nothing where it is a photograph.
	var scenery := ""
	var picture: Texture2D
	## What its walls are laid from, and the light of the hour on them.
	var kit := "court"
	var walls := Color.WHITE
	## How much of the way round that picture goes, in degrees, where one looks down on it.
	var wide := 360.0

	func _init(name: String, a: String, b: String, light: String, s: String, g: String) -> void:
		around = load("res://art/places/%s-around.webp" % name)
		above = Color(a)
		below = Color(b)
		sun = Color(light)
		stone = Color(s)
		glass = Color(g)
		air = below

	## Built, and walked round by the camera.
	static func built(name: String, a: String, b: String, light: String, s: String, g: String) -> Place:
		var made := Place.new(name, a, b, light, s, g)
		made.scenery = name
		return made

	## Only ever seen from one side, or from high above, so a photograph of it is enough.
	static func photo(name: String, a: String, b: String, light: String, s: String, g: String, round_ := 360.0) -> Place:
		var made := Place.new(name, a, b, light, s, g)
		made.picture = load("res://art/places/%s.webp" % name)
		made.wide = round_
		return made


	func laid(from: String, tint := "ffffff") -> Place:
		kit = from
		walls = Color(tint)
		return self


## What belongs to each kind of stone: what lies in its joints, how it looks sawn through, and
## the raw rock under it. Tints for the pictures "cut" and "rock".
const KITS := {
	"court": {"rough": false, "fill": Color("9c8a75"), "cut": Color("fff6ea"), "rock": Color("fff0d8")},
	"forest": {"rough": true, "fill": Color("4d5a2c"), "cut": Color("bfc6c2"), "rock": Color("dfe8d8")},
	"beach": {"rough": true, "fill": Color(0.60, 0.62, 0.64), "cut": Color("9caab8"), "rock": Color("b8cbe0")},
	"snow": {"rough": true, "fill": Color(1.25, 1.42, 1.70), "cut": Color("b0b6c6"), "rock": Color("bccbe6")},
}


## Where a chapter is. In this order: light from above, light from below, sun, stone, glass.
static func place(chapter: int) -> Place:
	match chapter:
		0:
			return Place.photo("desert", "d9b79a", "4a2c1c", "ffc98f", "e6c9a2", "a99a86").laid("court", "f2d2a6")
		1:
			return Place.photo("desert-dusk", "8f86b4", "3a2430", "d8a67c", "b9a08c", "8b84a6").laid("court", "cdb09a")
		2:
			return Place.photo("forest", "dfe6c4", "33402a", "fff0c4", "c6c8ae", "9cc4ac").laid("forest")
		3:
			return Place.photo("forest-mist", "c4d6dc", "2c3c40", "d2e0e2", "a9b4ae", "9ec4cc").laid("forest", "e4ecec")
		4:
			return Place.built("court", "b4c8ea", "a89a86", "fff0d6", "fff0da", "6cc2a8").laid("court")
		5:
			return Place.built("court-evening", "8f97cf", "7d5c58", "9a86a0", "f0dcc6", "86b9c8").laid("court", "f0dfd0")
		6:
			return Place.photo("beach", "cfe2f2", "5a5a50", "fff1dc", "c9ccd0", "8fc6d0", 180).laid("beach")
		7:
			return Place.photo("beach-storm", "9fabb8", "33383e", "ffcf9c", "a9b0ba", "9ab4c0", 180).laid("beach", "e6e8ec")
		8:
			return Place.photo("snow", "cfe0fa", "6d7c98", "ffe6c6", "c4c9d2", "9cc8e6", 180).laid("snow")
	return Place.photo("snow-night", "7fa6b8", "1c3040", "b4c8e6", "a4b0c0", "86c4c8").laid("snow", "dfe6f0")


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
