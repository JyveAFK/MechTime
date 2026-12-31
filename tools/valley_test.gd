extends SceneTree
## Checks the valley and the ground questions on the real land:
##  1. The pads are level and bare, and the route stays dry, on the canyon floor.
##  2. Ground gives the ground as it is drawn: compared with the triangles of the cells that NoiseTerrain built. Also prints how
##     far NoiseTerrain.get_height() is from those, which is why the game doesn't use it.
##  3. A walker crosses the whole valley, jogging and at jetpack speed, there and back, with its feet on the ground.
##  4. It can't walk up a cliff, straight or at a slant, or be pushed into one at jetpack speed.
##  5. Flying into cliffs, over them and down again never ends up inside the ground.
##  6. Shots stop at the ground: compared with going along the line in tiny steps.
## Also prints how long the questions take. Fails with an exit code. Run: godot --headless --path . -s tools/valley_test.gd

const FLT_DELTA: float = 1.0 / 60.0
const FLT_JOG: float = 14.0
const FLT_JET: float = 40.0
const FLT_RIM: float = 480.0 # Metres from the route to the top of the cliffs, about.

var _intFailures: int = 0
var _resValley: ValleySettings
var _nodTerrain: NoiseTerrain
var _nodGround: Ground
var _rngTest: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_run()


func _check(strWhat: String, bolOk: bool, strDetail: String) -> void:
	print("%s  %s  (%s)" % ["ok   " if bolOk else "FAIL ", strWhat, strDetail])
	if not bolOk:
		_intFailures += 1


func _run() -> void:
	_rngTest.seed = 1
	_resValley = load("res://game/valley/valley_one.tres") as ValleySettings
	_nodTerrain = NoiseTerrain.new()
	_nodTerrain.settings = _resValley
	_nodTerrain.shift_distance = 0.0
	_nodTerrain.view_cells = 1
	_nodTerrain.trees = false
	_nodTerrain.target_fps = 0
	var nodTarget: Node3D = Node3D.new()
	root.add_child(nodTarget)
	_nodTerrain.target = nodTarget
	var vc2Start: Vector2 = _resValley.vc2RouteArray[0]
	nodTarget.position = Vector3(vc2Start.x, 0.0, vc2Start.y)
	root.add_child(_nodTerrain)
	while _nodTerrain.start_stage < 3:
		await process_frame
	_nodGround = Ground.new()
	_nodGround.nodTerrain = _nodTerrain
	root.add_child(_nodGround)
	_test_places()
	await _test_drawn(nodTarget)
	_test_crossing("jogging", FLT_JOG)
	_test_crossing("at jetpack speed", FLT_JET)
	_test_cliffs("jogging", FLT_JOG)
	_test_cliffs("at jetpack speed", FLT_JET)
	_test_flight()
	_test_shots()
	_time_questions()
	print("[valley_test] %d failed" % _intFailures)
	quit(1 if _intFailures > 0 else 0)


