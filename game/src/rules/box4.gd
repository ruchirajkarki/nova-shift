class_name Box4
extends RefCounted
## A box on the grid, both corners included. Axes: 0 left and right, 1 up and down,
## 2 near and far (bigger is nearer), 3 the hidden one.

var from: Vector4i
var to: Vector4i


func _init(a := Vector4i.ZERO, b := Vector4i.ZERO) -> void:
	from = a
	to = b


func touches(o: Box4) -> bool:
	return (
		from.x <= o.to.x and o.from.x <= to.x
		and from.y <= o.to.y and o.from.y <= to.y
		and from.z <= o.to.z and o.from.z <= to.z
		and from.w <= o.to.w and o.from.w <= to.w
	)


func holds(p: Vector4i) -> bool:
	return (
		from.x <= p.x and p.x <= to.x
		and from.y <= p.y and p.y <= to.y
		and from.z <= p.z and p.z <= to.z
		and from.w <= p.w and p.w <= to.w
	)
