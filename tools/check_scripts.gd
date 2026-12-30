extends SceneTree
## Loads every script, shader and scene in the project (not user_models/) to catch errors without opening the editor.
## Prints each one and a summary, and exits with code 1 if any failed. Godot only compiles shaders when it has a
## display, and an error in one is then printed but not counted.
## godot --headless --path . -s tools/check_scripts.gd

const STR_EXTENSION_ARRAY: Array[String] = ["gd", "gdshader", "tscn"]
const STR_SKIPPED_FOLDER: String = "res://user_models"


func _init() -> void:
	var strFileArray: Array[String] = []
	_collect("res://", strFileArray)
	var intFailed: int = 0
	for strPath: String in strFileArray:
		var bolOk: bool = _loads(strPath)
		print("[check_scripts] %s %s" % ["ok  " if bolOk else "FAIL", strPath])
		if not bolOk:
			intFailed += 1
	print("[check_scripts] %d checked, %d failed" % [strFileArray.size(), intFailed])
	quit(1 if intFailed > 0 or strFileArray.is_empty() else 0)


func _loads(strPath: String) -> bool:
	var resLoaded: Resource = load(strPath)
	if resLoaded is GDScript:
		var scrLoaded: GDScript = resLoaded as GDScript
		return scrLoaded.can_instantiate() or scrLoaded.is_abstract()
	return resLoaded != null


func _collect(strFolder: String, strFileArray: Array[String]) -> void:
	for strName: String in DirAccess.get_directories_at(strFolder):
		var strPath: String = strFolder.path_join(strName)
		if not strName.begins_with(".") and strPath != STR_SKIPPED_FOLDER:
			_collect(strPath, strFileArray)
	for strName: String in DirAccess.get_files_at(strFolder):
		if strName.get_extension() in STR_EXTENSION_ARRAY:
			strFileArray.append(strFolder.path_join(strName))
