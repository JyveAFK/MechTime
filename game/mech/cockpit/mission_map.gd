class_name MissionMap
extends Node3D
## A small map of the valley from above, north up: its route as dots, the pads, the nests that still stand, and the mech.

@export var nodDots: MultiMeshInstance3D
## Points up when the mech looks north.
@export var nodMech: Node3D
@export var lblNameArray: Array[Label3D] = []
## How big it may get, in metres.
@export var vc2Size: Vector2 = Vector2(0.3, 0.42)
@export var colRoute: Color = Color(0.45, 0.4, 0.3)
@export var colPad: Color = Color(0.3, 0.85, 0.95)
@export var colNest: Color = Color(0.9, 0.25, 0.12)

const _INT_BETWEEN: int = 3 # Dots for each point of the route.

var _fltScale: float = 0.0
var _vc2Middle: Vector2 = Vector2.ZERO
var _nodNests: Node = null
var _intFirstNest: int = 0


func lay_out(resValley: ValleySettings, nodNests: Node) -> void:
	_nodNests = nodNests
	var vc2RouteArray: PackedVector2Array = resValley.vc2RouteArray
	var rctAll: Rect2 = Rect2(vc2RouteArray[0], Vector2.ZERO)
	for vc2Point: Vector2 in vc2RouteArray:
		rctAll = rctAll.expand(vc2Point)
	_vc2Middle = rctAll.get_center()
	_fltScale = minf(vc2Size.x / rctAll.size.x, vc2Size.y / rctAll.size.y)
	var intRoute: int = (vc2RouteArray.size() - 1) * _INT_BETWEEN
	_intFirstNest = intRoute + resValley.resPadArray.size()
	nodDots.multimesh.instance_count = _intFirstNest + nodNests.get_child_count()
	for intDot: int in intRoute:
		var fltAt: float = float(intDot) / float(_INT_BETWEEN)
		var intPoint: int = floori(fltAt)
		_put_dot(intDot, vc2RouteArray[intPoint].lerp(vc2RouteArray[intPoint + 1], fltAt - float(intPoint)), 0.004, colRoute)
	for intPad: int in resValley.resPadArray.size():
		var resPad: ValleyPad = resValley.resPadArray[intPad]
		_put_dot(intRoute + intPad, resPad.vc2Place, 0.013, colPad)
		if intPad < lblNameArray.size():
			lblNameArray[intPad].text = resPad.strName
			lblNameArray[intPad].position = _on_map(resPad.vc2Place) + Vector3(-0.014, 0.0, 0.001)


func show_mech(vc3Place: Vector3, fltYaw: float) -> void:
	nodMech.position = _on_map(Vector2(vc3Place.x, vc3Place.z)) + Vector3(0.0, 0.0, 0.002)
	nodMech.rotation.z = fltYaw
	for intNest: int in _nodNests.get_child_count():
		var nodNest: InsectNest = _nodNests.get_child(intNest) as InsectNest
		_put_dot(_intFirstNest + intNest, Vector2(nodNest.global_position.x, nodNest.global_position.z), 0.01 if nodNest.bolStanding else 0.0001, colNest)


func _put_dot(intDot: int, vc2Place: Vector2, fltSize: float, colDot: Color) -> void:
	nodDots.multimesh.set_instance_transform(intDot, Transform3D(Basis.from_scale(Vector3(fltSize, fltSize, 1.0)), _on_map(vc2Place)))
	nodDots.multimesh.set_instance_color(intDot, colDot)


func _on_map(vc2Place: Vector2) -> Vector3:
	return Vector3(vc2Place.x - _vc2Middle.x, _vc2Middle.y - vc2Place.y, 0.0) * _fltScale
