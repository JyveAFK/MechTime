class_name Swarm
extends Node3D
## All insects of the valley: makes them at the start, lends them to the nests, moves them, keeps them apart, and decides how many may
## attack at once.

signal died(nodInsect: Insect)

@export var nodBattle: Battle
@export var nodGround: Ground
@export var scnInsect: PackedScene
## The most insects at once, the dead ones that still lie there included.
@export var intMost: int = 40
## How many may attack at once. The others circle.
@export var intAttackers: int = 4
## Insects this far from all prey are taken away: nobody sees them.
@export var fltLost: float = 700.0

const _INT_THINK_EACH: int = 4 # Each insect looks round once in this many steps.

## Off while the valley loads.
var bolRunning: bool = false
## What the insects go for: physics bodies with an Armour, with their origin between their feet. The player's mech, and later others.
var nodPreyArray: Array[PhysicsBody3D] = []
## Milliseconds that the last step took.
var fltStepTime: float = 0.0
var intKilled: int = 0

var _nodInsectArray: Array[Insect] = []
var _nodNestArray: Array[InsectNest] = []
var _intStep: int = 0


func _ready() -> void:
	for intInsect: int in intMost:
		var nodInsect: Insect = scnInsect.instantiate() as Insect
		nodInsect.nodSwarm = self
		add_child(nodInsect)
		_nodInsectArray.append(nodInsect)


func add_nest(nodNest: InsectNest) -> void:
	_nodNestArray.append(nodNest)


## Everything as it was at the start.
func restart() -> void:
	intKilled = 0
	for nodInsect: Insect in _nodInsectArray:
		nodInsect.remove()
	for nodNest: InsectNest in _nodNestArray:
		nodNest.start()


## Lets one come out of the ground, or gives null when there are enough. nodTarget = what it goes for at once, or null.
func send(vc2Place: Vector2, vc3Home: Vector3, nodTarget: PhysicsBody3D) -> Insect:
	for nodInsect: Insect in _nodInsectArray:
		if nodInsect.intState == Insect.State.GONE:
			var vc3Place: Vector3 = Vector3(vc2Place.x, nodGround.get_height(vc2Place.x, vc2Place.y), vc2Place.y)
			nodInsect.rise(vc3Place, vc3Home, nodTarget)
			nodBattle.nodEffects.show_dig(vc3Place)
			return nodInsect
	return null


## As many as there can be, all round this prey, for trying things out and measuring.
func send_all(nodTarget: PhysicsBody3D) -> void:
	for intInsect: int in intMost:
		var vc3Prey: Vector3 = nodTarget.global_position
		var vc2Place: Vector2 = Vector2(vc3Prey.x, vc3Prey.z) + Vector2.from_angle(TAU * float(intInsect) / float(intMost)) * randf_range(35.0, 60.0)
		if send(vc2Place, vc3Prey, nodTarget) == null:
			return


func get_alive_count() -> int:
	return _nodInsectArray.reduce(func(intSum: int, nodInsect: Insect) -> int: return intSum + int(nodInsect.is_alive()), 0)


## How many of a nest are alive.
func get_count_of(vc3Home: Vector3) -> int:
	return _nodInsectArray.reduce(func(intSum: int, nodInsect: Insect) -> int: return intSum + int(nodInsect.is_alive() and nodInsect.vc3Home == vc3Home), 0)


func may_attack() -> bool:
	var intAttacking: int = 0
	for nodInsect: Insect in _nodInsectArray:
		if nodInsect.is_attacking():
			intAttacking += 1
	return intAttacking < intAttackers


func is_prey(nodBody: PhysicsBody3D) -> bool:
	return is_instance_valid(nodBody) and nodPreyArray.has(nodBody) and Armour.of(nodBody).fltLeft > 0.0


## The nearest thing to attack, or null.
func find_prey(vc3From: Vector3, fltWithin: float) -> PhysicsBody3D:
	var nodNearest: PhysicsBody3D = null
	for nodPrey: PhysicsBody3D in nodPreyArray:
		var fltAway: float = nodPrey.global_position.distance_to(vc3From)
		if fltAway < fltWithin and is_prey(nodPrey):
			fltWithin = fltAway
			nodNearest = nodPrey
	return nodNearest


## All of this nest that have nothing to do go for this prey.
func rouse(vc3Home: Vector3, nodPrey: PhysicsBody3D) -> void:
	for nodInsect: Insect in _nodInsectArray:
		if nodInsect.is_alive() and nodInsect.nodPrey == null and nodInsect.vc3Home == vc3Home:
			nodInsect.hunt(nodPrey)


## The speed that takes an insect away from the others and from nests, in metres per second.
func get_push(nodInsect: Insect) -> Vector2:
	var vc2Push: Vector2 = Vector2.ZERO
	var vc3At: Vector3 = nodInsect.vc3Position
	var fltApart: float = nodInsect.resStats.fltApart
	for nodOther: Insect in _nodInsectArray:
		var fltX: float = vc3At.x - nodOther.vc3Position.x
		var fltZ: float = vc3At.z - nodOther.vc3Position.z
		if absf(fltX) < fltApart and absf(fltZ) < fltApart and nodOther != nodInsect and nodOther.is_alive():
			var vc2Away: Vector2 = Vector2(fltX, fltZ)
			var fltAway: float = vc2Away.length()
			if fltAway < 0.01:
				vc2Away = Vector2.from_angle(randf() * TAU)
			vc2Push += vc2Away.normalized() * maxf(1.0 - fltAway / fltApart, 0.0) * 14.0
	for nodNest: InsectNest in _nodNestArray:
		var vc2Away: Vector2 = Vector2(vc3At.x - nodNest.global_position.x, vc3At.z - nodNest.global_position.z)
		if nodNest.bolStanding and vc2Away.length() < nodNest.fltRadius + 2.0:
			vc2Push += vc2Away.normalized() * 25.0
	return vc2Push


func count_death(nodInsect: Insect) -> void:
	intKilled += 1
	nodBattle.nodEffects.show_splat(nodInsect.vc3Position + Vector3.UP)
	died.emit(nodInsect)


func _physics_process(fltDelta: float) -> void:
	if not bolRunning:
		return
	var intStart: int = Time.get_ticks_usec()
	_intStep += 1
	for nodNest: InsectNest in _nodNestArray:
		nodNest.step(fltDelta)
	for intInsect: int in _nodInsectArray.size():
		var nodInsect: Insect = _nodInsectArray[intInsect]
		if nodInsect.intState == Insect.State.GONE:
			continue
		var bolThink: bool = (_intStep + intInsect) % _INT_THINK_EACH == 0
		nodInsect.step(fltDelta, bolThink)
		if bolThink and _is_lost(nodInsect.vc3Position):
			nodInsect.remove()
	fltStepTime = float(Time.get_ticks_usec() - intStart) / 1000.0


func _process(fltDelta: float) -> void:
	if not bolRunning:
		return
	var nodCamera: Camera3D = get_viewport().get_camera_3d()
	var vc3Camera: Vector3 = Vector3.ZERO if nodCamera == null else nodCamera.global_position
	var fltPart: float = Engine.get_physics_interpolation_fraction()
	for nodInsect: Insect in _nodInsectArray:
		if nodInsect.intState != Insect.State.GONE:
			nodInsect.draw(fltPart, fltDelta, vc3Camera)


func _is_lost(vc3At: Vector3) -> bool:
	for nodPrey: PhysicsBody3D in nodPreyArray:
		if nodPrey.global_position.distance_to(vc3At) < fltLost:
			return false
	return true