func _test_places() -> void:
	for resPad: ValleyPad in _resValley.resPadArray:
		var fltLow: float = INF
		var fltHigh: float = -INF
		var fltWettest: float = 0.0
		for intTry: int in 500:
			var vc2At: Vector2 = resPad.vc2Place + Vector2.from_angle(_rngTest.randf() * TAU) * _rngTest.randf() * (resPad.fltRadius - 3.0)
			var fltHeight: float = _nodGround.get_height(vc2At.x, vc2At.y)
			fltLow = minf(fltLow, fltHeight)
			fltHigh = maxf(fltHigh, fltHeight)
			fltWettest = maxf(fltWettest, _resValley.tree_moisture(vc2At.x, vc2At.y))
		_check("pad %s is level and bare" % resPad.strName, fltHigh - fltLow < 0.01 and fltWettest < 0.3,
				"%.1f m high, %.3f m uneven" % [fltHigh, fltHigh - fltLow])
	var fltLowest: float = INF
	var fltSteepest: float = 0.0
	var fltShallowest: float = INF
	for intPoint: int in range(1, _resValley.vc2RouteArray.size()):
		for intStep: int in 40:
			var vc2From: Vector2 = _resValley.vc2RouteArray[intPoint - 1]
			var vc2To: Vector2 = _resValley.vc2RouteArray[intPoint]
			var vc2At: Vector2 = vc2From.lerp(vc2To, float(intStep) / 40.0)
			var fltHeight: float = _nodGround.get_height(vc2At.x, vc2At.y)
			fltLowest = minf(fltLowest, fltHeight)
			var fltSlope: float = _nodGround.get_slope(vc2At.x, vc2At.y).length()
			fltSteepest = maxf(fltSteepest, fltSlope)
			for fltSide: float in [-1.0, 1.0]:
				var fltWall: float = 0.0
				for intOut: int in range(1, 13):
					var vc2Out: Vector2 = vc2At + (vc2To - vc2From).normalized().orthogonal() * fltSide * float(intOut) * 50.0
					fltWall = maxf(fltWall, _nodGround.get_height(vc2Out.x, vc2Out.y) - fltHeight)
				fltShallowest = minf(fltShallowest, fltWall)
	_check("the route is dry and easy to walk", fltLowest > _resValley.sea_level + 2.0 and fltSteepest < tan(deg_to_rad(GroundMover.new(_nodGround).fltSteepest)) * 0.95,
			"lowest %.0f m, steepest %.0f degrees" % [fltLowest, rad_to_deg(atan(fltSteepest))])
	_check("cliffs on both sides all the way", fltShallowest > 50.0, "within 600 m of the route, the lowest is %.0f m" % fltShallowest)


func _test_drawn(nodTarget: Node3D) -> void:
	var fltWorst: float = 0.0
	var intPlaces: int = 0
	var fltOffArray: Array[float] = [0.0, 0.0] # How far get_height() is off: on gentle ground, on cliffs.
	var fltSumArray: Array[float] = [0.0, 0.0]
	var intCountArray: Array[int] = [0, 0]
	for intPoint: int in range(0, _resValley.vc2RouteArray.size(), 7):
		var vc2At: Vector2 = _resValley.vc2RouteArray[intPoint]
		nodTarget.position = Vector3(vc2At.x, _nodGround.get_height(vc2At.x, vc2At.y), vc2At.y)
		print("[valley_test] building land, place %d of %d" % [floori(float(intPoint) / 7.0) + 1, ceili(float(_resValley.vc2RouteArray.size()) / 7.0)])
		await process_frame
		await process_frame
		while _nodTerrain.is_loading() or not _nodTerrain.is_ready_around(200.0):
			await process_frame
		for vc3Key: Vector3i in _nodTerrain._nodes:
			var nodCell: MeshInstance3D = _nodTerrain._nodes[vc3Key]
			if vc3Key.x != _nodTerrain.max_lod or not nodCell.visible:
				continue
			var varDataArray: Array = nodCell.mesh.surface_get_arrays(0)
			var vc3VertexArray: PackedVector3Array = varDataArray[Mesh.ARRAY_VERTEX]
			var intIndexArray: PackedInt32Array = varDataArray[Mesh.ARRAY_INDEX]
			var intGround: int = (_nodTerrain.cell_resolution + 1) ** 2 # Points after these hang down as skirts.
			for intTry: int in 300:
				var intAt: int = _rngTest.randi_range(0, floori(float(intIndexArray.size()) / 3.0) - 1) * 3
				if maxi(maxi(intIndexArray[intAt], intIndexArray[intAt + 1]), intIndexArray[intAt + 2]) >= intGround:
					continue
				var fltA: float = _rngTest.randf()
				var fltB: float = _rngTest.randf() * (1.0 - fltA)
				var vc3Drawn: Vector3 = nodCell.position + vc3VertexArray[intIndexArray[intAt]] * fltA \
						+ vc3VertexArray[intIndexArray[intAt + 1]] * fltB + vc3VertexArray[intIndexArray[intAt + 2]] * (1.0 - fltA - fltB)
				fltWorst = maxf(fltWorst, absf(_nodGround.get_height(vc3Drawn.x, vc3Drawn.z) - vc3Drawn.y))
				intPlaces += 1
				var intKind: int = 1 if _nodGround.get_slope(vc3Drawn.x, vc3Drawn.z).length() > 1.0 else 0
				var fltOff: float = absf(_nodTerrain.get_height(vc3Drawn.x, vc3Drawn.z) - vc3Drawn.y)
				fltOffArray[intKind] = maxf(fltOffArray[intKind], fltOff)
				fltSumArray[intKind] += fltOff
				intCountArray[intKind] += 1
	_check("Ground is the ground that is drawn", intPlaces > 10000 and fltWorst < 0.05, "at most %.3f m apart in %d places" % [fltWorst, intPlaces])
	for intKind: int in 2:
		print("      NoiseTerrain.get_height() on %s: %.2f m off on average, %.2f m at most, in %d places" % [
			["gentle ground", "cliffs (over 45 degrees)"][intKind], fltSumArray[intKind] / maxf(float(intCountArray[intKind]), 1.0), fltOffArray[intKind], intCountArray[intKind]])


