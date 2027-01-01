extends SceneTree
## Checks the hangar: prices, repairs, upgrades, buying and fitting guns, saving and loading, and the new guns on flat made-up ground. Takes seconds. It saves to
## files of its own, never the player's campaign. Fails with an exit code. Run: godot --headless --fixed-fps 60 --path . -s tools/hangar_test.gd

class FlatGround extends Ground:
	func get_height(_fltX: float, _fltZ: float) -> float:
		return 0.0

	func find_hit(vc3From: Vector3, vc3To: Vector3) -> Vector3:
		return vc3From.lerp(vc3To, vc3From.y / (vc3From.y - vc3To.y)) if vc3To.y < 0.0 and vc3From.y > 0.0 else Vector3.INF

const STR_FILE: String = "user://hangar_test.cfg"

var _intFailures: int = 0
var _nodMech: Mech
var _nodHangar: Hangar
var _nodBattle: Battle


func _init() -> void:
	_run()


func _check(strWhat: String, bolOk: bool, strDetail: String) -> void:
	print("%s  %s  (%s)" % ["ok   " if bolOk else "FAIL ", strWhat, strDetail])
	if not bolOk:
		_intFailures += 1


func _run() -> void:
	seed(1)
	_remove_files()
	var nodMain: Node = (load("res://game/main.tscn") as PackedScene).instantiate() # Only for its hangar.
	_nodHangar = nodMain.get_node("Hangar") as Hangar
	nodMain.remove_child(_nodHangar)
	_nodHangar.owner = null
	nodMain.free()
	var nodGround: FlatGround = FlatGround.new()
	root.add_child(nodGround)
	_nodBattle = (load("res://game/combat/battle.tscn") as PackedScene).instantiate() as Battle
	_nodBattle.nodGround = nodGround
	root.add_child(_nodBattle)
	_nodMech = (load("res://game/mech/mech.tscn") as PackedScene).instantiate() as Mech
	_nodMech.nodGround = nodGround
	_nodMech.nodBattle = _nodBattle
	root.add_child(_nodMech)
	_nodHangar.nodMech = _nodMech
	root.add_child(_nodHangar)
	await process_frame
	_test_wares()
	_test_repairs()
	_test_upgrades()
	_test_guns()
	_test_saving()
	await _test_shooting()
	_remove_files()
	print("[hangar_test] %d failed" % _intFailures)
	quit(1 if _intFailures > 0 else 0)


func _remove_files() -> void:
	for strEnd: String in ["", ".new", ".broken"]:
		if FileAccess.file_exists(STR_FILE + strEnd):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(STR_FILE + strEnd))


## As at the start of a mission.
func _start() -> void:
	_nodHangar.fit_out()
	_nodMech.start(Vector2.ZERO, Vector2.UP, true)
	_nodHangar.set_armour()


func _begin(intScrap: int) -> void:
	_nodHangar.open("")
	_nodHangar.objCampaign.intScrap = intScrap
	_nodHangar.look()
	_start()


func _choose(intRow: int) -> void:
	while _nodHangar.intRow != intRow:
		_nodHangar.move(Vector2i.DOWN)


func _get_scrap() -> int:
	return _nodHangar.objCampaign.intScrap


func _test_wares() -> void:
	_begin(0)
	var bolOk: bool = true
	var strIdArray: Array[String] = []
	for resUpgrade: Upgrade in _nodHangar.resUpgradeArray:
		strIdArray.append(resUpgrade.strId)
		bolOk = bolOk and resUpgrade.strName != "" and not resUpgrade.intPriceArray.is_empty() and not resUpgrade.dicAdd.is_empty()
		for strNumber: String in resUpgrade.dicAdd:
			bolOk = bolOk and strNumber in _nodMech.resStats
	for resGun: GunStats in _nodHangar.resGunArray:
		strIdArray.append(resGun.strId)
		bolOk = bolOk and resGun.strName != "" and resGun.scnModel != null and (resGun.intPrice > 0) != (resGun == _nodHangar.resGunArray[0])
	for strId: String in strIdArray:
		bolOk = bolOk and strId != "" and strIdArray.count(strId) == 1
	_check("everything for sale has a name, an id of its own, a price and an effect", bolOk, ", ".join(strIdArray))
	_check("a new campaign has the plain mech", _nodMech.nodArmour.fltLeft == 100.0 and _nodMech.nodArms.nodGunLeft.resGun.strId == "autocannon", "")


