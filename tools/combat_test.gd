extends SceneTree
## Checks aiming, the guns, the punches, energy, and targets, on flat made-up ground, and that keys and gamepad reach the arms.
## Takes seconds. Fails with an exit code. Run: godot --headless --fixed-fps 60 --path . -s tools/combat_test.gd

class PlainGround extends Ground:
	func get_height(_fltX: float, _fltZ: float) -> float:
		return 0.0

	func find_hit(vc3From: Vector3, vc3To: Vector3) -> Vector3:
		return vc3From.lerp(vc3To, vc3From.y / (vc3From.y - vc3To.y)) if vc3To.y < 0.0 and vc3From.y > 0.0 else Vector3.INF

var _intFailures: int = 0
var _nodBattle: Battle
var _nodMech: Mech
var _nodTarget: PracticeTarget
var _objHitArray: Array[Hit] = []


func _init() -> void:
	_run()


func _check(strWhat: String, bolOk: bool, strDetail: String) -> void:
	print("%s  %s  (%s)" % ["ok   " if bolOk else "FAIL ", strWhat, strDetail])
	if not bolOk:
		_intFailures += 1


func _run() -> void:
	var nodGround: PlainGround = PlainGround.new()
	root.add_child(nodGround)
	_nodBattle = (load("res://game/combat/battle.tscn") as PackedScene).instantiate() as Battle
	_nodBattle.nodGround = nodGround
	root.add_child(_nodBattle)
	_nodBattle.dealt.connect(func(objHit: Hit) -> void: _objHitArray.append(objHit))
	_nodMech = (load("res://game/mech/mech.tscn") as PackedScene).instantiate() as Mech
	_nodMech.nodGround = nodGround
	_nodMech.nodBattle = _nodBattle
	root.add_child(_nodMech)
	_nodTarget = (load("res://game/combat/practice_target.tscn") as PackedScene).instantiate() as PracticeTarget
	_nodTarget.nodBattle = _nodBattle
	root.add_child(_nodTarget)
	await process_frame # Until everything is ready.
	await _test_guns()
	await _test_energy()
	await _test_punches()
	await _test_solid()
	await _test_input()
	print("[combat_test] %d failed" % _intFailures)
	quit(1 if _intFailures > 0 else 0)


## The mech at the start, looking at the middle of a whole target this many metres north.
func _reset(fltAway: float) -> void:
	_nodTarget.nodArmour.mend()
	_nodTarget.nodArmour.fltMost = 120.0
	_nodTarget.nodArmour.mend()
	_nodTarget.position = Vector3(0.0, 0.0, -fltAway)
	_nodMech.start(Vector2.ZERO, Vector2.UP, true)
	_nodMech.objOrders.fltPitch = -atan2(4.0, fltAway)
	await _wait(0.6)
	_objHitArray.clear()


func _wait(fltTime: float) -> void:
	for intStep: int in roundi(fltTime * 60.0):
		await physics_frame


## Presses the left punch for this long, and waits until it is over.
func _punch(fltHold: float) -> void:
	_nodMech.objOrders.bolPunchLeft = true
	_nodMech.objOrders.bolHoldLeft = true
	await _wait(fltHold)
	_nodMech.objOrders.bolHoldLeft = false
	await _wait(1.2)


