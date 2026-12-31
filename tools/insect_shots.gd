extends SceneTree
## Pictures of the insects, a nest and a damaged mech on plain ground, saved to user://shots. Needs a display:
## godot --fixed-fps 60 --path . -s tools/insect_shots.gd (add --rendering-method gl_compatibility before -s for Compatibility)

class PlainGround extends Ground:
	func get_height(_fltX: float, _fltZ: float) -> float:
		return 0.0

	func find_hit(vc3From: Vector3, vc3To: Vector3) -> Vector3:
		return vc3From.lerp(vc3To, vc3From.y / (vc3From.y - vc3To.y)) if vc3To.y < 0.0 and vc3From.y > 0.0 else Vector3.INF

## Name, insects, seconds to play, degrees up, the mech's armour, and where a camera outside stands (ZERO = the cockpit's).
const VAR_SHOT_ARRAY: Array[Array] = [
	["insect_swarm", 40, 3.5, -8.0, 100.0, Vector3.ZERO],
	["insect_close", 1, 1.0, 0.0, 100.0, Vector3(5.0, 3.0, -21.0)],
	["insect_nest", 0, 4.0, 0.0, 100.0, Vector3(20.0, 9.0, -36.0)],
	["insect_damage_50", 12, 3.0, -5.0, 50.0, Vector3.ZERO],
	["insect_damage_15", 12, 4.0, -5.0, 15.0, Vector3.ZERO],
	["insect_damage_outside", 0, 3.0, 0.0, 15.0, Vector3(-9.0, 13.0, -13.0)],
]


func _init() -> void:
	_run()


func _run() -> void:
	seed(3)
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
	var nodHull: PhysicsBody3D = nodMech.nodArmour.get_parent() as PhysicsBody3D
	var nodSwarm: Swarm = Swarm.new()
	nodSwarm.nodBattle = nodBattle
	nodSwarm.nodGround = nodGround
	nodSwarm.scnInsect = load("res://game/insects/swarmer.tscn") as PackedScene
	root.add_child(nodSwarm)
	var nodNest: InsectNest = (load("res://game/insects/insect_nest.tscn") as PackedScene).instantiate() as InsectNest
	nodNest.nodSwarm = nodSwarm
	nodNest.position = Vector3(0.0, 0.0, -55.0)
	nodNest.fltAlarm = 0.0
	root.add_child(nodNest)
	var nodOutside: Camera3D = Camera3D.new()
	root.add_child(nodOutside)
	DirAccess.make_dir_recursive_absolute("user://shots")
	await process_frame # Until everything is ready.
	nodSwarm.nodPreyArray.append(nodHull)
	nodSwarm.bolRunning = true
	for varShot: Array in VAR_SHOT_ARRAY:
		nodSwarm.restart()
		nodMech.start(Vector2.ZERO, Vector2.UP, true)
		nodMech.objOrders.fltPitch = deg_to_rad(varShot[3])
		if varShot[5] == Vector3.ZERO:
			(nodMech.get_node("Head/Camera3D") as Camera3D).make_current()
		else:
			var vc3Look: Vector3 = Vector3(0.0, 7.0, -1.0)
			if varShot[0] == "insect_close":
				vc3Look = Vector3(0.0, 1.0, -26.0)
			elif varShot[0] == "insect_nest":
				vc3Look = nodNest.position + Vector3.UP * 3.0
			nodOutside.look_at_from_position(varShot[5], vc3Look)
			nodOutside.make_current()
		var fltDamage: float = 100.0 - float(varShot[4])
		for intSide: int in 2:
			var objHit: Hit = Hit.new(Vector3(-2.0 + 4.0 * float(intSide), 6.0, -1.0), Vector3.FORWARD, nodHull)
			objHit.fltDamage = fltDamage * 0.5
			if fltDamage > 0.0:
				nodBattle.deal(objHit)
		if varShot[1] == 1:
			var nodInsect: Insect = nodSwarm.send(Vector2(0.0, -26.0), Vector3(0.0, 0.0, -26.0), null)
			nodInsect.set("_fltYaw", 2.6)
			nodInsect.set("_fltWait", 100.0)
		else:
			for intInsect: int in int(varShot[1]):
				nodSwarm.send(Vector2(randf_range(-45.0, 45.0), randf_range(-60.0, -25.0)), Vector3.ZERO, nodHull)
		for intStep: int in roundi(float(varShot[2]) * 60.0):
			await physics_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://shots/%s.png" % varShot[0])
		print("[insect_shots] %s" % ProjectSettings.globalize_path("user://shots/%s.png" % varShot[0]))
	quit()
