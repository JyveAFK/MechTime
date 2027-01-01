extends SceneTree
## Two simple pilots fight the same insects on flat ground: one backs away while shooting, the other jets in, lands on them, punches, and jets out.
## Prints kills, damage taken and fuel for each, to see which way of fighting the numbers reward. They play worse than a person, so only compare one run with
## another. Run: godot --headless --fixed-fps 60 --path . -s tools/fight_compare.gd
## Add "-- --crush=0 --stomp=4 --dive=0" to try other values of fltCrushFuel, fltStompSize and fltDiveSpeed. Those three are how it was before there were dives.
## "--gun=scattergun" gives both arms another gun from game/weapons/.

class FlatGround extends Ground:
	func get_height(_fltX: float, _fltZ: float) -> float:
		return 0.0

	func find_hit(vc3From: Vector3, vc3To: Vector3) -> Vector3:
		return vc3From.lerp(vc3To, vc3From.y / (vc3From.y - vc3To.y)) if vc3To.y < 0.0 and vc3From.y > 0.0 else Vector3.INF

enum Phase { AWAY, RISE, DIVE, STAY, OUT }

const INT_ROUNDS: int = 4
const INT_SECONDS: int = 60
const INT_ALIVE: int = 14

var _nodMech: Mech
var _nodSwarm: Swarm
var _nodHull: PhysicsBody3D
var _fltDamage: float = 0.0
var _intPhase: Phase = Phase.AWAY
var _fltPhase: float = 0.0 # Seconds in this phase.
var _intLandings: int = 0
var _intCrushed: int = 0


func _init() -> void:
	_run()


func _run() -> void:
	var nodGround: FlatGround = FlatGround.new()
	root.add_child(nodGround)
	var nodBattle: Battle = (load("res://game/combat/battle.tscn") as PackedScene).instantiate() as Battle
	nodBattle.nodGround = nodGround
	root.add_child(nodBattle)
	_nodMech = (load("res://game/mech/mech.tscn") as PackedScene).instantiate() as Mech
	_nodMech.nodGround = nodGround
	_nodMech.nodBattle = nodBattle
	root.add_child(_nodMech)
	_nodHull = _nodMech.nodArmour.get_parent() as PhysicsBody3D
	_nodSwarm = Swarm.new()
	_nodSwarm.nodBattle = nodBattle
	_nodSwarm.nodGround = nodGround
	_nodSwarm.scnInsect = load("res://game/insects/swarmer.tscn") as PackedScene
	root.add_child(_nodSwarm)
	await process_frame
	for strOption: String in OS.get_cmdline_user_args():
		if strOption.begins_with("--crush="):
			_nodMech.resStats.fltCrushFuel = float(strOption.trim_prefix("--crush="))
		elif strOption.begins_with("--stomp="):
			_nodMech.resStats.fltStompSize = float(strOption.trim_prefix("--stomp="))
		elif strOption.begins_with("--dive="):
			_nodMech.resStats.fltDiveSpeed = float(strOption.trim_prefix("--dive="))
		elif strOption.begins_with("--gun="):
			for nodGun: GunArm in [_nodMech.nodArms.nodGunLeft, _nodMech.nodArms.nodGunRight]:
				nodGun.fit(load("res://game/weapons/%s.tres" % strOption.trim_prefix("--gun=")) as GunStats)
	_nodMech.nodArmour.hurt.connect(func(objHit: Hit) -> void:
		_fltDamage += objHit.fltDamage
		_nodMech.nodArmour.mend()) # Never lost, so that both fight equally long.
	_nodMech.landed.connect(func(_fltSpeed: float) -> void: _intLandings += 1)
	nodBattle.dealt.connect(func(objHit: Hit) -> void:
		# A shot does less damage than a foot or a fist.
		if objHit.nodBody is Insect and objHit.fltDamage >= 50.0 and (objHit.nodBody as Insect).intState == Insect.State.DEAD:
			_intCrushed += 1)
	_nodSwarm.nodPreyArray.append(_nodHull)
	_nodSwarm.bolRunning = true
	print("[fight_compare] fuel for a crushed insect %.2f, stomp %.1f m, dive %.0f m/s" % [_nodMech.resStats.fltCrushFuel, _nodMech.resStats.fltStompSize, _nodMech.resStats.fltDiveSpeed])
	await _fight("backing away", false)
	await _fight("in and out", true)
	quit()


