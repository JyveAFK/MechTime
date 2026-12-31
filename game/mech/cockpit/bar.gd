class_name CockpitBar
extends Node3D
## A bar that shows how full something is, facing +Z, with a lamp that lights up when it is nearly empty.

## Scaled along x from its left end: 1 = full.
@export var nodFill: Node3D
@export var nodLamp: Node3D
## The lamp comes on below this.
@export_range(0.0, 1.0) var fltLow: float = 0.2

var fltValue: float = 1.0


func _process(_fltDelta: float) -> void:
	nodFill.scale.x = maxf(fltValue, 0.001)
	nodLamp.visible = fltValue < fltLow
