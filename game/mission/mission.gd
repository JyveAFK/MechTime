class_name Mission
extends Node
## One mission from start to end: the briefing in the carrier, the drop, the way to the goal, the fight back, the extraction and the result. At
## zero armour the pilot is thrown out, and the mission starts again. In the carrier the cockpit's screen also has the Hangar. It only says when things happen: the numbers and texts are in its
## MissionPlan. begin() starts it, once the ground's height is known.

signal stage_changed(intStage: Stage)

enum Stage {
	WAIT, ## In the carrier, above the drop.
	OUT, ## From the drop to the goal.
	BACK, ## From the goal to the extraction.
	LIFT, ## Pulled up into the carrier.
	EJECT, ## Thrown out of the lost mech.
	RESULT,
}

@export var resPlan: MissionPlan
@export var resValley: ValleySettings
@export var nodMech: Mech
@export var nodInput: PlayerInput
@export var nodCockpit: Cockpit
@export var nodCarrier: Carrier
@export var nodSwarm: Swarm
@export var nodScrap: ScrapField
## Holds the nests, to count those that were destroyed.
@export var nodNests: Node
@export var nodHangar: Hangar

var intStage: Stage = Stage.WAIT
## The land round the drop is finished. No launch before that.
var bolLandReady: bool = false
var bolAccepted: bool = false
var bolWon: bool = false
## Seconds since the launch.
var fltTime: float = 0.0

## The screen shows the hangar rather than the briefing.
var bolHangarPage: bool = false

var _bolBriefingNext: bool = false # After the hangar, rather than folding the screen away.
var _bolLanded: bool = false # Since the launch.
var _bolCalled: bool = false # The carrier is on its way to the extraction.
var _fltGroup: float = 0.0
var _fltEject: float = 0.0
var _strResult: String = ""


func _ready() -> void:
	set_physics_process(false)
	nodInput.screen_asked.connect(ask_screen)
	nodInput.use_asked.connect(ask_use)
	nodInput.launch_asked.connect(ask_launch)
	nodInput.menu_asked.connect(ask_menu)
	nodMech.nodArmour.broke.connect(_on_mech_broke)
	nodMech.landed.connect(func(_fltSpeed: float) -> void: _bolLanded = true)
	nodSwarm.died.connect(func(nodInsect: Insect) -> void: nodScrap.drop(nodInsect.vc3Position, 1))
	nodMech.crushed.connect(func(vc3Place: Vector3) -> void: nodScrap.drop(vc3Place, nodScrap.intCrushPieces))
	for nodNest: InsectNest in nodNests.get_children():
		nodNest.nodArmour.broke.connect(func(_objHit: Hit) -> void: nodScrap.drop(nodNest.global_position, nodScrap.intNestPieces))


## Everything as at the start, with the mech in the carrier above the drop.
func begin() -> void:
	bolAccepted = false
	_put_in_carrier()
	nodCockpit.nodScreen.nodMap.lay_out(resValley, nodNests)
	set_physics_process(true)
	_go(Stage.WAIT)


## Pulls the screen down, or folds it away. In the carrier the hangar comes in between.
func ask_screen() -> void:
	var nodScreen: MissionScreen = nodCockpit.nodScreen
	if intStage == Stage.OUT or intStage == Stage.BACK:
		nodScreen.bolOpen = not nodScreen.bolOpen
	elif intStage == Stage.WAIT:
		if nodScreen.bolOpen and not bolHangarPage:
			_open_hangar(false)
		elif nodScreen.bolOpen and not _bolBriefingNext:
			nodScreen.bolOpen = false
		else:
			nodScreen.bolOpen = true
			bolHangarPage = false
			_bolBriefingNext = false


func ask_menu(vc2Way: Vector2i) -> void:
	if intStage == Stage.WAIT and nodCockpit.nodScreen.bolOpen and bolHangarPage:
		nodHangar.move(vc2Way)


## Accepts the briefing, buys in the hangar, or leaves the result.
func ask_use() -> void:
	if intStage == Stage.WAIT and nodCockpit.nodScreen.bolOpen and bolHangarPage:
		nodHangar.use()
	elif intStage == Stage.WAIT and nodCockpit.nodScreen.bolOpen:
		bolAccepted = true
		nodCockpit.nodScreen.bolOpen = false
	elif intStage == Stage.RESULT:
		var bolAgain: bool = not bolWon
		begin()
		bolAccepted = bolAgain # Whoever lost has read it.
		_open_hangar(not bolAgain)


func ask_launch() -> void:
	if intStage != Stage.WAIT or not bolAccepted or not bolLandReady:
		return
	nodCockpit.nodScreen.bolOpen = false
	nodMech.nodArmour.bolSafe = false
	nodCarrier.leave()
	_go(Stage.OUT)
	nodMech.release()


func _open_hangar(bolThenBriefing: bool) -> void:
	nodHangar.look()
	bolHangarPage = true
	_bolBriefingNext = bolThenBriefing
	nodCockpit.nodScreen.bolOpen = true


func get_nests_destroyed() -> int:
	return nodNests.get_children().filter(func(nodNest: Node) -> bool: return not (nodNest as InsectNest).bolStanding).size()