func _test_guns() -> void:
	await _reset(80.0)
	var nodArms: MechArms = _nodMech.nodArms
	var vc3Aim: Vector3 = nodArms.get_gun_aim()
	_check("the guns aim at what the pilot sees", vc3Aim.distance_to(Vector3(0.0, 4.0, -78.4)) < 0.3, "%s" % vc3Aim)
	var vc3Barrel: Vector3 = -nodArms.nodGunLeft.global_basis.z
	var vc3Wanted: Vector3 = (vc3Aim - nodArms.nodGunLeft.global_position).normalized()
	_check("and the barrel points there", vc3Barrel.dot(vc3Wanted) > 0.9999, "%s" % vc3Barrel)
	_nodMech.objOrders.turn(Vector2(0.4, 0.0))
	await _wait(0.05)
	var fltBehind: float = absf(angle_difference(nodArms._fltYaw, _nodMech.objOrders.fltYaw))
	await _wait(0.8)
	var fltAfter: float = absf(angle_difference(nodArms._fltYaw, _nodMech.objOrders.fltYaw))
	_check("they trail behind a turn and catch up", fltBehind > 0.05 and fltAfter < 0.001, "%.1f and %.2f degrees" % [rad_to_deg(fltBehind), rad_to_deg(fltAfter)])
	await _reset(80.0)
	_nodMech.objOrders.bolFireRight = true
	await _wait(0.95)
	_nodMech.objOrders.bolFireRight = false
	await _wait(0.5)
	_check("a gun hits it as often as it fires", _objHitArray.size() == 5 and _nodTarget.nodArmour.fltLeft == 80.0, "%d hits, %.0f armour left" % [_objHitArray.size(), _nodTarget.nodArmour.fltLeft])
	_nodMech.objOrders.bolFireLeft = true
	_nodMech.objOrders.bolFireRight = true
	await _wait(1.4)
	_check("both guns destroy it", not _nodTarget.bolStanding, "%.0f armour left" % _nodTarget.nodArmour.fltLeft)
	_nodMech.objOrders.let_go()
	await _wait(0.5)
	_check("and then shoot past it, into the ground", _objHitArray.back().nodBody == null, "%d hits" % _objHitArray.size())
	await _wait(_nodTarget.fltBack)
	_check("it comes back", _nodTarget.bolStanding and _nodTarget.nodArmour.fltLeft == 120.0, "%.0f armour" % _nodTarget.nodArmour.fltLeft)
	_nodMech.objOrders.fltPitch = 0.5
	_nodMech.objOrders.bolFireLeft = true
	await _wait(0.3)
	_nodMech.objOrders.let_go()
	var intFlying: int = _nodBattle.get_shot_count()
	await _wait(1.5)
	_check("shots into the sky are gone after a while", intFlying > 0 and _nodBattle.get_shot_count() == 0, "%d, then %d" % [intFlying, _nodBattle.get_shot_count()])
	await _reset(4.2)
	_nodMech.objOrders.bolFireLeft = true
	_nodMech.objOrders.bolFireRight = true
	await _wait(0.1)
	_nodMech.objOrders.let_go()
	_check("a barrel that pokes into it still hits", _objHitArray.size() >= 1 and _objHitArray[0].nodBody == _nodTarget, "%d hits" % _objHitArray.size())


func _test_energy() -> void:
	await _reset(80.0)
	_nodTarget.nodArmour.fltMost = 1000000.0
	_nodTarget.nodArmour.mend()
	_nodMech.objOrders.bolFireLeft = true
	_nodMech.objOrders.bolFireRight = true
	var fltTime: float = 0.0
	while not _nodMech.bolSpent and fltTime < 30.0:
		await physics_frame
		fltTime += 1.0 / 60.0
	_check("both guns empty the energy", fltTime > 4.0 and fltTime < 10.0, "in %.1f s" % fltTime)
	var intHits: int = _objHitArray.size()
	await _wait(1.0)
	_check("then they wait", _objHitArray.size() - intHits <= 3, "%d more hits in a second" % (_objHitArray.size() - intHits))
	await _wait(2.0)
	_check("and go on when some is back", _objHitArray.size() - intHits > 5, "%d more hits" % (_objHitArray.size() - intHits))
	_nodMech.objOrders.let_go()
	await _wait(_nodMech.resStats.fltEnergyTime + _nodMech.resStats.fltEnergyWait)
	_check("it fills up again", _nodMech.fltEnergy == 1.0, "%.0f%%" % (_nodMech.fltEnergy * 100.0))


func _test_punches() -> void:
	await _reset(10.0)
	await _punch(0.05)
	_check("a tap punches once, for free", _objHitArray.size() == 1 and _nodTarget.nodArmour.fltLeft == 60.0 and _nodMech.fltEnergy == 1.0, "%d hits, %.0f armour left" % [_objHitArray.size(), _nodTarget.nodArmour.fltLeft])
	await _reset(10.0)
	_nodTarget.nodArmour.fltMost = 200.0
	_nodTarget.nodArmour.mend()
	_nodMech.objOrders.bolPunchLeft = true
	_nodMech.objOrders.bolHoldLeft = true
	await _wait(2.0)
	_check("held, it waits", _objHitArray.is_empty() and _nodMech.nodArms.nodCraneLeft.nodGlow.visible, "%d hits" % _objHitArray.size())
	_nodMech.objOrders.bolHoldLeft = false
	await _wait(0.35)
	_check("let go, it hits twice as hard and takes energy", _nodTarget.nodArmour.fltLeft == 80.0 and _objHitArray[0].bolPowered and absf(_nodMech.fltEnergy - 0.67) < 0.01, "%.0f of 200 left, %.0f%% energy" % [_nodTarget.nodArmour.fltLeft, _nodMech.fltEnergy * 100.0])
	await _reset(10.0)
	_nodMech.fltEnergy = 0.0
	_nodMech._fltEnergyWait = 100.0
	await _punch(0.6)
	_check("without energy it is a plain punch", _nodTarget.nodArmour.fltLeft == 60.0, "%.0f armour left" % _nodTarget.nodArmour.fltLeft)
	await _reset(25.0)
	await _punch(0.05)
	_check("out of reach it hits nothing", _objHitArray.is_empty() and _nodMech.nodArms.nodCraneLeft.intState == CraneArm.State.REST, "%d hits" % _objHitArray.size())
	await _reset(80.0)
	_nodMech.objOrders.fltPitch = -1.2
	await _punch(0.05)
	_check("down at its feet it hits the ground", _objHitArray.size() == 1 and _objHitArray[0].nodBody == null, "%d hits" % _objHitArray.size())
	await _reset(10.0)
	_nodMech.objOrders.bolPunchLeft = true
	_nodMech.objOrders.bolPunchRight = true
	await _wait(1.0)
	_check("both arms can punch at once", not _nodTarget.bolStanding, "%d hits" % _objHitArray.size())
	await _wait(_nodTarget.fltBack)


