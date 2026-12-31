extends SceneTree
## Checks how the mech moves and what it costs, on made-up ground that is flat or a plain slope, so it takes seconds:
## speeds, hop, flight, fuel, dash, landing, steps, and that keys and gamepad both reach it. The real valley is in valley_test.gd.
## Fails with an exit code. Run: godot --headless --path . -s tools/mech_test.gd

const FLT_DELTA: float = 1.0 / 60.0

## Ground without a terrain: climbs fltClimb metres for each metre north.
class PlainGround extends Ground:
	var fltClimb: float = 0.0

	func get_height(_fltX: float, fltZ: float) -> float:
		return -fltZ * fltClimb

var _intFailures: int = 0
var _nodGround: PlainGround = PlainGround.new()
var _nodMech: Mech
var _intSteps: int = 0
var _fltLanded: float = -1.0


func _init() -> void:
	_run()


func _check(strWhat: String, bolOk: bool, strDetail: String) -> void:
	print("%s  %s  (%s)" % ["ok   " if bolOk else "FAIL ", strWhat, strDetail])
	if not bolOk:
		_intFailures += 1


func _run() -> void:
	root.add_child(_nodGround)
	_nodMech = (load("res://game/mech/mech.tscn") as PackedScene).instantiate() as Mech
	_nodMech.nodGround = _nodGround
	_nodMech.resStats = _nodMech.resStats.duplicate() as MechStats
	root.add_child(_nodMech)
	_nodMech.stepped.connect(func(_bolLeft: bool) -> void: _intSteps += 1)
	_nodMech.landed.connect(func(fltSpeed: float) -> void: _fltLanded = fltSpeed)
	_test_walking()
	_test_jetpack()
	_test_dash()
	await _test_input()
	print("[mech_test] %d failed" % _intFailures)
	quit(1 if _intFailures > 0 else 0)


## Back to the start, looking north.
func _reset() -> void:
	_nodMech.start(Vector2.ZERO, Vector2.UP, false)
	_intSteps = 0
	_fltLanded = -1.0


func _step(fltTime: float) -> void:
	for intStep: int in roundi(fltTime / FLT_DELTA):
		_nodMech.step(FLT_DELTA)


func _speed() -> float:
	return Vector2(_nodMech.objMover.vc3Velocity.x, _nodMech.objMover.vc3Velocity.z).length()


func _test_walking() -> void:
	var resStats: MechStats = _nodMech.resStats
	_reset()
	_nodMech.objOrders.vc2Move = Vector2.UP
	_step(10.0)
	_check("jogs north", absf(_speed() - resStats.fltJogSpeed) < 0.1 and _nodMech.objMover.vc3Position.z < -120.0, "%.1f m/s, at %s" % [_speed(), _nodMech.objMover.vc3Position])
	_check("takes about two steps a second", _intSteps >= 15 and _intSteps <= 25, "%d in 10 s" % _intSteps)
	_nodMech.objOrders.turn(Vector2(PI / 2.0, 0.0))
	_step(3.0)
	_check("turned right, it goes east", _nodMech.objMover.vc3Velocity.x > resStats.fltJogSpeed - 0.1, "%s" % _nodMech.objMover.vc3Velocity)
	_nodMech.objOrders.let_go()
	_step(1.0)
	_check("stops", _speed() < 0.01, "%.2f m/s" % _speed())
	_reset()
	_nodGround.fltClimb = 1.5
	_nodMech.objOrders.vc2Move = Vector2.UP
	_step(5.0)
	_check("can't walk up a cliff", _nodMech.objMover.vc3Position.y < 0.5, "%.1f m up" % _nodMech.objMover.vc3Position.y)
	_nodGround.fltClimb = 0.0


func _test_jetpack() -> void:
	var resStats: MechStats = _nodMech.resStats
	_reset()
	_nodMech.objOrders.bolJet = true
	_step(0.1)
	_nodMech.objOrders.bolJet = false
	var fltTop: float = 0.0
	for intStep: int in 180:
		_nodMech.step(FLT_DELTA)
		fltTop = maxf(fltTop, _nodMech.objMover.vc3Position.y)
	_check("a tap is a hop", fltTop > 3.0 and fltTop < 10.0 and _fltLanded > 5.0, "%.1f m up, landed at %.1f m/s" % [fltTop, _fltLanded])
	_reset()
	_nodMech.objOrders.bolJet = true
	_nodMech.objOrders.vc2Move = Vector2.UP
	var fltTime: float = 0.0
	var fltFastest: float = 0.0
	while fltTime < 20.0 and (fltTime < 0.1 or _nodMech.bolJetOn):
		_nodMech.step(FLT_DELTA)
		fltTime += FLT_DELTA
		fltFastest = maxf(fltFastest, _speed())
	var fltWanted: float = resStats.fltFlightTime * (1.0 - resStats.fltHopFuel)
	_check("a full tank lasts as long as it should", absf(fltTime - fltWanted) < 0.1, "%.2f s, %.0f m up, %.0f m along, %.0f m/s" % [
			fltTime, _nodMech.objMover.vc3Position.y, -_nodMech.objMover.vc3Position.z, fltFastest])
	_check("flies as fast as it should", absf(fltFastest - resStats.fltFlySpeed) < 0.1, "%.1f m/s" % fltFastest)
	_step(20.0)
	_check("a dry tank with the button held stays on the ground and fills", _nodMech.objMover.bolOnGround and not _nodMech.bolJetOn and _nodMech.fltFuel > 0.2, "%.0f%% full" % (_nodMech.fltFuel * 100.0))
	_nodMech.objOrders.let_go()
	_step(resStats.fltRefillTime)
	_check("the tank fills up again", _nodMech.fltFuel == 1.0, "%.0f%%" % (_nodMech.fltFuel * 100.0))
	_reset()
	_nodMech.fltFuel = 0.02
	_nodMech.objOrders.bolJet = true
	_step(0.1)
	_check("the last drops give a small hop", not _nodMech.objMover.bolOnGround and _nodMech.fltFuel == 0.0, "%.1f m up" % _nodMech.objMover.vc3Position.y)


