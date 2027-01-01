class_name Cockpit
extends Node3D
## The room the player sits in: shows the mech's state on its gauges, and moves round the player's eyes to give the mech its weight:
## it dips with every step, sinks on landing, lags behind a turn and shivers under the jetpack. The eyes themselves never move by it,
## for VR.

@export var nodMech: Mech
## What sways. Holds the cockpit's model and the gauges.
@export var nodSway: Node3D
@export var nodSpeed: CockpitDial
@export var nodHeight: CockpitDial
@export var nodFuel: CockpitBar
@export var nodEnergy: CockpitBar
@export var nodArmourBar: CockpitBar
@export var nodCompass: CockpitCompass
## How many shots are left in guns that have rounds.
@export var nodRounds: Node3D
@export var lblRounds: Label3D
## Briefing, map and result, and the line of text on the dashboard.
@export var nodScreen: MissionScreen

@export_group("Weight")
## All swaying, 0 = none.
@export_range(0.0, 2.0) var fltSway: float = 1.0
## How much of looking up and down the cockpit follows. Less than 1 brings the roof or the floor into view.
@export_range(0.0, 1.0) var fltFollow: float = 0.75
@export var fltStepDip: float = 0.16
@export var fltLandDip: float = 0.035
## Metres it hangs back for each metre per second, each second, that the mech speeds up.
@export var fltHangBack: float = 0.0009
## Radians it lags for each radian per second of turning.
@export var fltTurnLag: float = 0.022
## How hard a shot and a landing punch knock it back.
@export var fltShotKick: float = 0.07
@export var fltPunchKick: float = 0.45
## How hard being hit knocks it, for each point of damage.
@export var fltHitKick: float = 0.12
@export var fltShiver: float = 0.0012
## How stiff the springs are, and how soon they come to rest (1 = without swinging past it).
@export var fltStiff: float = 11.0
@export var fltRest: float = 0.55

## Where the compass points, and what it is called. "" = nowhere.
var strPlace: String = ""
var vc3Place: Vector3 = Vector3.ZERO
## Metres to go by the way through the valley, or below 0 to show how far it is in a straight line.
var fltPlaceAway: float = -1.0

const _FLT_MOST: float = 0.07 # Metres it can sway, so that nothing comes too close to the eyes.
const _FLT_MOST_TURN: float = 0.09

var _vc3Off: Vector3 = Vector3.ZERO
var _vc3OffSpeed: Vector3 = Vector3.ZERO
var _vc3Tilt: Vector3 = Vector3.ZERO
var _vc3TiltSpeed: Vector3 = Vector3.ZERO
var _vc3SpeedBefore: Vector3 = Vector3.ZERO
var _vc3Pull: Vector3 = Vector3.ZERO
var _fltYawBefore: float = 0.0
var _fltTime: float = 0.0