func _test_crossing(strHow: String, fltSpeed: float) -> void:
	var vc2WayArray: PackedVector2Array = _resValley.vc2RouteArray.duplicate()
	var vc2BackArray: PackedVector2Array = _resValley.vc2RouteArray.duplicate()
	vc2BackArray.reverse()
	vc2WayArray.append_array(vc2BackArray)
	var objMover: GroundMover = GroundMover.new(_nodGround)
	objMover.place(vc2WayArray[0].x, vc2WayArray[0].y)
	var intPoint: int = 1
	var fltTime: float = 0.0
	var fltInAir: float = 0.0
	var fltOff: float = 0.0 # Furthest the feet are from the ground while on it.
	var fltUnder: float = 0.0 # Furthest they are ever under it.
	while intPoint < vc2WayArray.size() and fltTime < 2000.0:
		var vc2To: Vector2 = vc2WayArray[intPoint] - Vector2(objMover.vc3Position.x, objMover.vc3Position.z)
		if vc2To.length() < 5.0:
			intPoint += 1
			continue
		objMover.step(vc2To.normalized() * fltSpeed, 0.0, FLT_DELTA)
		fltTime += FLT_DELTA
		var fltGap: float = objMover.vc3Position.y - _nodGround.get_height(objMover.vc3Position.x, objMover.vc3Position.z)
		fltUnder = maxf(fltUnder, -fltGap)
		if objMover.bolOnGround:
			fltOff = maxf(fltOff, absf(fltGap))
		else:
			fltInAir += FLT_DELTA
	_check("crosses the valley and back %s" % strHow, intPoint == vc2WayArray.size() and fltOff < 0.01 and fltUnder < 0.01,
			"%d of %d points in %.0f s, feet at most %.3f m off and %.3f m under, %.1f s in the air" % [intPoint, vc2WayArray.size(), fltTime, fltOff, fltUnder, fltInAir])


