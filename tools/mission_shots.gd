extends SceneTree
## Pictures of the mission's steps on plain ground, saved to user://shots: the carrier, the briefing, the drop, scrap, the wreck, the extraction and
## the result. Needs a display. Takes a minute without a graphics card.
## Run: godot --path . -s tools/mission_shots.gd (add --rendering-method gl_compatibility before -s for Compatibility)

class PlainGround extends Ground:
	func get_height(_fltX: float, _fltZ: float) -> float:
		return 0.0

	func find_hit(vc3From: Vector3, vc3To: Vector3) -> Vector3:
		return vc3From.lerp(vc3To, vc3From.y / (vc3From.y - vc3To.y)) if vc3To.y < 0.0 and vc3From.y > 0.0 else Vector3.INF


func _init() -> void:
	_run()


func _run() -> void:
	var nodMain: Node = (load("res://game/main.tscn") as PackedScene).instantiate()
	nodMain.set_script(null)
	for strName: String in ["GraphicsSwitches", "NoiseTerrainSky", "NoiseTerrain", "Ground", "Screen", "Targets"]:
		nodMain.get_node(strName).free()
	var nodGround: PlainGround = PlainGround.new()
	nodMain.add_child(nodGround)
	for strName: String in ["Battle", "Mech", "Swarm", "Scrap"]:
		nodMain.get_node(strName).set("nodGround", nodGround)
	var matFloor: StandardMaterial3D = StandardMaterial3D.new()
	matFloor.albedo_color = Color(0.55, 0.36, 0.22)
	var mshFloor: PlaneMesh = PlaneMesh.new()
	mshFloor.size = Vector2(12000.0, 12000.0)
	mshFloor.material = matFloor
	var nodFloor: MeshInstance3D = MeshInstance3D.new()
	nodFloor.mesh = mshFloor
	nodMain.add_child(nodFloor)
	var nodMission: Mission = nodMain.get_node("Mission") as Mission
	var nodMech: Mech = nodMission.nodMech
	var resValley: ValleySettings = nodMission.resValley
	var vc2Goal: Vector2 = resValley.get_pad("goal").vc2Place
	var vc2Extraction: Vector2 = resValley.get_pad("extraction").vc2Place
	(nodMain.get_node("Goal") as Node3D).position = Vector3(vc2Goal.x, 0.0, vc2Goal.y)
	(nodMain.get_node("Extraction") as Node3D).position = Vector3(vc2Extraction.x, 0.0, vc2Extraction.y)
	root.add_child(nodMain)
	var nodOutside: Camera3D = Camera3D.new()
	nodOutside.far = 5000.0
	root.add_child(nodOutside)
	await process_frame
	nodMission.begin()
	nodMission.bolLandReady = true
	DirAccess.make_dir_recursive_absolute("user://shots")
	await create_timer(0.3).timeout
	await _save("mission_carrier")
	nodOutside.look_at_from_position(nodMech.position + Vector3(38.0, 6.0, -48.0), nodMech.position + Vector3.UP * 10.0)
	nodOutside.make_current()
	await _save("mission_carrier_outside")
	(nodMech.get_node("Head/Camera3D") as Camera3D).make_current()
	nodMission.ask_screen()
	await create_timer(0.6).timeout
	await _save("mission_briefing")
	nodMission.nodHangar.objCampaign.intScrap = 130
	nodMission.nodHangar.objCampaign.dicSteps = {"plating": 2, "tank": 1}
	nodMission.nodHangar.objCampaign.strGunArray = ["rocket_launcher", "scattergun"]
	nodMission.nodHangar.objCampaign.strGunLeft = "scattergun"
	nodMission.nodHangar.objCampaign.strGunRight = "rocket_launcher"
	nodMission.nodHangar.objCampaign.fltDamage = 40.0
	nodMission.nodHangar.fit_out()
	nodMission.nodHangar.set_armour()
	nodMission.ask_screen()
	nodMission.ask_menu(Vector2i.DOWN)
	await _save("mission_hangar")
	nodMission.ask_screen() # Folds it away,
	nodMission.ask_screen() # and back to the briefing.
	nodMission.ask_use()
	nodMission.ask_launch()
	await create_timer(1.2).timeout
	nodMech.objOrders.fltPitch = -0.5
	await _save("mission_drop")
	var vc3Heap: Vector3 = (nodMission.nodScrap.nodHeaps.get_child(3) as Node3D).position
	nodMech.start(Vector2(vc3Heap.x, vc3Heap.z + 24.0), Vector2.UP, true)
	nodMech.objOrders.fltPitch = -0.2
	await create_timer(0.4).timeout
	await _save("mission_scrap")
	nodMech.start(vc2Goal + Vector2(-18.0, 32.0), Vector2(30.0, -66.0), true)
	await create_timer(0.8).timeout
	await _save("mission_goal")
	nodMission.ask_screen()
	await create_timer(0.6).timeout
	await _save("mission_map")
	nodMission.ask_screen()
	nodMission.resPlan.fltCarrierTime = 3.0
	nodMech.nodArmour.bolSafe = true
	nodMech.start(vc2Extraction + Vector2(0.0, 32.0), Vector2.UP, true)
	nodMech.objOrders.fltPitch = 0.3
	await create_timer(0.3).timeout
	nodMission.nodCarrier.come_to(Vector3(vc2Extraction.x, 40.0, vc2Extraction.y), 1.0)
	await create_timer(1.5).timeout
	await _save("mission_extraction")
	nodMech.start(vc2Extraction, Vector2.UP, true)
	RenderingServer.render_loop_enabled = false # Nobody looks until it is up there.
	while nodMission.intStage != Mission.Stage.RESULT:
		await process_frame
	RenderingServer.render_loop_enabled = true
	await create_timer(0.6).timeout
	await _save("mission_result")
	quit()


func _save(strName: String) -> void:
	for intFrame: int in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://shots/%s.png" % strName)
	print("[mission_shots] %s" % ProjectSettings.globalize_path("user://shots/%s.png" % strName))
