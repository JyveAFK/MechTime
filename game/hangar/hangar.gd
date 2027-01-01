class_name Hangar
extends Node
## What happens between missions: repairs, upgrades and other guns, all paid with scrap. Holds the campaign, and fits the mech out as the
## campaign says. HangarScreen shows its rows; Mission says when the player may use them. Without open() nothing is saved.

enum Row { REPAIR, GUN_LEFT, GUN_RIGHT, UPGRADE, START_OVER }

@export var nodMech: Mech
## The first one comes with the mech.
@export var resGunArray: Array[GunStats] = []
@export var resUpgradeArray: Array[Upgrade] = []
## Scrap for each point of armour.
@export var fltRepairPrice: float = 0.5
## The crew mends the mech up to this part of its armour for nothing, so that nobody gets stuck. A lost mech comes back with this much.
@export_range(0.0, 1.0) var fltFreePart: float = 0.5

var objCampaign: Campaign = Campaign.new()
## The row that is chosen, counted from the top.
var intRow: int = 0
var bolSaveFailed: bool = false

var _strFile: String = ""
var _resPlain: MechStats = null # The mech's own numbers, without upgrades.
var _intSeen: int = 0 # Which gun a gun's row shows.
var _bolSure: bool = false # Start over was pressed once.


## Goes on with the campaign in this file, or starts one that will be saved there. "" = one that isn't saved.
func open(strFile: String) -> void:
	_strFile = strFile
	objCampaign = Campaign.new()
	if strFile != "" and objCampaign.load_from(strFile):
		print("[Hangar] campaign from %s: %d scrap, %d missions won" % [ProjectSettings.globalize_path(strFile), objCampaign.intScrap, objCampaign.intMissionsWon])


## Gives the mech its upgrades and guns. Mech.start() has to come after it, and then set_armour().
func fit_out() -> void:
	_tidy()
	if _resPlain == null:
		_resPlain = nodMech.resStats
	var resStats: MechStats = _resPlain.duplicate() as MechStats
	for resUpgrade: Upgrade in resUpgradeArray:
		for strNumber: String in resUpgrade.dicAdd:
			if not strNumber in resStats:
				push_error("%s adds to %s, which MechStats doesn't have" % [resUpgrade.strName, strNumber])
				continue
			resStats.set(strNumber, float(resStats.get(strNumber)) + resUpgrade.dicAdd[strNumber] * float(get_steps(resUpgrade)))
	nodMech.resStats = resStats
	nodMech.nodArms.nodGunLeft.fit(_find_gun(objCampaign.strGunLeft))
	nodMech.nodArms.nodGunRight.fit(_find_gun(objCampaign.strGunRight))
	nodMech.nodArms.show_plates(int(objCampaign.dicSteps.get("plating", 0)))


## The armour that is left from the last mission.
func set_armour() -> void:
	nodMech.nodArmour.fltMost = nodMech.resStats.fltArmour
	objCampaign.fltDamage = clampf(objCampaign.fltDamage, 0.0, nodMech.nodArmour.fltMost * (1.0 - fltFreePart))
	nodMech.nodArmour.fltLeft = nodMech.nodArmour.fltMost - objCampaign.fltDamage


## Books a mission.
func finish(bolWon: bool, intScrap: int) -> void:
	objCampaign.intScrap += intScrap
	objCampaign.fltDamage = nodMech.nodArmour.fltMost - nodMech.nodArmour.fltLeft
	if bolWon:
		objCampaign.intMissionsWon += 1
	else:
		objCampaign.intMechsLost += 1
	_save()


func get_steps(resUpgrade: Upgrade) -> int:
	return clampi(int(objCampaign.dicSteps.get(resUpgrade.strId, 0)), 0, resUpgrade.intPriceArray.size())


func get_row_count() -> int:
	return resUpgradeArray.size() + 4


## Chooses the first row.
func look() -> void:
	intRow = 0
	_bolSure = false


## Up and down choose a row, left and right a gun.
func move(vc2Way: Vector2i) -> void:
	_bolSure = false
	if vc2Way.y != 0:
		intRow = posmod(intRow + vc2Way.y, get_row_count())
		_intSeen = _find_place(_get_fitted())
	elif _get_kind(intRow) in [Row.GUN_LEFT, Row.GUN_RIGHT]:
		_intSeen = posmod(_intSeen + vc2Way.x, resGunArray.size())


## Buys, repairs or fits what the chosen row shows.
func use() -> void:
	var intPrice: int = _get_price()
	match _get_kind(intRow):
		Row.REPAIR:
			var intPay: int = mini(intPrice, objCampaign.intScrap)
			if intPay == 0:
				return
			objCampaign.intScrap -= intPay
			objCampaign.fltDamage = 0.0 if intPay == intPrice else objCampaign.fltDamage - float(intPay) / fltRepairPrice
		Row.GUN_LEFT, Row.GUN_RIGHT:
			var strGun: String = resGunArray[_intSeen].strId
			if intPrice > objCampaign.intScrap or strGun == _get_fitted():
				return
			if intPrice > 0:
				objCampaign.intScrap -= intPrice
				objCampaign.strGunArray.append(strGun)
			if _get_kind(intRow) == Row.GUN_LEFT:
				objCampaign.strGunLeft = strGun
			else:
				objCampaign.strGunRight = strGun
		Row.UPGRADE:
			if intPrice == 0 or intPrice > objCampaign.intScrap:
				return
			objCampaign.intScrap -= intPrice
			objCampaign.dicSteps[_get_upgrade(intRow).strId] = get_steps(_get_upgrade(intRow)) + 1
		Row.START_OVER:
			if not _bolSure:
				_bolSure = true
				return
			_bolSure = false
			objCampaign = Campaign.new()
	fit_out()
	set_armour()
	_save()


