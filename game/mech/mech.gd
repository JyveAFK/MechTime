class_name Mech
extends Node3D
## A mech: does what its orders ask, as far as its legs and fuel allow. GroundMover does the moving over the ground; this decides how
## fast, how hard the jetpack pushes, and what that costs. Its origin is between its feet. It knows nothing of keys, gauges or dust:
## those look at it and listen to its signals.

## A foot came down.
signal stepped(bolLeft: bool)
## It came down after a flight or fall, at this many metres per second.
signal landed(fltSpeed: float)
signal dashed(vc3Way: Vector3)
## An insect died under its feet or fists.
signal crushed(vc3Place: Vector3)
## It was put down somewhere, as good as new.
signal started

@export var resStats: MechStats
@export var nodGround: Ground
## Where its shots and punches go, and what it bumps into.
@export var nodBattle: Battle
@export var nodArms: MechArms
## What it can take. Under its hull, the body that its enemies hit.
@export var nodArmour: Armour
## Where the pilot's eyes are. Only the player's own orders turn it: nothing else ever tilts or shakes it, for VR.
@export var nodHead: Node3D
## Holds the cockpit. At the same height as the head, but it doesn't turn up and down with it.
@export var nodSeat: Node3D

const _FLT_DIVE_TIME: float = 1.5 # The most seconds that a dive lasts.

var objOrders: MechOrders = MechOrders.new()
var objMover: GroundMover
## How full the tank is, 0 to 1.
var fltFuel: float = 1.0
## How much energy is left, 0 to 1. Guns and powered punches use it.
var fltEnergy: float = 1.0
## The energy ran out: the guns wait until some of it is back.
var bolSpent: bool = false
var bolJetOn: bool = false
## Something carries it, such as the carrier: it hangs at vc3Held and can only look round. See hold() and release().
var bolHeld: bool = false
var vc3Held: Vector3 = Vector3.ZERO
## Metres that the pilot is above the seat, thrown out of the mech.
var fltEjected: float = 0.0

var _vc3Before: Vector3 = Vector3.ZERO # Where it was one physics step ago, to draw it smoothly in between.
var _fltEyes: float = 0.0
var _fltEyesBefore: float = 0.0
var _bolJetHeld: bool = false
var _bolBurntOut: bool = false # Ran dry with the jetpack held: it stays off until it is let go.
var _vc2Dash: Vector2 = Vector2.ZERO
var _fltDashLeft: float = 0.0
var _fltDashWait: float = 0.0
var _vc3Dive: Vector3 = Vector3.ZERO # The way it dives. Zero = it doesn't.
var _fltDiveLeft: float = 0.0
var _fltEnergyWait: float = 0.0 # Seconds until the energy comes back.
var _fltStride: float = 0.0 # Metres walked since the last step.
var _bolLeft: bool = false


func _ready() -> void:
	set_physics_process(false)


## Puts it on the ground here, looking along vc2Look, with a full tank. bolMoving = it follows its orders from now on.
func start(vc2Place: Vector2, vc2Look: Vector2, bolMoving: bool) -> void:
	if objMover == null:
		objMover = GroundMover.new(nodGround)
	objMover.place(vc2Place.x, vc2Place.y)
	objOrders.let_go()
	objOrders.fltYaw = atan2(-vc2Look.x, -vc2Look.y)
	objOrders.fltPitch = 0.0
	_vc3Dive = Vector3.ZERO
	bolHeld = false
	fltEjected = 0.0
	fltFuel = 1.0
	fltEnergy = 1.0
	bolSpent = false
	nodArmour.fltMost = resStats.fltArmour
	nodArmour.mend()
	_fltEnergyWait = 0.0
	bolJetOn = false
	_fltDashLeft = 0.0
	_fltDashWait = 0.0
	_vc3Before = objMover.vc3Position
	_fltEyes = _vc3Before.y
	_fltEyesBefore = _fltEyes
	set_physics_process(bolMoving)
	_show(1.0)
	started.emit()


