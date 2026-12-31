class_name PadMarker
extends Node3D
## A tall light on a pad, with its name, so that it can be found from afar. For the test walker; the cockpit's compass takes over later.

@export var strName: String = "":
	set(strValue):
		strName = strValue
		if is_node_ready():
			lblName.text = strName
@export var lblName: Label3D


func _ready() -> void:
	lblName.text = strName