## One row for the screen: its name, what there is now, and its price.
func get_row(intAny: int) -> PackedStringArray:
	match _get_kind(intAny):
		Row.REPAIR:
			var nodArmour: Armour = nodMech.nodArmour
			return ["REPAIRS", "%d / %d" % [roundi(nodArmour.fltLeft), roundi(nodArmour.fltMost)], str(_get_repair_price()) if objCampaign.fltDamage > 0.0 else "-"]
		Row.GUN_LEFT, Row.GUN_RIGHT:
			var bolLeft: bool = _get_kind(intAny) == Row.GUN_LEFT
			var strFitted: String = objCampaign.strGunLeft if bolLeft else objCampaign.strGunRight
			var resGun: GunStats = resGunArray[_intSeen] if intAny == intRow else _find_gun(strFitted)
			var strPrice: String = "FITTED" if resGun.strId == strFitted else "YOURS" if _owns(resGun) else str(resGun.intPrice)
			return ["LEFT GUN" if bolLeft else "RIGHT GUN", "< %s >" % resGun.strName if intAny == intRow else resGun.strName, strPrice]
		Row.UPGRADE:
			var resUpgrade: Upgrade = _get_upgrade(intAny)
			var intSteps: int = get_steps(resUpgrade)
			var intMost: int = resUpgrade.intPriceArray.size()
			return [resUpgrade.strName, "%d / %d" % [intSteps, intMost], str(resUpgrade.intPriceArray[intSteps]) if intSteps < intMost else "-"]
	return ["START OVER", "", ""]


## What the chosen row is about.
func get_text() -> String:
	match _get_kind(intRow):
		Row.REPAIR:
			return "The crew mends half of the armour for free. The rest costs scrap."
		Row.GUN_LEFT, Row.GUN_RIGHT:
			return resGunArray[_intSeen].strText
		Row.UPGRADE:
			return _get_upgrade(intRow).strText
	return "A new campaign: no scrap, no upgrades, only the first gun."


## What the button would do now.
func get_hint() -> String:
	var intPrice: int = _get_price()
	var bolPoor: bool = intPrice > objCampaign.intScrap
	match _get_kind(intRow):
		Row.REPAIR:
			if intPrice == 0:
				return "GOOD AS NEW"
			if objCampaign.intScrap == 0:
				return "NO SCRAP"
			return "R / Y: REPAIR" if not bolPoor else "R / Y: REPAIR A PART"
		Row.GUN_LEFT, Row.GUN_RIGHT:
			if resGunArray[_intSeen].strId == _get_fitted():
				return "A / D: OTHER GUNS"
			if intPrice == 0:
				return "R / Y: FIT"
			return "NOT ENOUGH SCRAP" if bolPoor else "R / Y: BUY FOR BOTH ARMS"
		Row.UPGRADE:
			if intPrice == 0:
				return "ALL BUILT IN"
			return "NOT ENOUGH SCRAP" if bolPoor else "R / Y: BUY"
	return "R / Y: YES, WIPE IT ALL" if _bolSure else "R / Y: START OVER"


func _get_kind(intAny: int) -> Row:
	if intAny < 3:
		return intAny as Row
	return Row.START_OVER if intAny == get_row_count() - 1 else Row.UPGRADE


func _get_upgrade(intAny: int) -> Upgrade:
	return resUpgradeArray[intAny - 3]


func _get_repair_price() -> int:
	return ceili(objCampaign.fltDamage * fltRepairPrice)


## What the chosen row costs. 0 = nothing to pay.
func _get_price() -> int:
	match _get_kind(intRow):
		Row.REPAIR:
			return _get_repair_price()
		Row.GUN_LEFT, Row.GUN_RIGHT:
			return 0 if _owns(resGunArray[_intSeen]) else resGunArray[_intSeen].intPrice
		Row.UPGRADE:
			var resUpgrade: Upgrade = _get_upgrade(intRow)
			var intSteps: int = get_steps(resUpgrade)
			return resUpgrade.intPriceArray[intSteps] if intSteps < resUpgrade.intPriceArray.size() else 0
	return 0


## The gun on the chosen row's arm.
func _get_fitted() -> String:
	return objCampaign.strGunLeft if _get_kind(intRow) == Row.GUN_LEFT else objCampaign.strGunRight


func _owns(resGun: GunStats) -> bool:
	return resGun == resGunArray[0] or resGun.strId in objCampaign.strGunArray


func _find_place(strGun: String) -> int:
	for intGun: int in resGunArray.size():
		if resGunArray[intGun].strId == strGun:
			return intGun
	return 0


func _find_gun(strGun: String) -> GunStats:
	return resGunArray[_find_place(strGun)]


## A new campaign has no guns yet, and an old one can hold some that are gone from the game.
func _tidy() -> void:
	var resLeft: GunStats = _find_gun(objCampaign.strGunLeft)
	var resRight: GunStats = _find_gun(objCampaign.strGunRight)
	objCampaign.strGunLeft = (resLeft if _owns(resLeft) else resGunArray[0]).strId
	objCampaign.strGunRight = (resRight if _owns(resRight) else resGunArray[0]).strId


func _save() -> void:
	bolSaveFailed = _strFile != "" and not objCampaign.save_to(_strFile)