func _test_repairs() -> void:
	_begin(0)
	_nodMech.nodArmour.fltLeft = 70.0
	_nodHangar.finish(true, 10)
	_start()
	_check("damage and scrap stay after a mission", _nodMech.nodArmour.fltLeft == 70.0 and _get_scrap() == 10, "%.0f armour, %d scrap" % [_nodMech.nodArmour.fltLeft, _get_scrap()])
	_nodHangar.use()
	_check("too little scrap mends a part", _nodMech.nodArmour.fltLeft == 90.0 and _get_scrap() == 0, "%.0f armour, %d scrap" % [_nodMech.nodArmour.fltLeft, _get_scrap()])
	_nodHangar.use()
	_check("and none mends nothing", _nodMech.nodArmour.fltLeft == 90.0 and _get_scrap() == 0, _nodHangar.get_hint())
	_nodHangar.objCampaign.intScrap = 50
	_nodHangar.use()
	_nodHangar.use()
	_check("enough mends it all, once", _nodMech.nodArmour.fltLeft == 100.0 and _get_scrap() == 45, "%.0f armour, %d scrap" % [_nodMech.nodArmour.fltLeft, _get_scrap()])
	_nodMech.nodArmour.fltLeft = 0.0
	_nodHangar.finish(false, 5)
	_start()
	_check("a lost mech comes back with half its armour, and the scrap is kept", _nodMech.nodArmour.fltLeft == 50.0 and _get_scrap() == 50 and _nodHangar.objCampaign.intMechsLost == 1, "%.0f armour" % _nodMech.nodArmour.fltLeft)


func _test_upgrades() -> void:
	_begin(100)
	_nodHangar.objCampaign.fltDamage = 20.0
	_start()
	_choose(3)
	_nodHangar.use()
	_check("plates add armour, and mend nothing", _nodMech.nodArmour.fltMost == 125.0 and _nodMech.nodArmour.fltLeft == 105.0 and _get_scrap() == 60, "%.0f of %.0f, %d scrap" % [_nodMech.nodArmour.fltLeft, _nodMech.nodArmour.fltMost, _get_scrap()])
	_nodHangar.use()
	_check("the next step is dearer: not enough scrap for it", _nodMech.nodArmour.fltMost == 125.0 and _get_scrap() == 60, _nodHangar.get_hint())
	_nodHangar.objCampaign.intScrap = 5000
	for intUpgrade: int in _nodHangar.resUpgradeArray.size():
		_choose(3 + intUpgrade)
		for intTime: int in 5:
			_nodHangar.use()
	var resStats: MechStats = _nodMech.resStats
	var intCost: int = 0
	for resUpgrade: Upgrade in _nodHangar.resUpgradeArray:
		for intPrice: int in resUpgrade.intPriceArray:
			intCost += intPrice
	_check("no more steps than there are", resStats.fltArmour == 175.0 and resStats.fltRefillTime == 15.0 and resStats.fltEnergyTime == 3.0 and resStats.fltFlightTime == 10.5 and 5000 - _get_scrap() == intCost - 40, "all of them cost %d" % intCost)
	_start()
	_start()
	_check("a new mission doesn't add them again", _nodMech.resStats.fltArmour == 175.0 and (load("res://game/mech/junker.tres") as MechStats).fltArmour == 100.0, "%.0f" % _nodMech.resStats.fltArmour)
	_choose(_nodHangar.get_row_count() - 1)
	_nodHangar.use()
	_check("start over asks first", _get_scrap() > 0, _nodHangar.get_hint())
	_nodHangar.move(Vector2i.UP)
	_nodHangar.move(Vector2i.DOWN)
	_nodHangar.use()
	_check("and again after choosing something else", _get_scrap() > 0, _nodHangar.get_hint())
	_nodHangar.use()
	_check("then everything is gone", _get_scrap() == 0 and _nodMech.nodArmour.fltMost == 100.0 and _nodMech.nodArmour.fltLeft == 100.0, "%.0f armour" % _nodMech.nodArmour.fltMost)


func _test_guns() -> void:
	_begin(70)
	var nodLeft: GunArm = _nodMech.nodArms.nodGunLeft
	var nodRight: GunArm = _nodMech.nodArms.nodGunRight
	_choose(1)
	_nodHangar.use()
	_check("the gun it has can't be bought", _get_scrap() == 70, _nodHangar.get_hint())
	_nodHangar.move(Vector2i.RIGHT)
	_nodHangar.use()
	_check("a bought gun is on that arm only", _get_scrap() == 10 and nodLeft.resGun.strId == "scattergun" and nodRight.resGun.strId == "autocannon" and nodLeft.nodHand.get_child_count() == 1 and nodLeft.nodGun.strModelId == "weapon/scattergun", "%d scrap" % _get_scrap())
	_choose(2)
	_nodHangar.move(Vector2i.RIGHT)
	_nodHangar.use()
	_check("the other arm gets one for nothing", _get_scrap() == 10 and nodRight.resGun.strId == "scattergun", "%d scrap" % _get_scrap())
	_nodHangar.move(Vector2i.RIGHT)
	_nodHangar.use()
	_check("no gun without the scrap for it", nodRight.resGun.strId == "scattergun", _nodHangar.get_hint())
	_nodHangar.move(Vector2i.RIGHT)
	_nodHangar.use()
	_check("the first gun can always go back", nodRight.resGun.strId == "autocannon" and _get_scrap() == 10, nodRight.resGun.strName)