func _test_solid() -> void:
	await _reset(30.0)
	_nodMech.objOrders.vc2Move = Vector2.UP
	await _wait(4.0)
	var fltGap: float = _nodMech.objMover.vc3Position.distance_to(_nodTarget.position)
	_check("the mech can't walk through a target", fltGap > 3.9 and _nodMech.objMover.vc3Position.z > -30.0, "%.1f m from its middle" % fltGap)
	await _reset(10.0)
	_nodMech.objOrders.vc2Move = Vector2.UP
	_nodMech.objOrders.bolDash = true
	await _wait(1.0)
	_check("nor dash through it", _nodMech.objMover.vc3Position.z > -10.0, "%s" % _nodMech.objMover.vc3Position)
	_nodMech.objOrders.let_go()
	_nodMech.objMover.vc3Position = Vector3(0.0, 15.0, -10.0)
	_nodMech.objMover.bolOnGround = false
	await _wait(3.0)
	_check("nor fall into it", _nodMech.objMover.vc3Position.y > 6.9 or _nodMech.objMover.vc3Position.distance_to(_nodTarget.position) > 3.9, "%s" % _nodMech.objMover.vc3Position)


func _test_input() -> void:
	await _reset(80.0)
	var nodInput: PlayerInput = PlayerInput.new()
	nodInput.nodMech = _nodMech
	root.add_child(nodInput)
	nodInput.bolPlaying = true
	var objOrders: MechOrders = _nodMech.objOrders
	for intSide: int in 2:
		var strSide: String = "left" if intSide == 0 else "right"
		var evtKey: InputEventKey = InputEventKey.new()
		evtKey.physical_keycode = KEY_Q if intSide == 0 else KEY_E
		var evtButton: InputEventJoypadButton = InputEventJoypadButton.new()
		evtButton.button_index = JOY_BUTTON_LEFT_SHOULDER if intSide == 0 else JOY_BUTTON_RIGHT_SHOULDER
		for evtPunch: InputEvent in [evtKey, evtButton]:
			evtPunch.set("pressed", true)
			Input.parse_input_event(evtPunch)
			await _wait(0.05)
			var nodCrane: CraneArm = _nodMech.nodArms.nodCraneLeft if intSide == 0 else _nodMech.nodArms.nodCraneRight
			var bolDrawn: bool = nodCrane.intState == CraneArm.State.DRAWN and objOrders.get("bolHoldLeft" if intSide == 0 else "bolHoldRight")
			_check("%s punches with the %s arm" % [evtPunch.as_text(), strSide], bolDrawn, "%d" % nodCrane.intState)
			var evtUp: InputEvent = evtPunch.duplicate() as InputEvent
			evtUp.set("pressed", false)
			Input.parse_input_event(evtUp)
			await _wait(1.2)
		var evtTrigger: InputEventJoypadMotion = InputEventJoypadMotion.new()
		evtTrigger.axis = JOY_AXIS_TRIGGER_LEFT if intSide == 0 else JOY_AXIS_TRIGGER_RIGHT
		evtTrigger.axis_value = 1.0
		Input.parse_input_event(evtTrigger)
		await _wait(0.05)
		_check("the %s trigger fires the %s gun" % [strSide, strSide], objOrders.bolFireLeft == (intSide == 0) and objOrders.bolFireRight == (intSide == 1), "%s %s" % [objOrders.bolFireLeft, objOrders.bolFireRight])
		evtTrigger = evtTrigger.duplicate() as InputEventJoypadMotion
		evtTrigger.axis_value = 0.0
		Input.parse_input_event(evtTrigger)
		await _wait(0.05)
		var evtMouse: InputEventMouseButton = InputEventMouseButton.new()
		evtMouse.button_index = MOUSE_BUTTON_LEFT if intSide == 0 else MOUSE_BUTTON_RIGHT
		_check("the %s mouse button is the %s gun" % [strSide, strSide], InputMap.action_has_event("fire_" + strSide, evtMouse), "in the input map")
