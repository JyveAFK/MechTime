extends SceneTree
## Plays the main scene by itself and saves pictures to user://shots: from each pad, along the valley, and up at the cliffs. For looking
## at a change without playing it. Needs a display: godot --path . -s tools/valley_shots.gd
## Add "-- --only=drop,cliff" to pick some, "--off" to turn all graphics switches off, "--text" to keep the text on,
## "--bare" to leave out the cockpit.

## Name, route point to stand at (or -1 to use the pad), metres up, degrees down and to the left of the way along the valley.
const VAR_SHOT_ARRAY: Array[Array] = [
	["drop", 2, 0.0, 0.0, 0.0],
	["cliff", 8, 0.0, 12.0, 80.0],
	["long", 12, 60.0, -8.0, 0.0],
	["extraction", 15, 0.0, -2.0, 0.0],
	["bend", 21, 150.0, -12.0, -10.0],
	["high", 13, 900.0, -30.0, 0.0],
]


func _init() -> void:
	_run()


func _run() -> void:
	var strOptionArray: PackedStringArray = OS.get_cmdline_user_args()
	var strOnlyArray: PackedStringArray = PackedStringArray()
	for strOption: String in strOptionArray:
		if strOption.begins_with("--only="):
			strOnlyArray = strOption.trim_prefix("--only=").split(",")
	var nodMain: Node = (load("res://game/main.tscn") as PackedScene).instantiate()
	nodMain.set("strSaveFile", "") # Never the player's own campaign.
	root.add_child(nodMain)
	var nodTerrain: NoiseTerrain = nodMain.get("nodTerrain") as NoiseTerrain
	var nodMech: Mech = nodMain.get("nodMech") as Mech
	var resValley: ValleySettings = nodTerrain.settings as ValleySettings
	if strOptionArray.has("--off"):
		for strSwitch: String in GraphicsSwitches.DIC_SWITCHES:
			(nodMain.get("nodSwitches") as GraphicsSwitches).set(strSwitch, false)
	nodTerrain.target_fps = 0 # Nobody is playing, so land may be built at full speed, and drawing it meanwhile is wasted.
	while nodTerrain.start_stage < 3:
		await process_frame
	RenderingServer.render_loop_enabled = false
	while nodTerrain.get_cell_count() == 0 or nodTerrain.is_loading():
		await process_frame
	RenderingServer.render_loop_enabled = true
	while not nodMain.get("bolReady"):
		await process_frame
	if not strOptionArray.has("--text"):
		(nodMain.get("lblInfo") as Label).visible = false
	(nodMain.get("nodCockpit") as Cockpit).visible = not strOptionArray.has("--bare")
	DirAccess.make_dir_recursive_absolute("user://shots")
	for varShot: Array in VAR_SHOT_ARRAY:
		if not strOnlyArray.is_empty() and not varShot[0] in strOnlyArray:
			continue
		var intPoint: int = varShot[1]
		var vc2At: Vector2 = resValley.vc2RouteArray[intPoint]
		nodMech.start(vc2At, resValley.vc2RouteArray[intPoint + 2] - vc2At, false)
		nodMech.position.y += float(varShot[2])
		nodMech.objOrders.turn(Vector2(deg_to_rad(-float(varShot[4])), deg_to_rad(-float(varShot[3]))))
		nodMech.nodHead.rotation.x = nodMech.objOrders.fltPitch
		nodMech.rotation.y = nodMech.objOrders.fltYaw
		var intStart: int = Time.get_ticks_msec()
		RenderingServer.render_loop_enabled = false
		for intFrame: int in 4:
			await process_frame
		while nodTerrain.is_loading():
			await process_frame
		RenderingServer.render_loop_enabled = true
		for intFrame: int in 3:
			await process_frame
		var objTiles: SurfaceStream = nodTerrain.get_surface_stream()
		while objTiles != null and not objTiles.is_settled():
			if Time.get_ticks_msec() - intStart > 90000:
				print("[valley_shots] gave up waiting")
				break
			await process_frame
		for intFrame: int in 6:
			await process_frame
		var strFile: String = "user://shots/%s%s.png" % [varShot[0], "_off" if strOptionArray.has("--off") else ""]
		root.get_texture().get_image().save_png(strFile)
		print("[valley_shots] %s, land built in %.1f s" % [ProjectSettings.globalize_path(strFile), float(Time.get_ticks_msec() - intStart) / 1000.0])
	quit()