func _test_saving() -> void:
	_nodHangar.open(STR_FILE)
	_start()
	_nodMech.nodArmour.fltLeft = 80.0
	_nodHangar.finish(true, 200)
	_start()
	_choose(1)
	_nodHangar.move(Vector2i.RIGHT)
	_nodHangar.use()
	_choose(3)
	_nodHangar.use()
	_nodHangar.open(STR_FILE)
	_start()
	_check("a campaign is as it was after loading", _get_scrap() == 100 and _nodMech.nodArmour.fltMost == 125.0 and _nodMech.nodArmour.fltLeft == 105.0 and _nodMech.nodArms.nodGunLeft.resGun.strId == "scattergun"
			and _nodMech.nodArms.nodGunRight.resGun.strId == "autocannon" and _nodHangar.objCampaign.intMissionsWon == 1 and not _nodHangar.bolSaveFailed, "%d scrap" % _get_scrap())
	_nodHangar.objCampaign.strGunArray = ["gone"]
	_nodHangar.objCampaign.strGunLeft = "gone"
	_nodHangar.objCampaign.dicSteps = {"plating": 99, "gone": 2}
	_start()
	_check("guns and steps that the game doesn't have do no harm", _nodMech.nodArms.nodGunLeft.resGun.strId == "autocannon" and _nodMech.resStats.fltArmour == 175.0, "%.0f armour" % _nodMech.resStats.fltArmour)
	var filBroken: FileAccess = FileAccess.open(STR_FILE, FileAccess.WRITE)
	filBroken.store_string("[campaign]\nversion=99\nscrap=7\n")
	filBroken.close()
	_nodHangar.open(STR_FILE)
	_check("a file it can't read is kept, and a new campaign starts", _get_scrap() == 0 and FileAccess.file_exists(STR_FILE + ".broken"), "")


func _wait(fltTime: float) -> void:
	for intStep: int in roundi(fltTime * 60.0):
		await physics_frame


func _add_target(vc3Place: Vector3) -> PracticeTarget:
	var nodTarget: PracticeTarget = (load("res://game/combat/practice_target.tscn") as PackedScene).instantiate() as PracticeTarget
	nodTarget.nodBattle = _nodBattle
	nodTarget.position = vc3Place
	root.add_child(nodTarget)
	nodTarget.nodArmour.fltMost = 1000.0
	nodTarget.nodArmour.mend()
	return nodTarget


## The damage that one shot of the left gun does to a target this far away, and to one 5 m beside that.
func _shoot(fltAway: float) -> Vector2:
	_nodMech.start(Vector2.ZERO, Vector2.UP, true)
	_nodMech.objOrders.fltPitch = -atan2(4.0, fltAway)
	var nodTarget: PracticeTarget = _add_target(Vector3(0.0, 0.0, -fltAway))
	var nodBeside: PracticeTarget = _add_target(Vector3(5.0, 0.0, -fltAway))
	await _wait(0.6)
	_nodMech.objOrders.bolFireLeft = true
	await _wait(0.05)
	_nodMech.objOrders.bolFireLeft = false
	await _wait(1.5)
	var vc2Done: Vector2 = Vector2(1000.0 - nodTarget.nodArmour.fltLeft, 1000.0 - nodBeside.nodArmour.fltLeft)
	nodTarget.free()
	nodBeside.free()
	return vc2Done


func _test_shooting() -> void:
	var nodLeft: GunArm = _nodMech.nodArms.nodGunLeft
	nodLeft.fit(_nodHangar.resGunArray[1])
	var vc2Near: Vector2 = await _shoot(20.0)
	var vc2Far: Vector2 = await _shoot(55.0)
	_check("the scattergun is for close by", vc2Near.x >= 48.0 and vc2Far.x < vc2Near.x * 0.7, "%.0f damage at 20 m, %.0f at 55 m" % [vc2Near.x, vc2Far.x])
	nodLeft.fit(_nodHangar.resGunArray[2])
	var vc2Rocket: Vector2 = await _shoot(60.0)
	_check("a rocket also hurts what stands beside it", vc2Rocket.x == 60.0 and vc2Rocket.y > 20.0 and vc2Rocket.y < 60.0, "%.0f and %.0f" % [vc2Rocket.x, vc2Rocket.y])
	_check("it costs a round and no energy", nodLeft.intRounds == 15 and _nodMech.fltEnergy == 1.0, "%d left" % nodLeft.intRounds)
	_nodMech.objOrders.bolFireLeft = true
	await _wait(16.0)
	_check("without rounds it is silent", nodLeft.intRounds == 0 and _nodBattle.get_shot_count() == 0, "%d left" % nodLeft.intRounds)
	_check("the dashboard says so", (_nodMech.get_node("Seat/Cockpit") as Cockpit).nodRounds.visible and (_nodMech.get_node("Seat/Cockpit") as Cockpit).lblRounds.text.begins_with("0"), (_nodMech.get_node("Seat/Cockpit") as Cockpit).lblRounds.text)
	_nodMech.objOrders.let_go()
	_nodMech.start(Vector2.ZERO, Vector2.UP, true)
	_check("a new mission brings new ones", nodLeft.intRounds == 16, "%d" % nodLeft.intRounds)