## Hangs it up with its feet here, from one moment to the next. Move vc3Held to carry it about.
func hold(vc3Feet: Vector3) -> void:
	carry()
	vc3Held = vc3Feet
	objMover.vc3Position = vc3Feet
	_vc3Before = vc3Feet
	_fltEyes = vc3Feet.y
	_fltEyesBefore = vc3Feet.y
	_show(1.0)


## Hangs it up where it is.
func carry() -> void:
	bolHeld = true
	bolJetOn = false
	_vc3Dive = Vector3.ZERO
	_fltDashLeft = 0.0
	objOrders.let_go()
	vc3Held = objMover.vc3Position
	objMover.vc3Velocity = Vector3.ZERO
	objMover.bolOnGround = false
	objMover.bolSliding = false


## Lets it fall. The jetpack has to be pressed again first, as the same button launches.
func release() -> void:
	bolHeld = false
	objOrders.bolJet = true # Until the next look at the button.
	_bolJetHeld = true
	_bolBurntOut = true


## Takes this much of a full bar. False = there isn't enough, and nothing is taken.
func use_energy(fltPart: float) -> bool:
	if fltEnergy < fltPart:
		bolSpent = true
		return false
	fltEnergy -= fltPart
	_fltEnergyWait = resStats.fltEnergyWait
	return true


## Metres between the feet and the ground.
func get_clearance() -> float:
	return objMover.vc3Position.y - nodGround.get_height(objMover.vc3Position.x, objMover.vc3Position.z)


func _process(_fltDelta: float) -> void:
	if is_physics_processing():
		_show(Engine.get_physics_interpolation_fraction())


func _physics_process(fltDelta: float) -> void:
	step(fltDelta)


## One moment of fltDelta seconds.
func step(fltDelta: float) -> void:
	_vc3Before = objMover.vc3Position
	_fltEyesBefore = _fltEyes
	if bolHeld:
		objMover.vc3Position = vc3Held
		_fltEyes = vc3Held.y
		return
	objMover.fltGravity = resStats.fltGravity
	if objMover.fltSteepest != resStats.fltSteepest:
		objMover.fltSteepest = resStats.fltSteepest
	var fltPush: float = _run_jetpack(fltDelta)
	var vc2Move: Vector2 = objOrders.vc2Move.limit_length(1.0).rotated(-objOrders.fltYaw)
	_start_dash(vc2Move, fltDelta)
	var vc2Wanted: Vector2 = vc2Move * resStats.fltJogSpeed
	objMover.fltGrip = resStats.fltGrip
	objMover.fltGripInAir = resStats.fltFallGrip
	if _fltDashLeft > 0.0:
		_fltDashLeft -= fltDelta
		vc2Wanted = _vc2Dash * resStats.fltDashSpeed
		objMover.fltGrip = resStats.fltDashGrip
		objMover.fltGripInAir = resStats.fltDashGrip
	elif bolJetOn:
		vc2Wanted = vc2Move * resStats.fltFlySpeed
		objMover.fltGripInAir = resStats.fltFlyGrip
	elif not objMover.bolOnGround and vc2Move != Vector2.ZERO:
		# Falling can turn it, but not slow it down.
		vc2Wanted = vc2Move * maxf(Vector2(objMover.vc3Velocity.x, objMover.vc3Velocity.z).length(), resStats.fltJogSpeed)
	if _vc3Dive != Vector3.ZERO:
		_fltDiveLeft -= fltDelta
		if bolJetOn or _fltDiveLeft <= 0.0:
			_vc3Dive = Vector3.ZERO # The jetpack breaks it off.
		else:
			objMover.vc3Velocity = _vc3Dive * resStats.fltDiveSpeed
			vc2Wanted = Vector2(objMover.vc3Velocity.x, objMover.vc3Velocity.z)
	var bolFlew: bool = not objMover.bolOnGround
	var fltFall: float = -objMover.vc3Velocity.y
	objMover.step(vc2Wanted, fltPush, fltDelta)
	_keep_out()
	_fill_energy(fltDelta)
	if objMover.bolOnGround:
		if bolFlew:
			_fltStride = 0.0
			if _vc3Dive != Vector3.ZERO:
				_vc3Dive = Vector3.ZERO
				objMover.vc3Velocity *= resStats.fltDiveKeep
			landed.emit(maxf(fltFall, 0.0))
			_stomp(fltFall)
		_count_steps()
		if not bolJetOn:
			fltFuel = minf(fltFuel + fltDelta / resStats.fltRefillTime, 1.0)
	# The ground is made of flat triangles; the eyes glide over their edges.
	var fltFeet: float = objMover.vc3Position.y
	_fltEyes = clampf(lerpf(_fltEyes, fltFeet, 1.0 - exp(-15.0 * fltDelta)), fltFeet - 1.0, fltFeet + 1.0) if objMover.bolOnGround else fltFeet