func _test_cliffs(strHow: String, fltSpeed: float) -> void:
	var intClimbed: int = 0 # Steps that went up ground that is too steep.
	var intOut: int = 0
	var intWalks: int = 0
	var fltFurthest: float = 0.0
	var fltUnder: float = 0.0
	for intPoint: int in range(1, _resValley.vc2RouteArray.size() - 1):
		var vc2From: Vector2 = _resValley.vc2RouteArray[intPoint]
		var vc2Along: Vector2 = (_resValley.vc2RouteArray[intPoint + 1] - _resValley.vc2RouteArray[intPoint - 1]).normalized()
		for fltSide: float in [-90.0, -60.0, -30.0, 30.0, 60.0, 90.0]:
			var objMover: GroundMover = GroundMover.new(_nodGround)
			objMover.place(vc2From.x, vc2From.y)
			intWalks += 1
			for intStep: int in ceili(700.0 / fltSpeed / FLT_DELTA):
				# At a slant it turns from side to side, as somebody trying to get up would.
				var fltTurn: float = 40.0 * signf(sin(float(intStep) * FLT_DELTA)) if absf(fltSide) == 60.0 else 0.0
				var vc3Before: Vector3 = objMover.vc3Position
				var bolBefore: bool = objMover.bolOnGround
				objMover.step(vc2Along.rotated(deg_to_rad(fltSide + fltTurn)) * fltSpeed, 0.0, FLT_DELTA)
				var vc3At: Vector3 = objMover.vc3Position
				fltUnder = maxf(fltUnder, _nodGround.get_height(vc3At.x, vc3At.z) - vc3At.y)
				if bolBefore and objMover.bolOnGround and vc3At.y > vc3Before.y + 0.01 \
						and _nodGround.get_slope(vc3At.x, vc3At.z, objMover.fltRadius).length() > tan(deg_to_rad(objMover.fltSteepest)) + 0.01:
					intClimbed += 1
			var fltAway: float = _from_route(Vector2(objMover.vc3Position.x, objMover.vc3Position.z))
			fltFurthest = maxf(fltFurthest, fltAway)
			if fltAway > FLT_RIM:
				intOut += 1
				print("      got out at %s, starting from route point %d at %.0f degrees" % [objMover.vc3Position, intPoint, fltSide])
	_check("no walking up cliffs %s" % strHow, intClimbed == 0 and intOut == 0 and fltUnder < 0.01,
			"%d walks at the walls, %d steps up too steep ground, got at most %.0f m from the route, %d got out" % [intWalks, intClimbed, fltFurthest, intOut])


## Metres from here to the nearest part of the route. 0 past its ends, where the canyon goes on.
func _from_route(vc2At: Vector2) -> float:
	var fltNearest: float = INF
	for intPoint: int in range(1, _resValley.vc2RouteArray.size()):
		var vc2On: Vector2 = Geometry2D.get_closest_point_to_segment(vc2At, _resValley.vc2RouteArray[intPoint - 1], _resValley.vc2RouteArray[intPoint])
		if vc2On == _resValley.vc2RouteArray[0] or vc2On == _resValley.vc2RouteArray[-1]:
			return 0.0
		fltNearest = minf(fltNearest, vc2On.distance_to(vc2At))
	return fltNearest


func _test_flight() -> void:
	var fltUnder: float = 0.0
	var intLanded: int = 0
	var fltFastest: float = 0.0
	for intFlight: int in 200:
		var vc2From: Vector2 = _resValley.vc2RouteArray[intFlight % _resValley.vc2RouteArray.size()]
		var vc2Wanted: Vector2 = Vector2.from_angle(_rngTest.randf() * TAU) * FLT_JET
		var fltBurn: float = _rngTest.randf_range(0.5, 8.0)
		var objMover: GroundMover = GroundMover.new(_nodGround)
		objMover.place(vc2From.x, vc2From.y)
		var bolLanded: bool = false
		for intStep: int in ceili(25.0 / FLT_DELTA):
			var bolBurn: bool = float(intStep) * FLT_DELTA < fltBurn
			var vc3Before: Vector3 = objMover.vc3Position
			objMover.step(vc2Wanted, 45.0 if bolBurn and objMover.vc3Velocity.y < 25.0 else 0.0, FLT_DELTA)
			fltUnder = maxf(fltUnder, _nodGround.get_height(objMover.vc3Position.x, objMover.vc3Position.z) - objMover.vc3Position.y)
			fltFastest = maxf(fltFastest, (objMover.vc3Position.y - vc3Before.y) / FLT_DELTA)
			bolLanded = bolLanded or (not bolBurn and objMover.bolOnGround)
		if bolLanded:
			intLanded += 1
	# Nothing may lift it faster than the jetpack does: a cliff that throws it up would show here.
	_check("flies into and over cliffs", fltUnder < 0.01 and intLanded == 200 and fltFastest < 50.0,
			"%d of 200 landed, %.3f m under the ground at most, up by at most %.0f m/s" % [intLanded, fltUnder, fltFastest])


