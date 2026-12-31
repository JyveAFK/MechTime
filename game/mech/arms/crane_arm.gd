class_name CraneArm
extends Node3D
## A long arm from the mech's back that punches. It is drawn back for as long as the button is held, and strikes when that is let go: a tap
## is a plain punch, and held longer it is powered if there is energy for it. The shoulder, elbow and fist are worked out here, and the three
## models only hang on them. All places are seen from the mech: its feet are the origin and it looks to -Z.

enum State { REST, DRAWN, STRIKE, STUCK, BACK }

@export var nodUpper: Node3D
@export var nodLower: Node3D
@export var nodFist: Node3D
## Shows that the punch is powered.
@export var nodGlow: Node3D
## From the shoulder to the elbow, and from there to the wrist.
@export var fltUpper: float = 6.5
@export var fltLower: float = 7.5
## Where the shoulder is.
@export var vc3Shoulder: Vector3 = Vector3(2.4, 9.4, 1.6)
## Where the fist hangs, and where it is drawn back to.
@export var vc3Rest: Vector3 = Vector3(5.8, 14.5, 0.0)
@export var vc3Drawn: Vector3 = Vector3(4.6, 13.0, 4.0)

var intState: State = State.REST
var bolPowered: bool = false
var _vc3Fist: Vector3 = Vector3.ZERO
var _vc3FistBefore: Vector3 = Vector3.ZERO
var _vc3From: Vector3 = Vector3.ZERO # Where this part of the punch began.
var _fltTime: float = 0.0 # Seconds in this state.
var _bolAsked: bool = false # A press that came during another punch waits for its turn.


func _ready() -> void:
	let_go()


func let_go() -> void:
	intState = State.REST
	bolPowered = false
	_bolAsked = false
	_vc3Fist = vc3Rest
	_vc3FistBefore = vc3Rest
	nodGlow.visible = false
	draw(1.0)


func ask() -> void:
	_bolAsked = true


## One moment. vc3Goal is where the punch should go. Gives what the fist hits, on the one step that it does; the damage is filled in.
func step(fltDelta: float, bolHeld: bool, vc3Goal: Vector3, nodMech: Mech) -> Array[Hit]:
	var resStats: MechStats = nodMech.resStats
	_vc3FistBefore = _vc3Fist
	_fltTime += fltDelta
	match intState:
		State.REST:
			_vc3Fist = vc3Rest
			if _bolAsked:
				_bolAsked = false
				_go(State.DRAWN)
		State.DRAWN:
			_vc3Fist = _vc3Fist.lerp(vc3Drawn, 1.0 - exp(-22.0 * fltDelta))
			var bolReady: bool = _fltTime >= resStats.fltPunchHold and nodMech.fltEnergy >= resStats.fltPunchEnergy
			nodGlow.visible = bolReady
			if not bolHeld and _fltTime >= resStats.fltPunchDraw:
				bolPowered = bolReady and nodMech.use_energy(resStats.fltPunchEnergy)
				nodGlow.visible = bolPowered
				_go(State.STRIKE)
		State.STRIKE:
			return _strike(vc3Goal, nodMech)
		State.STUCK:
			if _fltTime >= resStats.fltPunchStuck * (1.6 if bolPowered else 1.0):
				_go_back()
		State.BACK:
			var fltPart: float = minf(_fltTime / resStats.fltPunchBack, 1.0)
			_vc3Fist = _vc3From.lerp(vc3Rest, smoothstep(0.0, 1.0, fltPart))
			if fltPart == 1.0 or (_bolAsked and fltPart > 0.6):
				_go(State.REST)
				if _bolAsked:
					_bolAsked = false
					_go(State.DRAWN)
	return []


func _strike(vc3Goal: Vector3, nodMech: Mech) -> Array[Hit]:
	var resStats: MechStats = nodMech.resStats
	var vc3Reach: Vector3 = vc3Shoulder + (vc3Goal - vc3Shoulder).limit_length((fltUpper + fltLower) * 0.98)
	# Over the cockpit's roof and down in front of the window.
	var vc3Over: Vector3 = vc3Drawn.lerp(vc3Reach, 0.45) + Vector3(signf(vc3Shoulder.x) * 1.0, 2.0, -1.0)
	var trnMech: Transform3D = Transform3D(Basis(Vector3.UP, nodMech.objOrders.fltYaw), nodMech.objMover.vc3Position)
	var fltPart: float = minf(_fltTime / resStats.fltPunchTime, 1.0)
	var fltAlong: float = pow(fltPart, 1.7) # Slow at first, and fastest when it lands.
	var vc3Next: Vector3 = _vc3From.lerp(vc3Over, fltAlong).lerp(vc3Over.lerp(vc3Reach, fltAlong), fltAlong)
	var intParts: int = maxi(ceili(_vc3Fist.distance_to(vc3Next)), 1) # At most a metre at a time, so that it can't pass through anything.
	for intPart: int in intParts:
		_vc3Fist = _vc3FistBefore.lerp(vc3Next, float(intPart + 1) / float(intParts))
		if _vc3Fist.z > -1.0:
			continue # Still beside or above the mech.
		var objHitArray: Array[Hit] = nodMech.nodBattle.find_touched(trnMech * _vc3Fist, resStats.fltFistSize)
		if not objHitArray.is_empty():
			for objHit: Hit in objHitArray:
				objHit.vc3Way = (trnMech.basis * (vc3Next - _vc3FistBefore)).normalized()
				objHit.fltDamage = resStats.fltPunchDamage * (resStats.fltPunchPower if bolPowered else 1.0)
				objHit.bolFist = true
				objHit.bolPowered = bolPowered
			_go(State.STUCK)
			return objHitArray
	if fltPart == 1.0:
		_go_back()
	return []


func _go(intNext: State) -> void:
	intState = intNext
	_fltTime = 0.0
	_vc3From = _vc3Fist


func _go_back() -> void:
	bolPowered = false
	nodGlow.visible = false
	_go(State.BACK)


## Draws it fltPart (0 to 1) of the way from the last physics step to this one.
func draw(fltPart: float) -> void:
	var vc3Along: Vector3 = (_vc3FistBefore.lerp(_vc3Fist, fltPart) - vc3Shoulder)
	var fltLong: float = clampf(vc3Along.length(), absf(fltUpper - fltLower) + 0.1, (fltUpper + fltLower) * 0.999)
	vc3Along = vc3Along.normalized()
	var vc3Wrist: Vector3 = vc3Shoulder + vc3Along * fltLong
	# The elbow points up, out and back.
	var vc3Bend: Vector3 = Vector3(signf(vc3Shoulder.x) * 0.6, 1.0, 0.7)
	vc3Bend = (vc3Bend - vc3Along * vc3Bend.dot(vc3Along)).normalized()
	var fltAcross: float = (fltUpper * fltUpper - fltLower * fltLower + fltLong * fltLong) / (2.0 * fltLong)
	var vc3Elbow: Vector3 = vc3Shoulder + vc3Along * fltAcross + vc3Bend * sqrt(maxf(fltUpper * fltUpper - fltAcross * fltAcross, 0.0))
	nodUpper.transform = Transform3D(Basis.looking_at(vc3Elbow - vc3Shoulder, vc3Bend), vc3Shoulder)
	nodLower.transform = Transform3D(Basis.looking_at(vc3Wrist - vc3Elbow, vc3Bend), vc3Elbow)
	nodFist.transform = Transform3D(nodLower.basis, vc3Wrist)
