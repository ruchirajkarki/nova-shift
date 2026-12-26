class_name Repeater
extends Node
## A press is always exactly one step. Holding repeats it.

signal step(way: int)

const FIRST := 0.2
const NEXT := 0.135

var now := -1
var _left := 0.0


func hold(way: int) -> void:
	if way == now:
		return
	var moving := now >= 0
	now = way
	if way < 0:
		return
	_left = NEXT if moving else FIRST
	step.emit(way)


func _process(delta: float) -> void:
	if now < 0:
		return
	_left -= minf(delta, NEXT)
	if _left <= 0:
		_left += NEXT
		step.emit(now)