func _ready() -> void:
	# The sun's shadows reach across the valley, so they are far too coarse for a room this small. Cliffs still darken it.
	for nodPart: Node in nodSway.find_children("*", "GeometryInstance3D", true, false):
		(nodPart as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodMech.stepped.connect(_on_stepped)
	nodMech.landed.connect(_on_landed)
	nodMech.nodArmour.hurt.connect(_on_hurt)
	nodMech.nodArms.fired.connect(_on_fired)
	nodMech.nodArms.swung.connect(_on_swung)
	nodMech.nodArms.fist_landed.connect(_on_fist_landed)


func _process(fltDelta: float) -> void:
	if nodMech.objMover == null:
		return
	# A long frame is taken in small parts, or the springs would fly apart.
	fltDelta = minf(fltDelta, 0.1)
	var fltTurned: float = angle_difference(_fltYawBefore, nodMech.objOrders.fltYaw) / maxf(fltDelta, 0.0001)
	_fltYawBefore = nodMech.objOrders.fltYaw
	var vc3Hang: Vector3 = -_vc3Pull * fltHangBack
	var vc3Lag: Vector3 = Vector3(-vc3Hang.y * 0.5, -fltTurned * fltTurnLag, -vc3Hang.x * 0.8)
	var intParts: int = ceili(fltDelta / 0.008)
	for intPart: int in intParts:
		var fltPart: float = fltDelta / float(intParts)
		_vc3OffSpeed += ((vc3Hang - _vc3Off) * fltStiff * fltStiff - _vc3OffSpeed * 2.0 * fltRest * fltStiff) * fltPart
		_vc3Off = (_vc3Off + _vc3OffSpeed * fltPart).limit_length(_FLT_MOST)
		_vc3TiltSpeed += ((vc3Lag - _vc3Tilt) * fltStiff * fltStiff - _vc3TiltSpeed * 2.0 * fltRest * fltStiff) * fltPart
		_vc3Tilt = (_vc3Tilt + _vc3TiltSpeed * fltPart).limit_length(_FLT_MOST_TURN)
	var vc3Shiver: Vector3 = Vector3.ZERO
	if nodMech.bolJetOn:
		_fltTime += fltDelta
		vc3Shiver = Vector3(sin(_fltTime * 83.0), sin(_fltTime * 107.0 + 1.0), 0.0) * fltShiver
	rotation.x = nodMech.objOrders.fltPitch * fltFollow
	nodSway.position = (_vc3Off + vc3Shiver) * fltSway
	nodSway.rotation = _vc3Tilt * fltSway
	_show_gauges()


## How hard the mech is speeding up or braking, seen from the cockpit. Read once each physics step, when its speed changes.
func _physics_process(fltDelta: float) -> void:
	if nodMech.objMover == null:
		return
	var vc3Speed: Vector3 = nodMech.objMover.vc3Velocity
	var vc3Now: Vector3 = ((vc3Speed - _vc3SpeedBefore) / fltDelta).limit_length(60.0).rotated(Vector3.UP, -nodMech.objOrders.fltYaw)
	_vc3Pull = _vc3Pull.lerp(vc3Now, 0.3)
	_vc3SpeedBefore = vc3Speed


func _show_gauges() -> void:
	nodSpeed.fltValue = nodMech.objMover.vc3Velocity.length()
	nodHeight.fltValue = nodMech.get_clearance()
	nodFuel.fltValue = nodMech.fltFuel
	nodEnergy.fltValue = nodMech.fltEnergy
	nodArmourBar.fltValue = nodMech.nodArmour.fltLeft / nodMech.nodArmour.fltMost
	_show_rounds()
	nodCompass.show_way(nodMech.objOrders.fltYaw, strPlace, vc3Place - nodMech.position, fltPlaceAway)


func _show_rounds() -> void:
	var nodLeft: GunArm = nodMech.nodArms.nodGunLeft
	var nodRight: GunArm = nodMech.nodArms.nodGunRight
	nodRounds.visible = nodLeft.resGun.intRounds > 0 or nodRight.resGun.intRounds > 0
	if nodRounds.visible:
		MissionScreen.write(lblRounds, "%s   |   %s" % [str(nodLeft.intRounds) if nodLeft.resGun.intRounds > 0 else "-", str(nodRight.intRounds) if nodRight.resGun.intRounds > 0 else "-"])


func _on_stepped(bolLeft: bool) -> void:
	_vc3OffSpeed.y -= fltStepDip
	_vc3TiltSpeed.z += 0.12 if bolLeft else -0.12


func _on_landed(fltSpeed: float) -> void:
	_vc3OffSpeed.y -= minf(fltSpeed, 40.0) * fltLandDip
	_vc3TiltSpeed.x -= minf(fltSpeed, 40.0) * 0.012


func _on_hurt(objHit: Hit) -> void:
	var vc3Way: Vector3 = objHit.vc3Way.rotated(Vector3.UP, -nodMech.objOrders.fltYaw)
	var fltKick: float = minf(objHit.fltDamage * fltHitKick, 1.2)
	_vc3OffSpeed += Vector3(vc3Way.x, 0.2, vc3Way.z) * fltKick
	_vc3TiltSpeed += Vector3(vc3Way.z, 0.0, -vc3Way.x) * fltKick


func _on_fired(bolLeft: bool) -> void:
	_vc3OffSpeed.z += fltShotKick
	_vc3TiltSpeed.y += fltShotKick * (0.6 if bolLeft else -0.6)


func _on_swung(bolLeft: bool, _bolPowered: bool) -> void:
	_vc3OffSpeed.z -= fltPunchKick * 0.4
	_vc3TiltSpeed.y -= fltPunchKick * (0.5 if bolLeft else -0.5)


func _on_fist_landed(bolLeft: bool, bolPowered: bool) -> void:
	var fltKick: float = fltPunchKick * (2.0 if bolPowered else 1.0)
	_vc3OffSpeed.z += fltKick
	_vc3TiltSpeed.y += fltKick * (0.7 if bolLeft else -0.7)
