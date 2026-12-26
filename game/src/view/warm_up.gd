class_name WarmUp
extends Node3D
## Draws one speck with every shader while the opening shade is still up. A phone puts a
## shader together the first time something wears it, and that must not happen mid-step.

const FROM := "res://shaders/"
## Pictures to stay for: one to put them together, one to be sure.
var _left := 3


func _init(rig: Camera3D) -> void:
	var q := Settings.quality()
	Look.weigh(q.lite, q.full)
	for file in ResourceLoader.list_directory(FROM):
		if file.ends_with(".gdshader"):
			var name_ := file.get_basename()
			var weighed := name_.begins_with("real_") or name_.begins_with("place_")
			var from: Shader = Look.shader(name_) if weighed else load(FROM + file)
			if from.get_mode() == Shader.MODE_SPATIAL:
				_add(Look.material(from))
	rig.add_child(self)
	position.z = -4


## Alone and in a crowd, since those are two different programs to the graphics chip.
func _add(look: Material) -> void:
	var speck := QuadMesh.new()
	speck.size = Vector2(0.02, 0.02)
	speck.material = look
	var alone := MeshInstance3D.new()
	alone.mesh = speck
	add_child(alone)
	var crowd := MultiMeshInstance3D.new()
	crowd.multimesh = MultiMesh.new()
	crowd.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	crowd.multimesh.mesh = speck
	crowd.multimesh.instance_count = 1
	crowd.multimesh.set_instance_transform(0, Transform3D.IDENTITY)
	add_child(crowd)


func _process(_delta: float) -> void:
	_left -= 1
	if _left == 0:
		queue_free()