func _fight(strHow: String, bolDive: bool) -> void:
	_fltDamage = 0.0
	_intLandings = 0
	_intCrushed = 0
	var intKilled: int = 0
	var fltFuel: float = 0.0
	for intRound: int in INT_ROUNDS:
		seed(intRound)
		_nodSwarm.restart()
		_nodMech.start(Vector2.ZERO, Vector2.UP, true)
		_go(Phase.AWAY)
		for intStep: int in INT_SECONDS * 60:
			if _nodSwarm.get_alive_count() < INT_ALIVE:
				var vc3At: Vector3 = _nodMech.objMover.vc3Position
				var vc2Place: Vector2 = Vector2(vc3At.x, vc3At.z) + Vector2.from_angle(randf() * TAU) * randf_range(50.0, 80.0)
				_nodSwarm.send(vc2Place, Vector3(vc2Place.x, 0.0, vc2Place.y), _nodHull)
			_steer(bolDive)
			await physics_frame
			fltFuel += _nodMech.fltFuel
		intKilled += _nodSwarm.intKilled
	var fltMinutes: float = float(INT_ROUNDS * INT_SECONDS) / 60.0
	print("[fight_compare] %-13s %5.1f kills a minute, %5.1f damage a minute, %4.2f damage a kill, tank %.0f%% full, %d crushed in %d landings" % [strHow, float(intKilled) / fltMinutes, _fltDamage / fltMinutes,
			_fltDamage / maxf(float(intKilled), 1.0), 100.0 * fltFuel / float(INT_ROUNDS * INT_SECONDS * 60), _intCrushed, _intLandings])


func _steer(bolDive: bool) -> void:
	var objOrders: MechOrders = _nodMech.objOrders
	var vc3Feet: Vector3 = _nodMech.objMover.vc3Position
	var nodNear: Insect = null
	var vc3Middle: Vector3 = Vector3.ZERO
	var intCount: int = 0
	for nodChild: Node in _nodSwarm.get_children():
		var nodInsect: Insect = nodChild as Insect
		if nodInsect == null or not nodInsect.is_hunting():
			continue
		if nodNear == null or nodInsect.vc3Position.distance_to(vc3Feet) < nodNear.vc3Position.distance_to(vc3Feet):
			nodNear = nodInsect
		vc3Middle += nodInsect.vc3Position
		intCount += 1
	if nodNear == null:
		objOrders.let_go()
		return
	vc3Middle /= float(intCount)
	var vc3Look: Vector3 = nodNear.vc3Position + Vector3.UP * 1.2 - vc3Feet - Vector3.UP * _nodMech.resStats.fltEyeHeight
	objOrders.fltYaw = rotate_toward(objOrders.fltYaw, atan2(-vc3Look.x, -vc3Look.z), 0.06)
	objOrders.fltPitch = clampf(move_toward(objOrders.fltPitch, atan2(vc3Look.y, Vector2(vc3Look.x, vc3Look.z).length()), 0.05), -1.4, 1.4)
	objOrders.bolFireLeft = true
	objOrders.bolFireRight = true
	var vc2Way: Vector2 = Vector2(vc3Feet.x - vc3Middle.x, vc3Feet.z - vc3Middle.z)
	objOrders.bolJet = false
	if bolDive:
		var vc2Near: Vector2 = Vector2(nodNear.vc3Position.x - vc3Feet.x, nodNear.vc3Position.z - vc3Feet.z)
		objOrders.bolHoldLeft = vc2Near.length() > 11.0 # Lets go, and strikes, when one is in reach.
		objOrders.bolPunchLeft = vc2Near.length() < 20.0 and _nodMech.nodArms.nodCraneLeft.intState == CraneArm.State.REST
		_fltPhase += 1.0 / 60.0
		match _intPhase:
			Phase.AWAY: # Walks off, shooting, until there is fuel for a way in and a way out.
				if _nodMech.fltFuel > 0.45 and _nodMech.objMover.bolOnGround:
					_go(Phase.RISE)
			Phase.RISE:
				vc2Way = vc2Near
				objOrders.bolJet = true
				if _fltPhase > 0.6 and vc2Near.length() < 45.0 or _fltPhase > 1.3:
					objOrders.bolDash = true # Looking at it by now, so this is a dive.
					_go(Phase.DIVE)
			Phase.DIVE:
				vc2Way = vc2Near
				if _nodMech.objMover.bolOnGround:
					_go(Phase.STAY)
			Phase.STAY: # One punch, and off.
				vc2Way = vc2Near
				if _fltPhase > 0.5:
					_go(Phase.OUT)
			Phase.OUT:
				objOrders.bolJet = _fltPhase < 0.7
				if _fltPhase > 0.7 and _nodMech.objMover.bolOnGround:
					_go(Phase.AWAY)
	objOrders.vc2Move = vc2Way.normalized().rotated(objOrders.fltYaw)


func _go(intNext: Phase) -> void:
	_intPhase = intNext
	_fltPhase = 0.0
