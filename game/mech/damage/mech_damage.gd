class_name MechDamage
extends Node3D
## Shows on the outside of a mech what it has taken: scratches and burns on the part that was hit, then smoke, then fire, on the side that
## took the most. The marks are Decal nodes that sit on the parts, in their groups: "marks_left" and "marks_right".

@export var nodMech: Mech
@export var nodSmokeLeft: GPUParticles3D
@export var nodSmokeRight: GPUParticles3D
@export var nodFireLeft: GPUParticles3D
@export var nodFireRight: GPUParticles3D
## Smoke comes from the worst side below this part of the armour, and from both below half of it. Fire starts at half of it too.
@export_range(0.0, 1.0) var fltSmoke: float = 0.5
## Damage on one side, for each mark on it.
@export var fltEachMark: float = 6.0
## Smoke and fire.
@export var bolOn: bool = true
## Scratches and burns.
@export var bolMarks: bool = true:
	set(bolValue):
		bolMarks = bolValue
		_show_marks()

var _nodLeftArray: Array[Decal] = []
var _nodRightArray: Array[Decal] = []
var _fltLeft: float = 0.0 # Damage taken on each side.
var _fltRight: float = 0.0


func _ready() -> void:
	for nodMark: Node in nodMech.find_children("*", "Decal", true, false):
		if nodMark.is_in_group("marks_left"):
			_nodLeftArray.append(nodMark as Decal)
		elif nodMark.is_in_group("marks_right"):
			_nodRightArray.append(nodMark as Decal)
	nodMech.nodArmour.hurt.connect(_on_hurt)
	nodMech.started.connect(_on_started)
	_on_started()


func _on_started() -> void:
	_fltLeft = 0.0
	_fltRight = 0.0
	_show_marks()


func _on_hurt(objHit: Hit) -> void:
	if (objHit.vc3Place - nodMech.objMover.vc3Position).rotated(Vector3.UP, -nodMech.objOrders.fltYaw).x < 0.0:
		_fltLeft += objHit.fltDamage
	else:
		_fltRight += objHit.fltDamage
	_show_marks()


func _show_marks() -> void:
	_show_side(_nodLeftArray, _fltLeft)
	_show_side(_nodRightArray, _fltRight)


func _show_side(nodMarkArray: Array[Decal], fltTaken: float) -> void:
	for intMark: int in nodMarkArray.size():
		var fltSeen: float = clampf(fltTaken / fltEachMark - float(intMark), 0.0, 1.0)
		nodMarkArray[intMark].visible = bolMarks and fltSeen > 0.0
		nodMarkArray[intMark].modulate.a = fltSeen


func _process(_fltDelta: float) -> void:
	var fltPart: float = nodMech.nodArmour.fltLeft / nodMech.nodArmour.fltMost
	var bolSmoke: bool = bolOn and fltPart < fltSmoke
	var bolBad: bool = bolOn and fltPart < fltSmoke * 0.5
	var bolLeftWorst: bool = _fltLeft >= _fltRight
	nodSmokeLeft.emitting = bolBad or (bolSmoke and bolLeftWorst)
	nodSmokeRight.emitting = bolBad or (bolSmoke and not bolLeftWorst)
	nodFireLeft.emitting = bolBad and bolLeftWorst
	nodFireRight.emitting = bolBad and not bolLeftWorst
