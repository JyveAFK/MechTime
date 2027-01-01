extends SceneTree
## Checks the insects on made-up ground: nests, hunting, leaping, dying, damage to the mech and what it shows. Takes seconds. Fails with an exit
## code. Run: godot --headless --fixed-fps 60 --path . -s tools/insect_test.gd

## Flat, with a steep hill of 30 m to the west.
class HillGround extends Ground:
	func get_height(fltX: float, _fltZ: float) -> float:
		return clampf((-60.0 - fltX) * 4.0, 0.0, 30.0)

	func find_hit(vc3From: Vector3, vc3To: Vector3) -> Vector3:
		return vc3From.lerp(vc3To, vc3From.y / (vc3From.y - vc3To.y)) if vc3To.y < 0.0 and vc3From.y > 0.0 else Vector3.INF

var _intFailures: int = 0
var _nodBattle: Battle
var _nodMech: Mech
var _nodHull: PhysicsBody3D
var _nodSwarm: Swarm
var _nodNest: InsectNest


func _init() -> void:
	_run()


func _check(strWhat: String, bolOk: bool, strDetail: String) -> void:
	print("%s  %s  (%s)" % ["ok   " if bolOk else "FAIL ", strWhat, strDetail])
	if not bolOk:
		_intFailures += 1


func _run() -> void:
	seed(1)
	var nodGround: HillGround = HillGround.new()
	root.add_child(nodGround)
	_nodBattle = (load("res://game/combat/battle.tscn") as PackedScene).instantiate() as Battle
	_nodBattle.nodGround = nodGround
	root.add_child(_nodBattle)
	_nodMech = (load("res://game/mech/mech.tscn") as PackedScene).instantiate() as Mech
	_nodMech.nodGround = nodGround
	_nodMech.nodBattle = _nodBattle
	root.add_child(_nodMech)
	_nodHull = _nodMech.nodArmour.get_parent() as PhysicsBody3D
	_nodSwarm = Swarm.new()
	_nodSwarm.nodBattle = _nodBattle
	_nodSwarm.nodGround = nodGround
	_nodSwarm.scnInsect = load("res://game/insects/swarmer.tscn") as PackedScene
	root.add_child(_nodSwarm)
	_nodNest = (load("res://game/insects/insect_nest.tscn") as PackedScene).instantiate() as InsectNest
	_nodNest.nodSwarm = _nodSwarm
	_nodNest.position = Vector3(0.0, 0.0, -300.0)
	root.add_child(_nodNest)
	await process_frame
	_nodSwarm.nodPreyArray.append(_nodHull)
	_nodSwarm.bolRunning = true
	await _test_nest()
	await _test_one()
	await _test_dive()
	await _test_swarm()
	await _test_cliff()
	await _test_damage()
	print("[insect_test] %d failed" % _intFailures)
	quit(1 if _intFailures > 0 else 0)


func _wait(fltTime: float) -> void:
	for intStep: int in roundi(fltTime * 60.0):
		await physics_frame


## No insects, the mech at the start, looking north. bolNest = the nest is there.
func _reset(bolNest: bool) -> void:
	_nodSwarm.restart()
	if not bolNest:
		_nodNest.nodArmour.take(_hit(100000.0))
	_nodMech.start(Vector2.ZERO, Vector2.UP, true)
	await _wait(0.1)


func _hit(fltDamage: float) -> Hit:
	var objHit: Hit = Hit.new(Vector3(-2.0, 5.0, 0.0), Vector3.LEFT, _nodHull)
	objHit.vc3Way = Vector3.RIGHT
	objHit.fltDamage = fltDamage
	return objHit


func _count_hunting() -> int:
	return _nodSwarm.get_children().filter(func(nodChild: Node) -> bool: return nodChild is Insect and (nodChild as Insect).is_hunting()).size()


func _test_nest() -> void:
	await _reset(true)
	await _wait(6.0)
	_check("a nest puts out its guards, who mind their own business", _nodSwarm.get_alive_count() == _nodNest.intGuards and _count_hunting() == 0, "%d, %d hunting" % [_nodSwarm.get_alive_count(), _count_hunting()])
	var objHit: Hit = Hit.new(_nodNest.position, Vector3.UP, _nodNest)
	objHit.fltDamage = 8.0
	_nodBattle.deal(objHit)
	await _wait(0.2)
	_check("one shot at the nest rouses them all", _count_hunting() == _nodNest.intGuards, "%d hunting" % _count_hunting())
	await _wait(6.0)
	_check("and more come out", _nodSwarm.get_alive_count() > _nodNest.intGuards, "%d" % _nodSwarm.get_alive_count())
	objHit.fltDamage = 1000.0
	_nodBattle.deal(objHit)
	await _wait(3.0)
	var intLeft: int = _nodSwarm.get_alive_count()
	await _wait(5.0)
	_check("a destroyed nest sends no more", not _nodNest.bolStanding and _nodSwarm.get_alive_count() <= intLeft, "%d, then %d" % [intLeft, _nodSwarm.get_alive_count()])
	await _reset(true)
	await _wait(4.0)
	_nodMech.start(Vector2(0.0, 900.0), Vector2.UP, true)
	await _wait(0.5)
	_check("far away from everything they are taken off", _nodSwarm.get_alive_count() == 0, "%d" % _nodSwarm.get_alive_count())