func _test_shots() -> void:
	const FLT_STEP: float = 0.1
	var intHits: int = 0
	var intWrong: int = 0
	var fltOff: float = 0.0
	for intShot: int in 1500:
		var vc2From: Vector2 = _resValley.vc2RouteArray[_rngTest.randi_range(0, _resValley.vc2RouteArray.size() - 1)]
		var vc3From: Vector3 = Vector3(vc2From.x, _nodGround.get_height(vc2From.x, vc2From.y) + _rngTest.randf_range(1.0, 60.0), vc2From.y)
		var vc3Way: Vector3 = Vector3.FORWARD.rotated(Vector3.RIGHT, _rngTest.randf_range(-0.5, 0.5)).rotated(Vector3.UP, _rngTest.randf() * TAU)
		if intShot % 100 == 0: # Along the grid and straight down, where dividing by zero lurks.
			vc3Way = [Vector3.DOWN, Vector3.LEFT, Vector3.BACK][floori(float(intShot) / 100.0) % 3]
		var vc3Hit: Vector3 = _nodGround.find_hit(vc3From, vc3From + vc3Way * 500.0)
		var fltTrue: float = INF
		for intStep: int in ceili(500.0 / FLT_STEP):
			var vc3At: Vector3 = vc3From + vc3Way * float(intStep) * FLT_STEP
			if vc3At.y <= _nodGround.get_height(vc3At.x, vc3At.z):
				fltTrue = float(intStep) * FLT_STEP
				break
		if vc3Hit != Vector3.INF:
			intHits += 1
			fltOff = maxf(fltOff, absf(vc3Hit.y - _nodGround.get_height(vc3Hit.x, vc3Hit.z)))
			# The tiny steps can jump over a corner that the shot really hits, but never find the ground sooner.
			if fltTrue < vc3From.distance_to(vc3Hit) - 0.01:
				intWrong += 1
		elif fltTrue < 499.8:
			intWrong += 1
	_check("shots stop at the ground", intWrong == 0 and fltOff < 0.02 and intHits > 300, "%d of 1500 hit, %d went through, marks at most %.3f m off" % [intHits, intWrong, fltOff])


func _time_questions() -> void:
	var vc2From: Vector2 = _resValley.vc2RouteArray[8]
	for strWhen: String in ["new land", "land already seen"]:
		var intStart: int = Time.get_ticks_usec()
		for intTry: int in 10000:
			_nodGround.get_height(vc2From.x + float(intTry % 100) * 3.0, vc2From.y + 900.0 + floorf(float(intTry) / 100.0) * 3.0)
		print("      get_height(), %s: %.1f microseconds" % [strWhen, float(Time.get_ticks_usec() - intStart) / 10000.0])
	var vc3From: Vector3 = Vector3(vc2From.x, _nodGround.get_height(vc2From.x, vc2From.y) + 8.0, vc2From.y)
	for strWhen: String in ["new land", "land already seen"]:
		var intStart: int = Time.get_ticks_usec()
		for intShot: int in 64:
			_nodGround.find_hit(vc3From, vc3From + Vector3.FORWARD.rotated(Vector3.UP, float(intShot) * 0.0982) * 300.0)
		print("      find_hit() over 300 m, %s: %.0f microseconds" % [strWhen, float(Time.get_ticks_usec() - intStart) / 64.0])
	var objMover: GroundMover = GroundMover.new(_nodGround)
	objMover.place(vc2From.x, vc2From.y)
	var intBegin: int = Time.get_ticks_usec()
	for intStep: int in 1000:
		objMover.step(Vector2(FLT_JOG, 0.0).rotated(float(intStep) * 0.01), 0.0, FLT_DELTA)
	print("      one walker: %.0f microseconds a frame" % (float(Time.get_ticks_usec() - intBegin) / 1000.0))