func _test_dash() -> void:
	var resStats: MechStats = _nodMech.resStats
	_reset()
	_nodMech.objOrders.bolDash = true
	_nodMech.objOrders.vc2Move = Vector2.RIGHT
	_step(resStats.fltDashTime)
	var fltFastest: float = _speed()
	_check("dashes the way it moves", absf(fltFastest - resStats.fltDashSpeed) < 0.5 and _nodMech.objMover.vc3Velocity.x > 0.0, "%.0f m/s, %.0f m in %.1f s" % [
			fltFastest, _nodMech.objMover.vc3Position.x, resStats.fltDashTime])
	var fltFuel: float = _nodMech.fltFuel
	_nodMech.objOrders.bolDash = true
	_step(0.1)
	_check("not again at once", _nodMech.fltFuel >= fltFuel and not _nodMech.objOrders.bolDash, "%.0f%% fuel" % (_nodMech.fltFuel * 100.0))
	_step(2.0)
	_check("and back to jogging", absf(_speed() - resStats.fltJogSpeed) < 0.1, "%.1f m/s" % _speed())
	_reset()
	_nodMech.fltFuel = 0.05
	_nodMech.objOrders.bolDash = true
	_step(0.1)
	_check("no dash without fuel", _speed() < 0.01, "%.1f m/s" % _speed())


func _test_input() -> void:
	var nodInput: PlayerInput = PlayerInput.new()
	nodInput.nodMech = _nodMech
	root.add_child(nodInput)
	_reset()
	nodInput.bolPlaying = true
	var objOrders: MechOrders = _nodMech.objOrders
	await _press(_make_key(KEY_W), true)
	_check("W goes forward", objOrders.vc2Move.is_equal_approx(Vector2.UP), "%s" % objOrders.vc2Move)
	await _press(_make_key(KEY_CTRL), true)
	_check("with Ctrl it walks", absf(objOrders.vc2Move.length() - 0.5) < 0.01, "%s" % objOrders.vc2Move)
	await _press(_make_key(KEY_W), false)
	await _press(_make_key(KEY_CTRL), false)
	await _press(_make_key(KEY_SPACE), true)
	_check("Space is the jetpack", objOrders.bolJet, "%s" % objOrders.bolJet)
	await _press(_make_key(KEY_SPACE), false)
	_check("and lets go", not objOrders.bolJet, "%s" % objOrders.bolJet)
	await _press(_make_key(KEY_SHIFT), true)
	_check("Shift dashes", objOrders.bolDash, "%s" % objOrders.bolDash)
	await _press(_make_key(KEY_SHIFT), false)
	objOrders.let_go()
	await _press(_make_button(JOY_BUTTON_A), true)
	_check("gamepad A is the jetpack", objOrders.bolJet, "%s" % objOrders.bolJet)
	await _press(_make_button(JOY_BUTTON_A), false)
	await _press(_make_button(JOY_BUTTON_B), true)
	_check("gamepad B dashes", objOrders.bolDash, "%s" % objOrders.bolDash)
	await _press(_make_button(JOY_BUTTON_B), false)
	await _press(_make_stick(JOY_AXIS_LEFT_Y, -1.0), true)
	_check("the left stick goes forward", objOrders.vc2Move.is_equal_approx(Vector2.UP), "%s" % objOrders.vc2Move)
	await _press(_make_stick(JOY_AXIS_LEFT_Y, 0.0), true)
	var fltYaw: float = objOrders.fltYaw
	await _press(_make_stick(JOY_AXIS_RIGHT_X, 1.0), true)
	_check("the right stick looks right", objOrders.fltYaw < fltYaw, "%.3f" % (objOrders.fltYaw - fltYaw))
	await _press(_make_stick(JOY_AXIS_RIGHT_X, 0.0), true)


func _press(evtInput: InputEvent, bolPressed: bool) -> void:
	if evtInput is InputEventKey:
		(evtInput as InputEventKey).pressed = bolPressed
	elif evtInput is InputEventJoypadButton:
		(evtInput as InputEventJoypadButton).pressed = bolPressed
	Input.parse_input_event(evtInput)
	for intFrame: int in 3:
		await process_frame


func _make_key(intKey: Key) -> InputEvent:
	var evtKey: InputEventKey = InputEventKey.new()
	evtKey.physical_keycode = intKey
	evtKey.keycode = intKey
	return evtKey


func _make_button(intButton: JoyButton) -> InputEvent:
	var evtButton: InputEventJoypadButton = InputEventJoypadButton.new()
	evtButton.button_index = intButton
	return evtButton


func _make_stick(intAxis: JoyAxis, fltValue: float) -> InputEvent:
	var evtStick: InputEventJoypadMotion = InputEventJoypadMotion.new()
	evtStick.axis = intAxis
	evtStick.axis_value = fltValue
	return evtStick
