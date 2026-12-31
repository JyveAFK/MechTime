class_name CockpitDamage
extends Node3D
## What the pilot sees of the damage: a red light on the side of every hit, then the glass cracks, sparks fly from the dashboard, and in the
## end gauges drop out and smoke rises. The armour bar always works. Sits under the cockpit's Sway.

@export var nodCockpit: Cockpit
## One after the other, the worse it gets. Each has the crack shader.
@export var nodCrackArray: Array[MeshInstance3D] = []
@export var nodSparks: GPUParticles3D
@export var nodSparkLight: OmniLight3D
@export var nodSmoke: GPUParticles3D
## Moves to the side that was hit.
@export var nodHitLight: OmniLight3D
## Lights the cockpit all the time, and falters when it is bad.
@export var nodLamp: OmniLight3D
## Lies over a gauge that has dropped out.
@export var matDead: Material
## Sparks and smoke in the cockpit.
@export var bolOn: bool = true

@export_group("From which part of the armour")
@export_range(0.0, 1.0) var fltCracks: float = 0.6
@export_range(0.0, 1.0) var fltSparks: float = 0.4
@export_range(0.0, 1.0) var fltFailing: float = 0.2

const _FLT_HIT_TIME: float = 0.45
const _FLT_HIT_LIGHT: float = 1.8

var _nodCoverArray: Array[MeshInstance3D] = []
var _fltCoverArray: Array[float] = [] # Seconds that each gauge still is, or stays, as it is.
var _fltHit: float = 0.0
var _fltSparkWait: float = 0.0
var _fltSparkLeft: float = 0.0
var _fltLampLight: float = 0.0


func _ready() -> void:
	_fltLampLight = nodLamp.light_energy
	for nodGauge: Node3D in [nodCockpit.nodSpeed, nodCockpit.nodHeight, nodCockpit.nodCompass]:
		var mshCover: CylinderMesh = CylinderMesh.new()
		mshCover.top_radius = 0.084
		mshCover.bottom_radius = 0.084
		mshCover.height = 0.002
		mshCover.material = matDead
		var nodCover: MeshInstance3D = MeshInstance3D.new()
		nodCover.mesh = mshCover
		nodCover.rotation.x = PI * 0.5
		nodCover.position.z = 0.009
		nodCover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		nodCover.visible = false
		nodGauge.add_child(nodCover)
		_nodCoverArray.append(nodCover)
		_fltCoverArray.append(0.0)
	nodCockpit.nodMech.nodArmour.hurt.connect(_on_hurt)


func _process(fltDelta: float) -> void:
	var fltPart: float = nodCockpit.nodMech.nodArmour.fltLeft / nodCockpit.nodMech.nodArmour.fltMost
	for intCrack: int in nodCrackArray.size():
		# They share what is left below fltCracks, and each spreads over its own share.
		var fltShare: float = fltCracks / float(nodCrackArray.size())
		var fltAmount: float = clampf((fltCracks - fltShare * float(intCrack) - fltPart) / fltShare, 0.0, 1.0)
		nodCrackArray[intCrack].visible = fltAmount > 0.0
		if fltAmount > 0.0:
			nodCrackArray[intCrack].set_instance_shader_parameter("fltAmount", 0.5 + 0.5 * fltAmount)
	_fltHit = maxf(_fltHit - fltDelta, 0.0)
	nodHitLight.visible = _fltHit > 0.0
	nodHitLight.light_energy = _FLT_HIT_LIGHT * _fltHit / _FLT_HIT_TIME
	_run_sparks(fltPart, fltDelta)
	nodSmoke.emitting = bolOn and fltPart < fltFailing
	var bolDead: bool = fltPart <= 0.0
	for intGauge: int in _nodCoverArray.size():
		_fltCoverArray[intGauge] -= fltDelta
		if fltPart >= fltFailing:
			_nodCoverArray[intGauge].visible = false
		elif bolDead:
			_nodCoverArray[intGauge].visible = true
		elif _fltCoverArray[intGauge] <= 0.0:
			_nodCoverArray[intGauge].visible = not _nodCoverArray[intGauge].visible
			_fltCoverArray[intGauge] = randf_range(0.15, 0.5) if _nodCoverArray[intGauge].visible else randf_range(0.4, 2.5)
	nodLamp.light_energy = 0.0 if bolDead else _fltLampLight * (0.5 if fltPart < fltFailing and _nodCoverArray[0].visible else 1.0)


func _run_sparks(fltPart: float, fltDelta: float) -> void:
	_fltSparkWait -= fltDelta
	_fltSparkLeft = maxf(_fltSparkLeft - fltDelta, 0.0)
	if bolOn and fltPart < fltSparks and _fltSparkWait <= 0.0:
		_fltSparkWait = randf_range(0.6, 3.5) * (0.5 + fltPart / fltSparks)
		_fltSparkLeft = 0.12
		nodSparks.position.x = randf_range(-0.6, 0.6)
		nodSparks.restart()
	nodSparkLight.visible = _fltSparkLeft > 0.0
	nodSparkLight.position = nodSparks.position + Vector3(0.0, 0.05, 0.1)


func _on_hurt(objHit: Hit) -> void:
	var vc3Side: Vector3 = objHit.vc3Place - nodCockpit.nodMech.objMover.vc3Position
	vc3Side.y = 0.0
	vc3Side = vc3Side.normalized().rotated(Vector3.UP, -nodCockpit.nodMech.objOrders.fltYaw)
	nodHitLight.position = Vector3(vc3Side.x * 0.62, 0.15, vc3Side.z * 0.55)
	_fltHit = _FLT_HIT_TIME