func _go(intNext: Stage) -> void:
	intStage = intNext
	nodInput.bolPlaying = intNext == Stage.OUT or intNext == Stage.BACK
	nodInput.bolLooking = true
	stage_changed.emit(intNext)
	print("[Mission] %s, %.0f s after the launch" % [(Stage.keys()[intNext] as String).to_lower(), fltTime])


func _put_in_carrier() -> void:
	fltTime = 0.0
	_bolLanded = false
	_bolCalled = false
	nodSwarm.restart()
	nodScrap.restart()
	var vc2Drop: Vector2 = resValley.get_pad(resPlan.strDrop).vc2Place
	nodHangar.fit_out()
	nodMech.start(vc2Drop, resValley.get_way_on(vc2Drop), true)
	nodHangar.set_armour()
	nodMech.nodArmour.bolSafe = true
	nodMech.hold(nodMech.objMover.vc3Position + Vector3.UP * resPlan.fltDropHeight)
	nodCarrier.wait_at(nodMech.vc3Held, nodMech.objOrders.fltYaw)
	nodCockpit.nodScreen.bolOpen = false
	bolHangarPage = false
	_bolBriefingNext = false


func _physics_process(fltDelta: float) -> void:
	match intStage:
		Stage.OUT:
			fltTime += fltDelta
			if _is_on_pad(resPlan.strGoal):
				_fltGroup = resPlan.fltGroupFirst
				_go(Stage.BACK)
		Stage.BACK:
			fltTime += fltDelta
			_send_groups(fltDelta)
			if _is_on_pad(resPlan.strExtraction):
				if not _bolCalled:
					_bolCalled = true
					var vc3Pad: Vector3 = _on_ground(resValley.get_pad(resPlan.strExtraction).vc2Place)
					nodCarrier.come_to(vc3Pad + Vector3.UP * resPlan.fltCarrierHeight, resPlan.fltCarrierTime)
				elif nodCarrier.bolThere:
					nodMech.nodArmour.bolSafe = true
					nodMech.carry()
					nodCockpit.nodScreen.bolOpen = false
					_go(Stage.LIFT)
		Stage.LIFT:
			nodMech.vc3Held = nodMech.vc3Held.move_toward(nodCarrier.position, resPlan.fltLiftSpeed * fltDelta)
			if nodMech.vc3Held == nodCarrier.position:
				_finish(true)
		Stage.EJECT:
			_fltEject += fltDelta
			if _fltEject >= resPlan.fltEjectTime:
				_finish(false)


func _process(_fltDelta: float) -> void:
	if not is_physics_processing():
		return
	if intStage == Stage.EJECT:
		nodMech.fltEjected = resPlan.fltEjectHeight * ease(clampf(_fltEject / resPlan.fltEjectTime, 0.0, 1.0), 0.45)
	var nodScreen: MissionScreen = nodCockpit.nodScreen
	nodMech.nodArms.nodCrosshair.visible = nodInput.bolPlaying and not nodScreen.bolOpen
	nodScreen.show_line(_get_line(), nodHangar.objCampaign.intScrap if intStage == Stage.WAIT or intStage == Stage.RESULT else nodScrap.intCount)
	_point_compass()
	if nodScreen.bolOpen:
		_fill_screen()
		nodScreen.nodMap.show_mech(nodMech.position, nodMech.objOrders.fltYaw)


## Whether the mech is on this pad, or just above it.
func _is_on_pad(strPad: String) -> bool:
	var resPad: ValleyPad = resValley.get_pad(strPad)
	var vc3Feet: Vector3 = nodMech.objMover.vc3Position
	return Vector2(vc3Feet.x, vc3Feet.z).distance_to(resPad.vc2Place) < resPad.fltRadius and nodMech.get_clearance() < resPlan.fltThereHeight


## The beacon wakes the valley: more and more of them come, mostly from ahead.
func _send_groups(fltDelta: float) -> void:
	_fltGroup -= fltDelta
	if _fltGroup > 0.0:
		return
	_fltGroup = resPlan.fltGroupEach
	if nodSwarm.get_alive_count() > resPlan.intGroupMost:
		return
	var vc2Mech: Vector2 = Vector2(nodMech.objMover.vc3Position.x, nodMech.objMover.vc3Position.z)
	var vc2Way: Vector2 = (resValley.get_next_point(vc2Mech, resValley.get_pad(resPlan.strExtraction).vc2Place) - vc2Mech).normalized()
	if vc2Way == Vector2.ZERO:
		vc2Way = Vector2.UP
	var vc2Middle: Vector2 = vc2Mech + vc2Way.rotated(randf_range(-0.8, 0.8)) * randf_range(resPlan.fltGroupNear, resPlan.fltGroupFar)
	for intInsect: int in resPlan.intGroup:
		var vc2Place: Vector2 = vc2Middle + Vector2.from_angle(TAU * float(intInsect) / float(resPlan.intGroup)) * 6.0
		nodSwarm.send(vc2Place, _on_ground(vc2Place), nodMech.nodArmour.get_parent() as PhysicsBody3D)


