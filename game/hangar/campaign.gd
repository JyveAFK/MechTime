class_name Campaign
extends RefCounted
## What is kept from one mission to the next, and how it is saved. Hangar decides what happens to it.

const _INT_VERSION: int = 1

## Scrap to spend.
var intScrap: int = 0
## Armour that the mech is missing, in points.
var fltDamage: float = 0.0
var intMissionsWon: int = 0
var intMechsLost: int = 0
## How many steps of each upgrade are built in, by the upgrade's id.
var dicSteps: Dictionary[String, int] = {}
## The ids of the guns that were bought, and of the two that the mech holds.
var strGunArray: Array[String] = []
var strGunLeft: String = ""
var strGunRight: String = ""


## Writes it to this file. False = it didn't work, and the file is as it was.
func save_to(strFile: String) -> bool:
	var cfgSave: ConfigFile = ConfigFile.new()
	cfgSave.set_value("campaign", "version", _INT_VERSION)
	cfgSave.set_value("campaign", "scrap", intScrap)
	cfgSave.set_value("campaign", "damage", fltDamage)
	cfgSave.set_value("campaign", "missions_won", intMissionsWon)
	cfgSave.set_value("campaign", "mechs_lost", intMechsLost)
	cfgSave.set_value("guns", "owned", PackedStringArray(strGunArray))
	cfgSave.set_value("guns", "left", strGunLeft)
	cfgSave.set_value("guns", "right", strGunRight)
	for strId: String in dicSteps:
		cfgSave.set_value("upgrades", strId, dicSteps[strId])
	# Next to it first, so that a crash halfway never costs the old one.
	var intError: Error = cfgSave.save(strFile + ".new")
	if intError == OK:
		intError = DirAccess.rename_absolute(ProjectSettings.globalize_path(strFile + ".new"), ProjectSettings.globalize_path(strFile))
	if intError != OK:
		push_error("The campaign can't be saved to %s: %s" % [strFile, error_string(intError)])
	return intError == OK


## Reads it from this file. False = there is none, or it can't be read, and nothing has changed. One that can't be read is kept as
## ".broken", as the next save would write over it.
func load_from(strFile: String) -> bool:
	if not FileAccess.file_exists(strFile):
		return false
	var cfgSave: ConfigFile = ConfigFile.new()
	var intError: Error = cfgSave.load(strFile)
	if intError != OK or int(cfgSave.get_value("campaign", "version", 0)) != _INT_VERSION:
		push_warning("The campaign in %s can't be read. It is kept as %s.broken, and a new one starts." % [strFile, strFile])
		DirAccess.copy_absolute(ProjectSettings.globalize_path(strFile), ProjectSettings.globalize_path(strFile + ".broken"))
		return false
	intScrap = maxi(int(cfgSave.get_value("campaign", "scrap", 0)), 0)
	fltDamage = maxf(float(cfgSave.get_value("campaign", "damage", 0.0)), 0.0)
	intMissionsWon = int(cfgSave.get_value("campaign", "missions_won", 0))
	intMechsLost = int(cfgSave.get_value("campaign", "mechs_lost", 0))
	strGunArray.assign(Array(cfgSave.get_value("guns", "owned", PackedStringArray()) as PackedStringArray))
	strGunLeft = str(cfgSave.get_value("guns", "left", ""))
	strGunRight = str(cfgSave.get_value("guns", "right", ""))
	dicSteps.clear()
	if cfgSave.has_section("upgrades"):
		for strId: String in cfgSave.get_section_keys("upgrades"):
			dicSteps[strId] = int(cfgSave.get_value("upgrades", strId, 0))
	return true