func _test_one() -> void:
	await _reset(false)
	var nodInsect: Insect = _nodSwarm.send(Vector2(0.0, -80.0), Vector3(0.0, 0.0, -80.0), _nodHull)
	await _wait(12.0)
	var fltLeft: float = _nodMech.nodArmour.fltLeft
	_check("one insect finds the mech and bites it", fltLeft < 100.0 and fltLeft > 80.0, "%.0f armour left" % fltLeft)
	await _reset(false)
	nodInsect = _nodSwarm.send(Vector2(0.0, -40.0), Vector3(0.0, 0.0, -40.0), null)
	await _wait(1.0)
	nodInsect.nodPrey = null
	nodInsect.intState = Insect.State.LAND # Keeps still.
	nodInsect._fltTime = -100.0
	_nodMech.objOrders.fltPitch = -atan2(7.0, 40.0)
	_nodMech.objOrders.bolFireLeft = true
	await _wait(1.2)
	_nodMech.objOrders.let_go()
	_check("a gun kills it", nodInsect.intState == Insect.State.DEAD and _nodSwarm.intKilled == 1, "%.0f armour left" % nodInsect.nodArmour.fltLeft)
	await _wait(6.0)
	_check("and it is cleared away", nodInsect.intState == Insect.State.GONE and not nodInsect.nodLook.visible, "state %d" % nodInsect.intState)
	await _reset(false)
	nodInsect = _nodSwarm.send(Vector2(0.0, -2.0), Vector3.ZERO, null)
	await _wait(1.0)
	nodInsect.vc3Position = Vector3(0.0, 0.0, -2.0)
	nodInsect.intState = Insect.State.LAND
	nodInsect._fltTime = -100.0
	_nodMech.objMover.vc3Position.y = 6.0
	_nodMech.objMover.bolOnGround = false
	await _wait(1.5)
	_check("landing on it squashes it", nodInsect.intState == Insect.State.DEAD, "state %d" % nodInsect.intState)


## Up in the air, looking at an insect that keeps still, 20 m ahead on the ground.
func _rise_over_one(fltHeight: float = 15.0) -> Insect:
	await _reset(false)
	var nodInsect: Insect = _nodSwarm.send(Vector2(0.0, -20.0), Vector3(0.0, 0.0, -20.0), null)
	await _wait(1.0)
	nodInsect.intState = Insect.State.LAND
	nodInsect._fltTime = -100.0
	_nodMech.objMover.vc3Position.y = fltHeight
	_nodMech.objMover.bolOnGround = false
	_nodMech.objOrders.fltPitch = -atan2(fltHeight + 7.0, 20.0)
	_nodMech.fltFuel = 0.5
	await _wait(0.05)
	return nodInsect


func _test_dive() -> void:
	var intCrushed: Array[int] = [0]
	_nodMech.crushed.connect(func(_vc3Place: Vector3) -> void: intCrushed[0] += 1)
	var nodInsect: Insect = await _rise_over_one()
	_nodMech.objOrders.bolDash = true
	await _wait(0.7)
	_check("a dash in the air, looking down, dives onto it", nodInsect.intState == Insect.State.DEAD and _nodMech.objMover.bolOnGround and intCrushed[0] == 1, "at %s" % _nodMech.objMover.vc3Position)
	_check("and it gives its fuel", _nodMech.fltFuel > 0.5 - _nodMech.resStats.fltDashFuel + _nodMech.resStats.fltCrushFuel - 0.01, "%.2f" % _nodMech.fltFuel)
	nodInsect = await _rise_over_one(60.0)
	_nodMech.objOrders.bolDash = true
	await _wait(0.1)
	_nodMech.objOrders.bolJet = true
	await _wait(0.5)
	_nodMech.objOrders.bolJet = false
	_check("the jetpack breaks off a dive", not _nodMech.objMover.bolOnGround and nodInsect.is_alive(), "%.0f m up" % _nodMech.objMover.vc3Position.y)
	nodInsect = await _rise_over_one()
	_nodMech.objOrders.fltPitch = 0.0
	await _wait(0.05)
	_nodMech.objOrders.bolDash = true
	await _wait(0.2)
	_check("looking ahead it is a dash, as before", _nodMech.objMover.vc3Position.y > 13.0 and nodInsect.is_alive(), "%.0f m up" % _nodMech.objMover.vc3Position.y)


## Seconds a mech lasts among all 40, up to 30. strHow: "still", "jogging" or "hovering".
func _survive(strHow: String) -> float:
	await _reset(false)
	_nodSwarm.send_all(_nodHull)
	var intSteps: int = 0
	while _nodMech.nodArmour.fltLeft > 0.0 and intSteps < 1800:
		if strHow == "jogging":
			_nodMech.objOrders.vc2Move = Vector2.UP
			_nodMech.objOrders.fltYaw += 0.006
		elif strHow == "hovering":
			_nodMech.objMover.vc3Position.y = 15.0
			_nodMech.objMover.vc3Velocity.y = 0.0
			_nodMech.objMover.bolOnGround = false
		await physics_frame
		intSteps += 1
	return float(intSteps) / 60.0