func _on_mech_broke(_objHit: Hit) -> void:
	if intStage != Stage.OUT and intStage != Stage.BACK:
		return
	nodMech.nodBattle.nodEffects.show_blast(nodMech.position + Vector3.UP * 4.0)
	nodCockpit.nodScreen.bolOpen = false
	_fltEject = 0.0
	_go(Stage.EJECT)


func _finish(bolDone: bool) -> void:
	bolWon = bolDone
	var intReward: int = resPlan.intReward if bolWon else 0
	nodHangar.finish(bolWon, nodScrap.intCount + intReward)
	_strResult = "Time  %s\nInsects killed  %d\nNests destroyed  %d of %d\nArmour left  %.0f%%\n\nScrap collected  %d\nReward  %d\nScrap to spend  %d" % [_get_clock(), nodSwarm.intKilled, get_nests_destroyed(),
			nodNests.get_child_count(), 100.0 * nodMech.nodArmour.fltLeft / nodMech.nodArmour.fltMost, nodScrap.intCount, intReward, nodHangar.objCampaign.intScrap]
	print("[Mission] %s: %s" % ["done" if bolWon else "mech lost", _strResult.replace("\n", ", ")])
	var fltTook: float = fltTime
	if not bolWon:
		_put_in_carrier()
		fltTime = fltTook
	_go(Stage.RESULT)
	nodCockpit.nodScreen.bolOpen = true


func _get_line() -> String:
	match intStage:
		Stage.WAIT:
			if nodCockpit.nodScreen.bolOpen and bolHangarPage:
				return "W / S: CHOOSE"
			if not bolAccepted:
				return "R / Y: ACCEPT" if nodCockpit.nodScreen.bolOpen else "TAB / VIEW: BRIEFING"
			return "SPACE / A: LAUNCH" if bolLandReady else "WAITING FOR THE VALLEY"
		Stage.OUT:
			return resPlan.strOrderOut if _bolLanded or nodMech.objMover.bolOnGround else "SPACE / A: BRAKE"
		Stage.BACK:
			if not _bolCalled:
				return resPlan.strOrderBack
			if not nodCarrier.bolThere:
				return "HOLD ON. CARRIER IN %d S" % ceili(nodCarrier.get_time_left())
			return "GET ON THE PAD"
		Stage.LIFT:
			return "GOING UP"
		Stage.RESULT:
			return "R / Y: GO ON"
	return ""


func _fill_screen() -> void:
	var nodScreen: MissionScreen = nodCockpit.nodScreen
	match intStage:
		Stage.WAIT:
			if bolHangarPage:
				nodScreen.show_hangar(nodHangar, "HANGAR: %d SCRAP" % nodHangar.objCampaign.intScrap, "%s      TAB / VIEW: %s" % [
						"COULD NOT SAVE" if nodHangar.bolSaveFailed else nodHangar.get_hint(), "BRIEFING" if _bolBriefingNext else "CLOSE"])
			else:
				nodScreen.show_page(resPlan.strTitle, resPlan.strBriefing, "%s      TAB / VIEW: HANGAR" % ("SPACE / A: LAUNCH" if bolAccepted else "R / Y: ACCEPT"))
		Stage.OUT, Stage.BACK:
			var bolBack: bool = intStage == Stage.BACK
			nodScreen.show_page(resPlan.strTitle, "%s  %s\n%s  %s\n\nTime  %s\nInsects killed  %d\nNests destroyed  %d of %d\nScrap  %d" % ["DONE" if bolBack else "NOW", resPlan.strOrderOut,
					"NOW" if bolBack else "THEN", resPlan.strOrderBack, _get_clock(), nodSwarm.intKilled, get_nests_destroyed(), nodNests.get_child_count(), nodScrap.intCount], "TAB / VIEW: CLOSE")
		Stage.RESULT:
			nodScreen.show_page("MISSION DONE" if bolWon else "MECH LOST", _strResult, "R / Y: HANGAR")


## The arrow shows the way through the valley, not straight through the cliffs.
func _point_compass() -> void:
	var strPad: String = resPlan.strExtraction if intStage == Stage.BACK or intStage == Stage.LIFT else resPlan.strGoal
	var vc2Pad: Vector2 = resValley.get_pad(strPad).vc2Place
	var vc2Mech: Vector2 = Vector2(nodMech.position.x, nodMech.position.z)
	var vc2Next: Vector2 = resValley.get_next_point(vc2Mech, vc2Pad)
	nodCockpit.strPlace = strPad if intStage != Stage.RESULT else ""
	nodCockpit.vc3Place = Vector3(vc2Next.x, 0.0, vc2Next.y)
	nodCockpit.fltPlaceAway = resValley.get_way_length(vc2Mech, vc2Pad)


func _get_clock() -> String:
	return "%d:%02d" % [floori(fltTime / 60.0), floori(fmod(fltTime, 60.0))]


func _on_ground(vc2Place: Vector2) -> Vector3:
	return Vector3(vc2Place.x, nodMech.nodGround.get_height(vc2Place.x, vc2Place.y), vc2Place.y)
