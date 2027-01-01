class_name MechArms
extends Node3D
## All the arms of a mech: finds out what the pilot looks at, turns the guns that way a little late, and does the firing and punching that
## the mech's orders ask for. What they feel like is said with signals, for the cockpit and the gamepad.

signal fired(bolLeft: bool)
signal swung(bolLeft: bool, bolPowered: bool)
## A fist hit something, or the ground.
signal fist_landed(bolLeft: bool, bolPowered: bool)

@export var nodMech: Mech
@export var nodGunLeft: GunArm
@export var nodGunRight: GunArm
@export var nodCraneLeft: CraneArm
@export var nodCraneRight: CraneArm
@export var nodCrosshair: Crosshair

## How far away the crosshair looks for something to aim at.
const _FLT_FAR: float = 300.0
## The guns don't cross their aim closer than this.
const _FLT_NEAR: float = 5.0

## What the pilot looks at, or null.
var objLook: Hit = null
var _fltDistance: float = _FLT_FAR
# Where the guns point: yaw and pitch, like the orders.
var _fltYaw: float = 0.0
var _fltPitch: float = 0.0


func _ready() -> void:
	# The mech has no body yet, and the arms alone would throw an odd shadow.
	hide_shadows(self)
	show_plates(0)
	nodMech.started.connect(_on_started)


static func hide_shadows(nodAny: Node) -> void:
	for nodPart: Node in nodAny.find_children("*", "GeometryInstance3D", true, false):
		(nodPart as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The plates of the armour upgrade: the nodes in the groups "plates_1" to "plates_3", up to this step.
func show_plates(intSteps: int) -> void:
	for nodPart: Node in find_children("*", "MeshInstance3D", true, false):
		for intStep: int in range(1, 4):
			if nodPart.is_in_group("plates_%d" % intStep):
				(nodPart as MeshInstance3D).visible = intStep <= intSteps


func _on_started() -> void:
	_fltYaw = nodMech.objOrders.fltYaw
	_fltPitch = nodMech.objOrders.fltPitch
	for nodGun: GunArm in [nodGunLeft, nodGunRight]:
		nodGun.let_go()
	for nodCrane: CraneArm in [nodCraneLeft, nodCraneRight]:
		nodCrane.let_go()


func _physics_process(fltDelta: float) -> void:
	if not nodMech.is_physics_processing() or nodMech.nodBattle == null:
		return
	var objOrders: MechOrders = nodMech.objOrders
	var resStats: MechStats = nodMech.resStats
	var vc3Eyes: Vector3 = nodMech.objMover.vc3Position + Vector3.UP * resStats.fltEyeHeight
	var vc3Look: Vector3 = _way(objOrders.fltYaw, objOrders.fltPitch)
	objLook = nodMech.nodBattle.find_hit(vc3Eyes, vc3Eyes + vc3Look * _FLT_FAR)
	_fltDistance = _FLT_FAR if objLook == null else vc3Eyes.distance_to(objLook.vc3Place)
	if nodGunLeft.step(fltDelta, objOrders.bolFireLeft, get_gun_aim(), nodMech):
		fired.emit(true)
	if nodGunRight.step(fltDelta, objOrders.bolFireRight, get_gun_aim(), nodMech):
		fired.emit(false)
	if objOrders.bolPunchLeft:
		objOrders.bolPunchLeft = false
		nodCraneLeft.ask()
	if objOrders.bolPunchRight:
		objOrders.bolPunchRight = false
		nodCraneRight.ask()
	var vc3Goal: Vector3 = Vector3.UP * resStats.fltEyeHeight + _way(0.0, objOrders.fltPitch) * minf(_fltDistance, resStats.fltPunchReach)
	_step_crane(nodCraneLeft, true, objOrders.bolHoldLeft, vc3Goal, fltDelta)
	_step_crane(nodCraneRight, false, objOrders.bolHoldRight, vc3Goal, fltDelta)


func _step_crane(nodCrane: CraneArm, bolLeft: bool, bolHeld: bool, vc3Goal: Vector3, fltDelta: float) -> void:
	var bolStruck: bool = nodCrane.intState == CraneArm.State.STRIKE
	var objHitArray: Array[Hit] = nodCrane.step(fltDelta, bolHeld, vc3Goal, nodMech)
	if not bolStruck and nodCrane.intState == CraneArm.State.STRIKE:
		swung.emit(bolLeft, nodCrane.bolPowered)
	for objHit: Hit in objHitArray:
		nodMech.crush(objHit)
	if not objHitArray.is_empty():
		fist_landed.emit(bolLeft, nodCrane.bolPowered)


func _process(fltDelta: float) -> void:
	if nodMech.objMover == null:
		return
	# They catch up quickly and never fall far behind, so a fast turn feels heavy but stays usable.
	var resStats: MechStats = nodMech.resStats
	var fltPart: float = 1.0 - exp(-fltDelta / maxf(resStats.fltAimLag, 0.001))
	_fltYaw = _follow(_fltYaw, nodMech.objOrders.fltYaw, fltPart)
	_fltPitch = _follow(_fltPitch, nodMech.objOrders.fltPitch, fltPart)
	var vc3Aim: Vector3 = get_gun_aim()
	nodGunLeft.aim_at(vc3Aim)
	nodGunRight.aim_at(vc3Aim)
	var fltDrawn: float = Engine.get_physics_interpolation_fraction()
	nodCraneLeft.draw(fltDrawn)
	nodCraneRight.draw(fltDrawn)
	nodCrosshair.show_aim(_fltDistance, vc3Aim, objLook != null and objLook.nodBody != null, _fltDistance <= resStats.fltPunchReach + resStats.fltFistSize)


## The place that the guns point at.
func get_gun_aim() -> Vector3:
	return nodMech.nodHead.global_position + _way(_fltYaw, _fltPitch) * maxf(_fltDistance, _FLT_NEAR)


func _follow(fltFrom: float, fltTo: float, fltPart: float) -> float:
	var fltMost: float = deg_to_rad(nodMech.resStats.fltAimBehind)
	return fltTo - clampf(angle_difference(lerp_angle(fltFrom, fltTo, fltPart), fltTo), -fltMost, fltMost)


func _way(fltYaw: float, fltPitch: float) -> Vector3:
	return Basis.from_euler(Vector3(fltPitch, fltYaw, 0.0)) * Vector3.FORWARD
