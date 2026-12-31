class_name CockpitCompass
extends Node3D
## A round compass, facing +Z. Straight up is where the mech looks. The card with the letters turns, and an arrow points to a place.

@export var nodCard: Node3D
@export var nodArrow: Node3D
@export var lblPlace: Label3D


## vc3To is the way from the mech to the place, fltYaw where the mech looks, in radians to the left from north.
func show_way(fltYaw: float, strPlace: String, vc3To: Vector3) -> void:
	nodCard.rotation.z = -fltYaw
	nodArrow.visible = strPlace != ""
	lblPlace.visible = strPlace != ""
	nodArrow.rotation.z = atan2(-vc3To.x, -vc3To.z) - fltYaw
	var strText: String = "%s %.0f m" % [strPlace, Vector2(vc3To.x, vc3To.z).length()]
	if lblPlace.text != strText:
		lblPlace.text = strText