func _test_swarm() -> void:
	var fltStill: float = await _survive("still")
	_check("standing still among 40 is deadly, but not at once", fltStill > 6.0 and fltStill < 25.0, "%.1f s" % fltStill)
	var fltJog: float = await _survive("jogging")
	_check("jogging lasts longer", fltJog > fltStill * 1.3, "%.1f s, %.0f armour left" % [fltJog, _nodMech.nodArmour.fltLeft])
	var fltClosest: float = INF
	var nodInsectArray: Array[Node] = _nodSwarm.get_children()
	for intA: int in nodInsectArray.size():
		for intB: int in intA:
			if (nodInsectArray[intA] as Insect).intState == Insect.State.HUNT and (nodInsectArray[intB] as Insect).intState == Insect.State.HUNT:
				fltClosest = minf(fltClosest, (nodInsectArray[intA] as Insect).vc3Position.distance_to((nodInsectArray[intB] as Insect).vc3Position))
	_check("they don't run through each other", fltClosest > 0.7, "closest %.1f m" % fltClosest)
	var fltHover: float = await _survive("hovering")
	_check("in the air they can't reach it", _nodMech.nodArmour.fltLeft == 100.0, "%.0f armour after %.0f s" % [_nodMech.nodArmour.fltLeft, fltHover])
	print("[insect_test] the last step of 40 took %.2f ms" % _nodSwarm.fltStepTime)


func _test_cliff() -> void:
	await _reset(false)
	var nodInsect: Insect = _nodSwarm.send(Vector2(-100.0, 0.0), Vector3(-100.0, 30.0, 0.0), _nodHull)
	nodInsect._fltWait = 100.0
	var fltOff: float = 0.0
	var fltFastest: float = 0.0
	await _wait(0.8)
	for intStep: int in 480:
		var vc3Before: Vector3 = nodInsect.vc3Position
		await physics_frame
		fltOff = maxf(fltOff, absf(nodInsect.vc3Position.y - _nodSwarm.nodGround.get_height(nodInsect.vc3Position.x, 0.0)))
		fltFastest = maxf(fltFastest, vc3Before.distance_to(nodInsect.vc3Position) * 60.0)
	_check("it comes down a cliff with its feet on it", nodInsect.vc3Position.x > -40.0 and fltOff < 0.01, "at %s, %.2f m off" % [nodInsect.vc3Position, fltOff])
	_check("and not faster than it runs", fltFastest < 60.0, "%.0f m/s at most" % fltFastest)


func _test_damage() -> void:
	await _reset(false)
	var nodCockpit: Cockpit = _nodMech.get_node("Seat/Cockpit") as Cockpit
	var nodInside: CockpitDamage = nodCockpit.get_node("Sway/Damage") as CockpitDamage
	var nodOutside: MechDamage = _nodMech.get_node("Damage") as MechDamage
	var fnMarks: Callable = func() -> int: return _nodMech.find_children("*", "Decal", true, false).filter(func(nodMark: Node) -> bool: return (nodMark as Decal).visible).size()
	await _wait(0.1)
	_check("a whole mech shows nothing", fnMarks.call() == 0 and not nodInside.nodCrackArray[0].visible and nodCockpit.nodArmourBar.fltValue == 1.0, "%d marks" % fnMarks.call())
	_nodBattle.deal(_hit(45.0))
	await _wait(0.1)
	_check("at 55% the glass cracks and the left arms are marked", nodInside.nodCrackArray[0].visible and fnMarks.call() == 6 and nodInside.nodHitLight.position.x < 0.0, "%d marks" % fnMarks.call())
	_check("and the bar shows it", absf(nodCockpit.nodArmourBar.fltValue - 0.55) < 0.001, "%.2f" % nodCockpit.nodArmourBar.fltValue)
	_nodBattle.deal(_hit(15.0))
	await _wait(0.1)
	_check("at 40% it smokes on that side", nodOutside.nodSmokeLeft.emitting and not nodOutside.nodSmokeRight.emitting, "")
	_nodBattle.deal(_hit(25.0))
	await _wait(3.0)
	_check("at 15% it burns, and there is smoke inside", nodOutside.nodFireLeft.emitting and nodInside.nodSmoke.emitting, "")
	var intLost: Array[int] = [0]
	_nodMech.nodArmour.broke.connect(func(_objHit: Hit) -> void: intLost[0] += 1)
	_nodBattle.deal(_hit(50.0))
	_nodBattle.deal(_hit(50.0))
	_check("at nothing it is lost, once", intLost[0] == 1 and not _nodSwarm.is_prey(_nodHull), "%d times" % intLost[0])
	_nodMech.start(Vector2.ZERO, Vector2.UP, true)
	await _wait(0.1)
	_check("a new start mends all of it", _nodMech.nodArmour.fltLeft == 100.0 and fnMarks.call() == 0 and not nodInside.nodCrackArray[0].visible, "%d marks" % fnMarks.call())