## Bodies are solid: it is pushed out of them, and loses the speed it had into them. GroundMover only knows the ground.
func _keep_out() -> void:
	if nodBattle == null:
		return
	var vc3Out: Vector3 = nodBattle.find_way_out(objMover.vc3Position, objMover.fltRadius, resStats.fltEyeHeight + 1.0)
	if vc3Out == Vector3.ZERO:
		return
	if vc3Out.y < absf(vc3Out.x) + absf(vc3Out.z):
		vc3Out.y = 0.0 # Beside it, not on top.
	objMover.vc3Position += vc3Out
	var vc3Away: Vector3 = vc3Out.normalized()
	objMover.vc3Velocity -= vc3Away * minf(objMover.vc3Velocity.dot(vc3Away), 0.0)
	var fltHeight: float = nodGround.get_height(objMover.vc3Position.x, objMover.vc3Position.z)
	if objMover.bolOnGround or objMover.vc3Position.y < fltHeight:
		objMover.vc3Position.y = fltHeight


## Squashes what is under its feet.
func _stomp(fltFall: float) -> void:
	if nodBattle == null or fltFall < resStats.fltStompSpeed:
		return
	for objHit: Hit in nodBattle.find_touched(objMover.vc3Position, resStats.fltStompSize, Battle.INT_INSECTS):
		if objHit.nodBody != null:
			objHit.vc3Way = -objHit.vc3Normal
			objHit.fltDamage = resStats.fltStompDamage
			crush(objHit)


## Deals a blow with its feet or fists. An insect that dies of it gives fuel.
func crush(objHit: Hit) -> void:
	var nodHit: Armour = Armour.of(objHit.nodBody)
	var bolAlive: bool = nodHit != null and nodHit.bolFlesh and nodHit.fltLeft > 0.0
	nodBattle.deal(objHit)
	if bolAlive and nodHit.fltLeft <= 0.0:
		fltFuel = minf(fltFuel + resStats.fltCrushFuel, 1.0)
		crushed.emit(objHit.nodBody.global_position)


func _fill_energy(fltDelta: float) -> void:
	_fltEnergyWait -= fltDelta
	if _fltEnergyWait <= 0.0:
		fltEnergy = minf(fltEnergy + fltDelta / resStats.fltEnergyTime, 1.0)
	if fltEnergy >= resStats.fltEnergyBack:
		bolSpent = false


