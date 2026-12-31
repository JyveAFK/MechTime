extends SceneTree
## Pictures of the mech's cockpit and dust on plain ground, saved to user://shots, in seconds rather than the minutes that the valley takes.
## Needs a display: godot --path . -s tools/mech_shots.gd (add --rendering-method gl_compatibility before -s for Compatibility)

class PlainGround extends Ground:
	func get_height(_fltX: float, _fltZ: float) -> float:
		return 0.0

## Name, degrees up, jetpack on, jog, seconds to play first, and how full the tank is.
const VAR_SHOT_ARRAY: Array[Array] = [
	["mech_still", 0.0, false, false, 0.2, 1.0],
	["mech_landing", -15.0, false, true, 0.0, 0.5],
	["mech_flying", 0.0, true, true, 0.7, 0.3],
	["mech_outside", 0.0, true, false, 0.6, 1.0],
	["mech_up", 45.0, false, false, 0.2, 0.1],
	["mech_down", -60.0, false, false, 0.2, 0.1],
]


func _init() -> void:
	_run()


func _run() -> void:
	var nodGround: PlainGround = PlainGround.new()
	root.add_child(nodGround)
	var nodSun: DirectionalLight3D = DirectionalLight3D.new()
	nodSun.rotation_degrees = Vector3(-38.0, -35.0, 0.0)
	nodSun.shadow_enabled = true
	nodSun.directional_shadow_max_distance = 1500.0
	root.add_child(nodSun)
	var matFloor: StandardMaterial3D = StandardMaterial3D.new()
	matFloor.albedo_color = Color(0.55, 0.36, 0.22)
	var mshFloor: PlaneMesh = PlaneMesh.new()
	mshFloor.size = Vector2(4000.0, 4000.0)
	mshFloor.material = matFloor
	var nodFloor: MeshInstance3D = MeshInstance3D.new()
	nodFloor.mesh = mshFloor
	root.add_child(nodFloor)
	var nodMech: Mech = (load("res://game/mech/mech.tscn") as PackedScene).instantiate() as Mech
	nodMech.nodGround = nodGround
	root.add_child(nodMech)
	var nodCockpit: Cockpit = nodMech.get_node("Seat/Cockpit") as Cockpit
	nodCockpit.strPlace = "goal"
	nodCockpit.vc3Place = Vector3(600.0, 0.0, -900.0)
	var nodOutside: Camera3D = Camera3D.new()
	root.add_child(nodOutside)
	nodOutside.look_at_from_position(Vector3(45.0, 15.0, 45.0), Vector3(0.0, 4.0, 0.0))
	DirAccess.make_dir_recursive_absolute("user://shots")
	for varShot: Array in VAR_SHOT_ARRAY:
		nodMech.start(Vector2.ZERO, Vector2.UP, true)
		nodMech.fltFuel = varShot[5]
		nodMech.objOrders.fltPitch = deg_to_rad(varShot[1])
		nodMech.objOrders.bolJet = varShot[2]
		if varShot[3]:
			nodMech.objOrders.vc2Move = Vector2.UP
		await create_timer(varShot[4]).timeout
		if varShot[0] == "mech_landing":
			nodMech.objMover.vc3Position.y = 8.0
			nodMech.objMover.vc3Velocity.y = -22.0
			nodMech.objMover.bolOnGround = false
			await nodMech.landed
			await create_timer(0.5).timeout
		nodOutside.current = varShot[0] == "mech_outside"
		if not nodOutside.current:
			(nodMech.get_node("Head/Camera3D") as Camera3D).make_current()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://shots/%s.png" % varShot[0])
		print("[mech_shots] %s" % ProjectSettings.globalize_path("user://shots/%s.png" % varShot[0]))
	quit()
