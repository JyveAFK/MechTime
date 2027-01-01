extends SceneTree
## Plays the mission's steps on flat ground, with the main scene's own nodes but without its land: briefing, launch, drop, goal, the way back,
## extraction, result, losing the mech, and scrap. Takes seconds. Fails with an exit code.
## Run: godot --headless --fixed-fps 60 --path . -s tools/mission_test.gd

class FlatGround extends Ground:
	func get_height(_fltX: float, _fltZ: float) -> float:
		return 50.0

	func find_hit(vc3From: Vector3, vc3To: Vector3) -> Vector3:
		return vc3From.lerp(vc3To, (vc3From.y - 50.0) / (vc3From.y - vc3To.y)) if vc3To.y < 50.0 and vc3From.y > 50.0 else Vector3.INF

var _intFailures: int = 0
var _nodMission: Mission
var _nodMech: Mech
var _nodInput: PlayerInput
var _nodScreen: MissionScreen
var _nodSwarm: Swarm
var _nodScrap: ScrapField


func _init() -> void:
	_run()


func _check(strWhat: String, bolOk: bool, strDetail: String) -> void:
	print("%s  %s  (%s)" % ["ok   " if bolOk else "FAIL ", strWhat, strDetail])
	if not bolOk:
		_intFailures += 1


func _run() -> void:
	seed(1)
	var nodMain: Node = (load("res://game/main.tscn") as PackedScene).instantiate()
	nodMain.set_script(null)
	var nodGround: FlatGround = FlatGround.new()
	for strName: String in ["GraphicsSwitches", "NoiseTerrainSky", "NoiseTerrain", "Ground", "Screen"]:
		nodMain.get_node(strName).free()
	nodMain.add_child(nodGround)
	for strName: String in ["Battle", "Mech", "Swarm", "Scrap"]:
		nodMain.get_node(strName).set("nodGround", nodGround)
	_nodMission = nodMain.get_node("Mission") as Mission
	_nodMech = _nodMission.nodMech
	_nodInput = _nodMission.nodInput
	_nodSwarm = _nodMission.nodSwarm
	_nodScrap = _nodMission.nodScrap
	root.add_child(nodMain)
	_nodScreen = _nodMission.nodCockpit.nodScreen
	for nodNest: Node3D in _nodMission.nodNests.get_children():
		nodNest.position.y = 50.0
	await process_frame
	_nodSwarm.nodPreyArray.append(_nodMech.nodArmour.get_parent() as PhysicsBody3D)
	_nodSwarm.bolRunning = true
	_nodMission.begin()
	await _test_briefing()
	await _test_drop()
	await _test_scrap()
	await _test_way_back()
	await _test_extraction()
	await _test_loss()
	print("[mission_test] %d failed" % _intFailures)
	quit(1 if _intFailures > 0 else 0)


func _wait(fltTime: float) -> void:
	for intStep: int in roundi(fltTime * 60.0):
		await physics_frame


func _press(strAction: String) -> void:
	for bolDown: bool in [true, false]:
		var evtPress: InputEventAction = InputEventAction.new()
		evtPress.action = strAction
		evtPress.pressed = bolDown
		Input.parse_input_event(evtPress)
		await _wait(0.1)


func _go_to(strPad: String, vc2Off: Vector2 = Vector2.ZERO) -> void:
	_nodMech.start(_nodMission.resValley.get_pad(strPad).vc2Place + vc2Off, Vector2.UP, true)


func _is(intStage: Mission.Stage) -> bool:
	return _nodMission.intStage == intStage


func _detail() -> String:
	return "%s, at %s, '%s'" % [Mission.Stage.keys()[_nodMission.intStage], _nodMech.objMover.vc3Position.round(), _nodScreen.lblLine.text]


