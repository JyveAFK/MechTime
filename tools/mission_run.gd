extends SceneTree
## A simple pilot plays the whole mission by itself in the real valley, through the mech's orders: jogs along the route, hops with the jetpack
## when insects are close, shoots the nearest one or nest, and waits at the extraction. For seeing that it can be done from start to end, and roughly how
## hard it is. It plays worse than a person. Fails with an exit code when it doesn't get to the result screen, or finds a heap where no mech can go.
## Run: godot --headless --fixed-fps 60 --path . -s tools/mission_run.gd
## Add "-- --seed=2" for other luck.

const FLT_MOST_TIME: float = 1500.0 # Seconds in the game.

var _nodMain: Node
var _nodMission: Mission
var _nodMech: Mech


func _init() -> void:
	_run()


func _run() -> void:
	seed(1)
	for strOption: String in OS.get_cmdline_user_args():
		if strOption.begins_with("--seed="):
			seed(int(strOption.trim_prefix("--seed=")))
	_nodMain = (load("res://game/main.tscn") as PackedScene).instantiate()
	(_nodMain.get_node("NoiseTerrain") as NoiseTerrain).target_fps = 0
	_nodMain.set("strSaveFile", "") # Never the player's own campaign.
	root.add_child(_nodMain)
	_nodMission = _nodMain.get("nodMission") as Mission
	_nodMech = _nodMission.nodMech
	while not _nodMain.get("bolReady"):
		await process_frame
	var bolOk: bool = _check_heaps()
	_nodMission.ask_screen()
	_nodMission.ask_use()
	_nodMission.ask_launch()
	_nodMission.nodInput.set_process(false) # The orders come from here.
	_nodMission.nodInput.bolLooking = false
	var fltNote: float = 0.0
	while _nodMission.intStage != Mission.Stage.RESULT and _nodMission.fltTime < FLT_MOST_TIME:
		await physics_frame
		if _nodMission.intStage == Mission.Stage.OUT or _nodMission.intStage == Mission.Stage.BACK:
			_steer()
		if _nodMission.fltTime >= fltNote:
			fltNote += 20.0
			print("[mission_run] %4.0f s  %s  %s  armour %.0f, fuel %.0f%%, %d insects, %d killed, scrap %d" % [_nodMission.fltTime, Mission.Stage.keys()[_nodMission.intStage],
					_nodMech.objMover.vc3Position.round(), _nodMech.nodArmour.fltLeft, _nodMech.fltFuel * 100.0, _nodMission.nodSwarm.get_alive_count(), _nodMission.nodSwarm.intKilled, _nodMission.nodScrap.intCount])
	bolOk = bolOk and _nodMission.intStage == Mission.Stage.RESULT
	print("[mission_run] %s" % ("ok, won" if bolOk and _nodMission.bolWon else "ok, but lost the mech" if bolOk else "FAILED"))
	quit(0 if bolOk else 1)


## Whether a mech can walk at every heap.
func _check_heaps() -> bool:
	var bolOk: bool = true
	for nodHeap: Node3D in _nodMission.nodScrap.nodHeaps.get_children():
		var fltSlope: float = rad_to_deg(atan(_nodMech.nodGround.get_slope(nodHeap.global_position.x, nodHeap.global_position.z, 4.0).length()))
		if fltSlope > 32.0:
			print("[mission_run] FAIL  %s lies on a slope of %.0f degrees" % [nodHeap.name, fltSlope])
			bolOk = false
	return bolOk


func _steer() -> void:
	var vc3Feet: Vector3 = _nodMech.objMover.vc3Position
	var vc2Mech: Vector2 = Vector2(vc3Feet.x, vc3Feet.z)
	var bolBack: bool = _nodMission.intStage == Mission.Stage.BACK
	var vc2Pad: Vector2 = _nodMission.resValley.get_pad("extraction" if bolBack else "goal").vc2Place
	var vc2Way: Vector2 = _nodMission.resValley.get_next_point(vc2Mech, vc2Pad) - vc2Mech
	var objOrders: MechOrders = _nodMech.objOrders
	var vc3Target: Vector3 = _find_target()
	var bolClose: bool = vc3Target != Vector3.INF and vc3Target.distance_to(vc3Feet) < 40.0
	var vc3Look: Vector3 = Vector3(vc2Way.x, 0.0, vc2Way.y)
	if vc3Target != Vector3.INF:
		vc3Look = vc3Target - _nodMech.nodHead.global_position
	objOrders.fltYaw = rotate_toward(objOrders.fltYaw, atan2(-vc3Look.x, -vc3Look.z), 0.05)
	objOrders.fltPitch = clampf(move_toward(objOrders.fltPitch, atan2(vc3Look.y, Vector2(vc3Look.x, vc3Look.z).length()), 0.04), -1.4, 1.4)
	if bolBack and vc2Way.length() < 20.0:
		vc2Way = Vector2.from_angle(_nodMission.fltTime * 0.7) * 10.0 # Round and round on the pad.
	objOrders.vc2Move = vc2Way.normalized().rotated(objOrders.fltYaw)
	objOrders.bolFireLeft = vc3Target != Vector3.INF
	objOrders.bolFireRight = objOrders.bolFireLeft
	var bolBraking: bool = _nodMech.get_clearance() < 90.0 and _nodMech.objMover.vc3Velocity.y < -25.0
	objOrders.bolJet = bolBraking or (bolClose and fmod(_nodMission.fltTime, 6.0) < 1.2)


## The middle of the nearest insect that hunts the mech, or else of a nest close by, or INF.
func _find_target() -> Vector3:
	var vc3Feet: Vector3 = _nodMech.objMover.vc3Position
	var vc3Best: Vector3 = Vector3.INF
	var fltBest: float = 110.0
	for nodChild: Node in _nodMission.nodSwarm.get_children():
		var nodInsect: Insect = nodChild as Insect
		if nodInsect != null and nodInsect.is_alive() and nodInsect.is_hunting() and nodInsect.vc3Position.distance_to(vc3Feet) < fltBest:
			fltBest = nodInsect.vc3Position.distance_to(vc3Feet)
			vc3Best = nodInsect.vc3Position + Vector3.UP * 1.2
	if vc3Best == Vector3.INF:
		for nodNest: InsectNest in _nodMission.nodNests.get_children():
			if nodNest.bolStanding and nodNest.global_position.distance_to(vc3Feet) < 140.0:
				vc3Best = nodNest.global_position + Vector3.UP * 4.0
	return vc3Best
