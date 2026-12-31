class_name CockpitDial
extends Node3D
## A round gauge with a needle, facing +Z. It draws its own marks and numbers, so a new dial only needs these exports.

@export var strTitle: String = ""
@export var fltMost: float = 60.0
## A number on the dial at every one of these.
@export var fltEach: float = 10.0
@export var fltRadius: float = 0.085
## Turns about its middle: 0 = straight up.
@export var nodNeedle: Node3D
## What the marks are made of.
@export var matMark: Material

## What it shows. The needle glides there, and stops at the end of the scale.
var fltValue: float = 0.0

const _FLT_SWEEP: float = deg_to_rad(135.0) # The needle goes this far to each side.
const _FLT_GLIDE: float = 10.0


func _ready() -> void:
	nodNeedle.rotation.z = _FLT_SWEEP
	var intMarks: int = roundi(fltMost / fltEach) * 2
	for intMark: int in intMarks + 1:
		var fltAngle: float = _angle(float(intMark) * fltEach * 0.5)
		var bolNumber: bool = intMark % 2 == 0
		var mshMark: BoxMesh = BoxMesh.new()
		mshMark.size = Vector3(0.0025, 0.012 if bolNumber else 0.006, 0.001)
		mshMark.material = matMark
		var nodMark: MeshInstance3D = MeshInstance3D.new()
		nodMark.mesh = mshMark
		nodMark.rotation.z = fltAngle
		nodMark.position = Vector3.UP.rotated(Vector3.BACK, fltAngle) * (fltRadius * 0.95 - mshMark.size.y * 0.5) + Vector3.BACK * 0.003
		add_child(nodMark)
		if bolNumber:
			_write("%d" % roundi(float(intMark) * fltEach * 0.5), Vector3.UP.rotated(Vector3.BACK, fltAngle) * fltRadius * 0.7, 28)
	_write(strTitle, Vector3(0.0, -fltRadius * 0.62, 0.0), 24)


func _process(fltDelta: float) -> void:
	nodNeedle.rotation.z = lerpf(nodNeedle.rotation.z, _angle(clampf(fltValue, 0.0, fltMost)), 1.0 - exp(-_FLT_GLIDE * fltDelta))


func _angle(fltAt: float) -> float:
	return lerpf(_FLT_SWEEP, -_FLT_SWEEP, fltAt / fltMost)


func _write(strText: String, vc3Place: Vector3, intSize: int) -> void:
	var lblText: Label3D = Label3D.new()
	lblText.text = strText
	lblText.font_size = intSize * 2
	lblText.outline_size = 0
	lblText.pixel_size = 0.00025
	lblText.modulate = Color(1.0, 0.82, 0.5)
	lblText.position = vc3Place + Vector3.BACK * 0.004
	add_child(lblText)