func _test_briefing() -> void:
	var vc3Start: Vector3 = _nodMech.objMover.vc3Position
	await _wait(0.5)
	_check("the mech hangs in the carrier above the drop", _is(Mission.Stage.WAIT) and is_equal_approx(vc3Start.y, 270.0) and _nodMech.position == _nodMission.nodCarrier.position, _detail())
	await _press("jetpack")
	_check("no launch before the briefing", _is(Mission.Stage.WAIT), _detail())
	await _press("screen")
	await _wait(0.5)
	_check("the button pulls the briefing up", _nodScreen.bolOpen and _nodScreen.nodFold.visible and _nodScreen.lblText.text == _nodMission.resPlan.strBriefing, _nodScreen.lblTitle.text)
	await _press("use")
	await _wait(0.5)
	_check("accepting folds it away", _nodMission.bolAccepted and not _nodScreen.nodFold.visible, _detail())
	_nodMission.bolLandReady = false
	await _press("jetpack")
	_check("no launch before the land is there", _is(Mission.Stage.WAIT), _detail())
	_nodMech.objOrders.vc2Move = Vector2.UP
	await _wait(1.0)
	_check("and it can't walk off", _nodMech.objMover.vc3Position == vc3Start, _detail())
	_nodMission.bolLandReady = true


func _test_drop() -> void:
	Input.action_press("jetpack")
	var evtPress: InputEventAction = InputEventAction.new()
	evtPress.action = "jetpack"
	evtPress.pressed = true
	Input.parse_input_event(evtPress)
	await _wait(1.0)
	_check("launch drops it, and the button still held doesn't burn fuel", _is(Mission.Stage.OUT) and _nodMech.objMover.vc3Velocity.y < -15.0 and _nodMech.fltFuel == 1.0, _detail())
	Input.action_release("jetpack")
	await _wait(1.5)
	var fltFall: float = _nodMech.objMover.vc3Velocity.y
	Input.action_press("jetpack")
	await _wait(1.0)
	Input.action_release("jetpack")
	_check("the jetpack brakes the fall", _nodMech.objMover.vc3Velocity.y > fltFall + 30.0, "%.0f, then %.0f m/s" % [fltFall, _nodMech.objMover.vc3Velocity.y])
	await _wait(8.0)
	_check("it lands unharmed", _nodMech.objMover.bolOnGround and _nodMech.nodArmour.fltLeft == 100.0 and _nodScreen.lblLine.text == _nodMission.resPlan.strOrderOut, _detail())
	_check("the carrier is off", not _nodMission.nodCarrier.bolThere, "")
	await _wait(6.0)
	_check("and out of sight", not _nodMission.nodCarrier.visible, "")


func _test_scrap() -> void:
	var intLying: int = _nodScrap.get_lying_count()
	var intHeaps: int = _nodScrap.nodHeaps.get_child_count()
	_check("every heap lies there", intLying == intHeaps * _nodScrap.intHeapPieces, "%d pieces, %d heaps" % [intLying, intHeaps])
	var vc3Heap: Vector3 = (_nodScrap.nodHeaps.get_child(0) as Node3D).position
	_nodMech.start(Vector2(vc3Heap.x + 5.0, vc3Heap.z), Vector2.UP, true)
	await _wait(1.5)
	_check("walking past a heap collects it", _nodScrap.intCount == _nodScrap.intHeapPieces, "%d" % _nodScrap.intCount)
	var nodNest: InsectNest = _nodMission.nodNests.get_child(0) as InsectNest
	var objHit: Hit = Hit.new(nodNest.position, Vector3.UP, nodNest)
	objHit.fltDamage = 10000.0
	_nodMech.nodBattle.deal(objHit)
	_check("a nest leaves scrap", _nodScrap.get_lying_count() == intLying - _nodScrap.intHeapPieces + _nodScrap.intNestPieces, "%d pieces" % _nodScrap.get_lying_count())
	for intDrop: int in 60:
		_nodScrap.drop(Vector3(0.0, 50.0, 0.0), 10)
	_check("too much scrap never costs a heap", _nodScrap.get_lying_count() == _nodScrap.intMost
			and _nodScrap._objPieceArray.filter(func(objPiece: ScrapField.Piece) -> bool: return objPiece.bolOfHeap and objPiece.bolUsed).size() == (intHeaps - 1) * _nodScrap.intHeapPieces, "%d pieces" % _nodScrap.get_lying_count())


func _test_way_back() -> void:
	_go_to("extraction")
	await _wait(0.5)
	_check("the extraction does nothing before the goal", _is(Mission.Stage.OUT), _detail())
	_go_to("goal")
	_nodMech.objMover.vc3Position.y = 120.0
	_nodMech.objMover.bolOnGround = false
	await physics_frame
	_check("flying high over the goal isn't enough", _is(Mission.Stage.OUT), _detail())
	_go_to("goal")
	await _wait(0.2)
	_check("standing there is", _is(Mission.Stage.BACK) and _nodMission.nodCockpit.strPlace == "extraction", _detail())
	_go_to("goal", Vector2(600.0, 0.0)) # Away from the nests.
	_nodSwarm.restart()
	await _wait(_nodMission.resPlan.fltGroupFirst + 1.0)
	_check("then they come out of the ground", _nodSwarm.get_alive_count() == _nodMission.resPlan.intGroup, "%d" % _nodSwarm.get_alive_count())


