extends SceneTree
## Pictures of the guns, punches, sparks and smoke on plain ground, saved to user://shots, in seconds.
## Needs a display: godot --fixed-fps 60 --path . -s tools/combat_shots.gd (add --rendering-method gl_compatibility before -s for Compatibility)

class PlainGround extends Ground:
	func get_height(_fltX: float, _fltZ: float) -> float:
		return 0.0

	func find_hit(vc3From: Vector3, vc3To: Vector3) -> Vector3:
		return vc3From.lerp(vc3To, vc3From.y / (vc3From.y - vc3To.y)) if vc3To.y < 0.0 and vc3From.y > 0.0 else Vector3.INF

## Name, metres to the target, guns on, seconds the punch is held (0 = none), seconds after that or after the start,
## whether it is seen from outside, and the target's armour.
const VAR_SHOT_ARRAY: Array[Array] = [
	["combat_aim", 60.0, false, 0.0, 0.1, false, 120.0],
	["combat_guns", 45.0, true, 0.0, 0.85, false, 120.0],
	["combat_drawn", 10.0, false, 0.6, 0.0, true, 120.0],
	["combat_swing", 10.0, false, 0.6, 0.18, false, 120.0],
	["combat_punch", 10.0, false, 0.6, 0.27, false, 200.0],
	["combat_punch_outside", 10.0, false, 0.6, 0.27, true, 200.0],
	["combat_blast", 30.0, true, 0.0, 1.62, false, 120.0],
]


func _init() -> void:
	_run()


func _run() -> void:
	var nodGround: PlainGround = PlainGround.new()
	root.add_child(nodGround)
	var nodSun: DirectionalLight3D = DirectionalLight3D.new()
	nodSun.rotation_degrees = Vector3(-38.0, -35.0, 0.0)
	nodSun.shadow_enabled = true
	nodSun.directional_shadow_max_distance = 250.0
	root.add_child(nodSun)
	var matFloor: StandardMaterial3D = StandardMaterial3D.new()
	matFloor.albedo_color = Color(0.55, 0.36, 0.22)
	var mshFloor: PlaneMesh = PlaneMesh.new()
	mshFloor.size = Vector2(4000.0, 4000.0)
	mshFloor.material = matFloor
	var nodFloor: MeshInstance3D = MeshInstance3D.new()
	nodFloor.mesh = mshFloor
	root.add_child(nodFloor)
	var nodBattle: Battle = (load("res://game/combat/battle.tscn") as PackedScene).instantiate() as Battle
	nodBattle.nodGround = nodGround
	root.add_child(nodBattle)
	var nodMech: Mech = (load("res://game/mech/mech.tscn") as PackedScene).instantiate() as Mech
	nodMech.nodGround = nodGround
	nodMech.nodBattle = nodBattle
	root.add_child(nodMech)
	var nodTarget: PracticeTarget = (load("res://game/combat/practice_target.tscn") as PackedScene).instantiate() as PracticeTarget
	nodTarget.nodBattle = nodBattle
	root.add_child(nodTarget)
	var nodOutside: Camera3D = Camera3D.new()
	root.add_child(nodOutside)
	nodOutside.look_at_from_position(Vector3(24.0, 13.0, 12.0), Vector3(0.0, 7.0, -4.0))
	DirAccess.make_dir_recursive_absolute("user://shots")
	await process_frame # Until everything is ready.
	for varShot: Array in VAR_SHOT_ARRAY:
		nodTarget.position = Vector3(0.0, 0.0, -float(varShot[1]))
		nodTarget.nodArmour.mend()
		nodTarget.nodArmour.fltLeft = float(varShot[6])
		nodTarget.call("_stand", true)
		nodMech.start(Vector2.ZERO, Vector2.UP, true)
		nodMech.objOrders.fltPitch = -atan2(3.5, varShot[1])
		if varShot[5]:
			nodOutside.make_current()
		else:
			(nodMech.get_node("Head/Camera3D") as Camera3D).make_current()
		await _wait(0.5)
		nodMech.objOrders.bolFireLeft = varShot[2]
		nodMech.objOrders.bolFireRight = varShot[2]
		if varShot[3] > 0.0:
			nodMech.objOrders.bolPunchRight = true
			nodMech.objOrders.bolHoldRight = true
			await _wait(varShot[3])
			nodMech.objOrders.bolHoldRight = varShot[4] == 0.0
		await _wait(varShot[4])
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://shots/%s.png" % varShot[0])
		print("[combat_shots] %s" % ProjectSettings.globalize_path("user://shots/%s.png" % varShot[0]))
	quit()


func _wait(fltTime: float) -> void:
	for intStep: int in roundi(fltTime * 60.0):
		await physics_frame