## Burns fuel, and gives how hard the jetpack pushes up.
func _run_jetpack(fltDelta: float) -> float:
	var bolPressed: bool = objOrders.bolJet and not _bolJetHeld
	_bolJetHeld = objOrders.bolJet
	if not objOrders.bolJet:
		_bolBurntOut = false
	if bolPressed and objMover.bolOnGround and fltFuel > 0.0:
		var fltShare: float = minf(fltFuel / maxf(resStats.fltHopFuel, 0.001), 1.0) # The last drops give a smaller hop.
		fltFuel = maxf(fltFuel - resStats.fltHopFuel, 0.0)
		objMover.vc3Velocity.y = resStats.fltHopSpeed * fltShare
		objMover.bolOnGround = false
	bolJetOn = objOrders.bolJet and fltFuel > 0.0 and not _bolBurntOut
	if not bolJetOn:
		_bolBurntOut = objOrders.bolJet
		return 0.0
	fltFuel = maxf(fltFuel - fltDelta / resStats.fltFlightTime, 0.0)
	if objMover.vc3Velocity.y >= resStats.fltRiseSpeed:
		return resStats.fltGravity # Holds its speed.
	return resStats.fltCatchPush if objMover.vc3Velocity.y < 0.0 else resStats.fltPush


func _start_dash(vc2Move: Vector2, fltDelta: float) -> void:
	_fltDashWait -= fltDelta
	if not objOrders.bolDash:
		return
	objOrders.bolDash = false
	if _fltDashWait > 0.0 or fltFuel < resStats.fltDashFuel:
		return
	fltFuel -= resStats.fltDashFuel
	if resStats.fltDiveSpeed > 0.0 and not objMover.bolOnGround and objOrders.fltPitch < -deg_to_rad(resStats.fltDiveAngle):
		_start_dive()
		return
	_vc2Dash = vc2Move.normalized() if vc2Move != Vector2.ZERO else Vector2.UP.rotated(-objOrders.fltYaw)
	_fltDashLeft = resStats.fltDashTime
	_fltDashWait = resStats.fltDashWait
	objMover.vc3Velocity.y = maxf(objMover.vc3Velocity.y, 0.0) # A dash in the air breaks the fall.
	dashed.emit(Vector3(_vc2Dash.x, 0.0, _vc2Dash.y))


## Down to the place that the pilot looks at, feet first. The jetpack has to be pressed again to break it off.
func _start_dive() -> void:
	var vc3To: Vector3 = Basis.from_euler(Vector3(objOrders.fltPitch, objOrders.fltYaw, 0.0)) * Vector3.FORWARD
	if nodArms != null and nodArms.objLook != null:
		vc3To = nodArms.objLook.vc3Place - objMover.vc3Position
	vc3To.y = minf(vc3To.y, -1.0)
	_vc3Dive = vc3To.normalized()
	_fltDiveLeft = _FLT_DIVE_TIME
	_fltDashWait = resStats.fltDashWait
	_fltDashLeft = 0.0
	_bolJetHeld = true
	_bolBurntOut = true
	bolJetOn = false
	dashed.emit(_vc3Dive)


func _count_steps() -> void:
	var fltSpeed: float = Vector2(objMover.vc3Velocity.x, objMover.vc3Velocity.z).length()
	if fltSpeed < 0.5 or fltSpeed > resStats.fltJogSpeed * 1.3 or objMover.bolSliding:
		return # Standing, or skidding.
	_fltStride += Vector2(objMover.vc3Position.x - _vc3Before.x, objMover.vc3Position.z - _vc3Before.z).length()
	if _fltStride > 3.0 + fltSpeed * 0.28: # Longer steps when it jogs: about two a second.
		_fltStride = 0.0
		_bolLeft = not _bolLeft
		stepped.emit(_bolLeft)


## Draws it where it is, fltPart (0 to 1) of the way from the last physics step to this one.
func _show(fltPart: float) -> void:
	position = _vc3Before.lerp(objMover.vc3Position, fltPart)
	rotation.y = objOrders.fltYaw
	nodHead.position.y = resStats.fltEyeHeight + lerpf(_fltEyesBefore, _fltEyes, fltPart) - position.y
	nodSeat.position.y = nodHead.position.y
	nodHead.position.y += fltEjected
	nodHead.rotation.x = objOrders.fltPitch