func _test_extraction() -> void:
	_go_to("extraction")
	_nodMech.nodArmour.bolSafe = true
	await _wait(3.0)
	_check("the pad calls the carrier", _is(Mission.Stage.BACK) and _nodMission.nodCarrier.visible and not _nodMission.nodCarrier.bolThere, _detail())
	_go_to("extraction", Vector2(100.0, 0.0))
	await _wait(_nodMission.resPlan.fltCarrierTime)
	_check("it waits for a mech that isn't on the pad", _is(Mission.Stage.BACK) and _nodMission.nodCarrier.bolThere, _detail())
	_go_to("extraction")
	await _wait(1.0)
	_check("and pulls it up", _is(Mission.Stage.LIFT) and _nodMech.objMover.vc3Position.y > 55.0, _detail())
	await _wait(5.0)
	_check("then comes the result", _is(Mission.Stage.RESULT) and _nodMission.bolWon and _nodScreen.bolOpen and _nodScreen.lblTitle.text == "MISSION DONE", _nodScreen.lblText.text.replace("\n", ", "))
	var intBooked: int = _nodScrap.intCount + _nodMission.resPlan.intReward
	await _press("use")
	await _wait(0.2)
	_check("the hangar opens, with the scrap in it", _is(Mission.Stage.WAIT) and _nodMission.bolHangarPage and _nodScreen.bolOpen and _nodScreen.nodHangarPage.visible
			and _nodMission.nodHangar.objCampaign.intScrap == intBooked and intBooked >= _nodMission.resPlan.intReward, "%d" % intBooked)
	for intKey: Key in [KEY_S, KEY_DOWN]:
		for bolDown: bool in [true, false]:
			var evtKey: InputEventKey = InputEventKey.new()
			evtKey.physical_keycode = intKey
			evtKey.pressed = bolDown
			Input.parse_input_event(evtKey)
			await _wait(0.1)
	_check("keys choose a row, one at a time", _nodMission.nodHangar.intRow == 2 and _nodMech.objOrders.vc2Move == Vector2.ZERO, "row %d" % _nodMission.nodHangar.intRow)
	await _press("jetpack")
	await _press("screen")
	_check("then the briefing again", _is(Mission.Stage.WAIT) and _nodScreen.bolOpen and not _nodMission.bolHangarPage and not _nodScreen.nodHangarPage.visible, _nodScreen.lblTitle.text)
	_check("and a new start, with everything back", _is(Mission.Stage.WAIT) and not _nodMission.bolAccepted and _nodScrap.intCount == 0 and _nodMission.get_nests_destroyed() == 0 and _nodSwarm.get_alive_count() == 0, _detail())


func _test_loss() -> void:
	_nodMission.ask_use()
	_nodMission.ask_launch()
	await _wait(12.0)
	var objHit: Hit = Hit.new(_nodMech.position, Vector3.LEFT, _nodMech.nodArmour.get_parent() as PhysicsBody3D)
	objHit.fltDamage = 1000.0
	_nodMech.nodBattle.deal(objHit)
	await _wait(2.0)
	_check("at zero armour the pilot is thrown out", _is(Mission.Stage.EJECT) and _nodMech.nodHead.position.y > 30.0 and _nodMech.nodSeat.position.y < 10.0, "%.0f m up" % _nodMech.nodHead.position.y)
	await _wait(4.0)
	_check("and is back in the carrier with the result", _is(Mission.Stage.RESULT) and not _nodMission.bolWon and _nodMech.nodHead.position.y < 10.0 and _nodMech.nodArmour.fltLeft == 50.0 and _nodScreen.lblTitle.text == "MECH LOST", _nodScreen.lblText.text.replace("\n", ", "))
	await _press("use")
	_nodMission.bolLandReady = true
	await _press("jetpack")
	_check("the second try needs no briefing", _is(Mission.Stage.OUT), _detail())
