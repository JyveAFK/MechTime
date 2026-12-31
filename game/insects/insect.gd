class_name Insect
extends AnimatableBody3D
## One insect: comes out of the ground, roams round its nest, hunts what it sees, circles it, and leaps at it when it is its turn. It runs over
## the ground as it is, cliffs too. The Swarm moves all of them (step() and draw()) and uses them again once they are gone.

enum State { GONE, RISE, ROAM, HUNT, RUSH, WARN, LEAP, LAND, DEAD }

@export var resStats: InsectStats
@export var nodArmour: Armour
## What is drawn. Follows the body smoothly between the physics steps.
@export var nodLook: Node3D
@export var nodModel: ModelSlot
## Drawn over it for a moment when it is hit, and while it is about to leap.
@export var matFlash: Material
@export var matWarning: Material

const _FLT_RISE_TIME: float = 0.7
const _FLT_DEEP: float = 2.5
const _FLT_LIE_TIME: float = 4.0
const _FLT_SINK_TIME: float = 1.5
const _FLT_LEGS_SEEN: float = 200.0 # Legs move up to this many metres from the camera.

var nodSwarm: Swarm
var intState: State = State.GONE
## Where it belongs: its nest.
var vc3Home: Vector3 = Vector3.ZERO
var nodPrey: PhysicsBody3D = null
var vc3Position: Vector3 = Vector3.ZERO
var vc3Speed: Vector3 = Vector3.ZERO

var _vc3Before: Vector3 = Vector3.ZERO
var _basNow: Basis = Basis.IDENTITY
var _basBefore: Basis = Basis.IDENTITY
var _vc3Up: Vector3 = Vector3.UP
var _fltYaw: float = 0.0
var _fltTime: float = 0.0 # Seconds in this state.
var _fltWait: float = 0.0 # Seconds until it may attack again, or roams on.
var _fltSide: float = 1.0 # Which way round it circles.
var _vc2Goal: Vector2 = Vector2.ZERO
var _vc2Push: Vector2 = Vector2.ZERO # Away from the others.
var _bolBitten: bool = false
var _bolInReach: bool = false
var _fltFlash: float = 0.0
var _matOver: Material = null
var _fltWalked: float = 0.0
var _nodPartArray: Array[GeometryInstance3D] = []
var _nodLegArray: Array[Node3D] = []
var _vc3LegArray: Array[Vector3] = [] # How each leg is turned at rest.
var _nodPlayer: AnimationPlayer = null # Of your own model, if it has one.


func _ready() -> void:
	nodArmour.hurt.connect(_on_hurt)
	nodArmour.broke.connect(_on_broke)
	for nodPart: Node in nodLook.find_children("*", "GeometryInstance3D", true, false):
		_nodPartArray.append(nodPart as GeometryInstance3D)
	if nodModel.bolIsOverride:
		var nodPlayerArray: Array[Node] = nodLook.find_children("*", "AnimationPlayer", true, false)
		if not nodPlayerArray.is_empty():
			_nodPlayer = nodPlayerArray[0] as AnimationPlayer
	else:
		for nodLeg: Node in nodModel.find_children("Leg*", "Node3D", false, false):
			_nodLegArray.append(nodLeg as Node3D)
			_vc3LegArray.append((nodLeg as Node3D).rotation)
	remove()


## Comes out of the ground here. nodTarget = what it goes for at once, or null.
func rise(vc3Place: Vector3, vc3Nest: Vector3, nodTarget: PhysicsBody3D) -> void:
	nodArmour.fltMost = resStats.fltArmour
	nodArmour.mend()
	vc3Home = vc3Nest
	nodPrey = nodTarget
	vc3Position = vc3Place + Vector3.DOWN * _FLT_DEEP
	vc3Speed = Vector3.ZERO
	_vc3Up = nodSwarm.nodGround.get_normal(vc3Place.x, vc3Place.z)
	_fltYaw = randf() * TAU
	_fltSide = 1.0 if randf() < 0.5 else -1.0
	_fltWait = randf_range(0.5, resStats.fltWaitMost)
	_vc2Goal = Vector2(vc3Place.x, vc3Place.z)
	_vc2Push = Vector2.ZERO
	_turn_body(1.0, 0.0)
	_vc3Before = vc3Position
	_basBefore = _basNow
	collision_layer = Battle.INT_INSECTS
	nodLook.visible = true
	_go(State.RISE)
	draw(1.0, 0.0, Vector3.ZERO)


## Takes it off the field, without a trace.
func remove() -> void:
	intState = State.GONE
	nodPrey = null
	collision_layer = 0
	nodLook.visible = false
	_fltFlash = 0.0
	_cover(null)


func is_alive() -> bool:
	return intState != State.GONE and intState != State.DEAD


func is_attacking() -> bool:
	return intState == State.RUSH or intState == State.WARN or intState == State.LEAP


func is_hunting() -> bool:
	return is_alive() and nodPrey != null


func hunt(nodTarget: PhysicsBody3D) -> void:
	nodPrey = nodTarget
	if intState == State.ROAM:
		_go(State.HUNT)


## One moment. bolThink = also look round; that is done only every few steps.
func step(fltDelta: float, bolThink: bool) -> void:
	_vc3Before = vc3Position
	_basBefore = _basNow
	_fltTime += fltDelta
	_fltWait -= fltDelta
	if bolThink and is_alive():
		_think()
	match intState:
		State.RISE:
			var fltDeep: float = _FLT_DEEP * (1.0 - minf(_fltTime / _FLT_RISE_TIME, 1.0))
			vc3Position.y = nodSwarm.nodGround.get_height(vc3Position.x, vc3Position.z) - fltDeep
			if _fltTime >= _FLT_RISE_TIME:
				_go(State.ROAM if nodPrey == null else State.HUNT)
		State.ROAM:
			_roam(fltDelta)
		State.HUNT:
			_circle(fltDelta)
		State.RUSH:
			var vc2To: Vector2 = _to_prey()
			_run(vc2To.normalized() * resStats.fltSpeed * 1.15 + _vc2Push * 0.3, fltDelta)
			if vc2To.length() < resStats.fltLeapReach:
				_go(State.WARN)
		State.WARN:
			var vc2To: Vector2 = _to_prey()
			_run(Vector2.ZERO, fltDelta)
			_face(vc2To, 12.0 * fltDelta)
			_turn_body(12.0 * fltDelta, 0.5 * smoothstep(0.0, resStats.fltWarning * 0.6, _fltTime)) # Rears up.
			if _fltTime >= resStats.fltWarning:
				_leap()
		State.LEAP:
			_fly(fltDelta)
		State.LAND:
			_run(Vector2.ZERO, fltDelta)
			if _fltTime >= resStats.fltDazed:
				_fltWait = randf_range(resStats.fltWaitLeast, resStats.fltWaitMost)
				_go(State.HUNT)
		State.DEAD:
			_lie(fltDelta)
	global_transform = Transform3D(_basNow, vc3Position)


## Draws it fltPart (0 to 1) of the way from the last physics step to this one.
func draw(fltPart: float, fltDelta: float, vc3Camera: Vector3) -> void:
	var vc3Now: Vector3 = _vc3Before.lerp(vc3Position, fltPart)
	nodLook.global_transform = Transform3D(_basBefore.slerp(_basNow, fltPart), vc3Now)
	if _fltFlash > 0.0:
		_fltFlash -= fltDelta
	_cover(matFlash if _fltFlash > 0.0 else (matWarning if intState == State.WARN else null))
	var fltPace: float = Vector2(vc3Speed.x, vc3Speed.z).length()
	if _nodPlayer != null:
		_nodPlayer.speed_scale = 0.0 if intState == State.DEAD else maxf(fltPace / resStats.fltSpeed, 0.2) * 1.5
	elif vc3Now.distance_squared_to(vc3Camera) < _FLT_LEGS_SEEN * _FLT_LEGS_SEEN:
		_move_legs(fltPace, fltDelta)


func _go(intNext: State) -> void:
	intState = intNext
	_fltTime = 0.0


func _think() -> void:
	_vc2Push = nodSwarm.get_push(self)
	if nodPrey != null:
		var fltAway: float = _to_prey().length()
		if not nodSwarm.is_prey(nodPrey) or fltAway > resStats.fltForget:
			nodPrey = null
			if intState == State.HUNT or intState == State.RUSH or intState == State.WARN:
				_go(State.ROAM)
			return
		var vc3Prey: Vector3 = nodPrey.global_position
		_bolInReach = vc3Prey.y - nodSwarm.nodGround.get_height(vc3Prey.x, vc3Prey.z) <= resStats.fltLeapHeight
		if intState == State.RUSH and (not _bolInReach or fltAway > resStats.fltRing * 2.5):
			_go(State.HUNT)
		elif intState == State.HUNT and _fltWait <= 0.0 and _bolInReach and fltAway < resStats.fltRing * 1.6 and nodSwarm.may_attack():
			_go(State.RUSH)
	elif intState == State.ROAM:
		var nodSeen: PhysicsBody3D = nodSwarm.find_prey(vc3Position, resStats.fltSight)
		if nodSeen != null:
			nodSwarm.rouse(vc3Home, nodSeen)


func _roam(fltDelta: float) -> void:
	var vc2To: Vector2 = _vc2Goal - Vector2(vc3Position.x, vc3Position.z)
	if vc2To.length() < 2.0 or _fltTime > 20.0:
		_vc2Goal = Vector2(vc3Home.x, vc3Home.z) + Vector2.from_angle(randf() * TAU) * randf_range(10.0, 26.0)
		_fltWait = randf_range(0.5, 4.0)
		_fltTime = 0.0
	var bolFar: bool = vc2To.length() > 60.0 # On its way back home.
	_run((vc2To.normalized() * (resStats.fltSpeed if bolFar else resStats.fltRoamSpeed) if _fltWait <= 0.0 or bolFar else Vector2.ZERO) + _vc2Push * 0.3, fltDelta)


func _circle(fltDelta: float) -> void:
	if nodPrey == null:
		_go(State.ROAM)
		return
	var vc2To: Vector2 = _to_prey()
	var fltAway: float = vc2To.length()
	var vc2Way: Vector2 = vc2To / maxf(fltAway, 0.01)
	var vc2Wanted: Vector2 = vc2Way
	if fltAway < resStats.fltRing * 1.5:
		vc2Wanted = (vc2Way * clampf((fltAway - resStats.fltRing) / 6.0, -1.0, 1.0) + vc2Way.orthogonal() * _fltSide * 0.7).limit_length(1.0) * 0.8
	_run(vc2Wanted * resStats.fltSpeed + _vc2Push, fltDelta)


## Runs over the ground, whatever its slope: uphill and downhill it covers as many metres of ground as on the flat.
func _run(vc2Wanted: Vector2, fltDelta: float) -> void:
	var nodGround: Ground = nodSwarm.nodGround
	var vc2Speed: Vector2 = Vector2(vc3Speed.x, vc3Speed.z).move_toward(vc2Wanted.limit_length(resStats.fltSpeed * 1.2), resStats.fltGrip * fltDelta)
	var vc2Slope: Vector2 = nodGround.get_slope(vc3Position.x, vc3Position.z)
	var fltClimb: float = vc2Slope.dot(vc2Speed.normalized())
	var vc2Way: Vector2 = vc2Speed * fltDelta / sqrt(1.0 + fltClimb * fltClimb)
	vc3Position.x += vc2Way.x
	vc3Position.z += vc2Way.y
	vc3Position.y = nodGround.get_height(vc3Position.x, vc3Position.z)
	vc3Speed = Vector3(vc2Speed.x, 0.0, vc2Speed.y)
	_vc3Up = _vc3Up.lerp(Vector3(-vc2Slope.x, 1.0, -vc2Slope.y).normalized(), minf(10.0 * fltDelta, 1.0)).normalized()
	if intState != State.WARN:
		if vc2Speed.length() > 1.0:
			_face(vc2Speed, 9.0 * fltDelta)
		_turn_body(12.0 * fltDelta, 0.0)


func _leap() -> void:
	if nodPrey == null:
		_go(State.ROAM)
		return
	var vc3To: Vector3 = nodPrey.global_position + Vector3.UP * randf_range(4.0, 7.0) - vc3Position
	var fltFlight: float = clampf(vc3To.length() / resStats.fltLeapSpeed, 0.35, 0.9)
	vc3Speed = vc3To / fltFlight + Vector3.UP * resStats.fltGravity * fltFlight * 0.5
	_bolBitten = false
	_go(State.LEAP)


func _fly(fltDelta: float) -> void:
	vc3Speed.y -= resStats.fltGravity * fltDelta
	vc3Position += vc3Speed * fltDelta
	_vc3Up = _vc3Up.lerp(Vector3.UP, minf(4.0 * fltDelta, 1.0)).normalized()
	_turn_body(10.0 * fltDelta, clampf(vc3Speed.y * 0.05, -0.8, 0.8))
	if not _bolBitten:
		for objHit: Hit in nodSwarm.nodBattle.find_touched(vc3Position + Vector3.UP * 0.8, resStats.fltBiteSize, Battle.INT_MECHS):
			if objHit.nodBody == null:
				continue
			objHit.vc3Way = vc3Speed.normalized()
			objHit.fltDamage = resStats.fltBite
			_bolBitten = true
			vc3Speed = Vector3(-vc3Speed.x * 0.35, 4.0, -vc3Speed.z * 0.35) # Bounces off.
			nodSwarm.nodBattle.deal(objHit)
			break
	var fltHeight: float = nodSwarm.nodGround.get_height(vc3Position.x, vc3Position.z)
	if vc3Position.y <= fltHeight and (vc3Speed.y < 0.0 or vc3Position.y < fltHeight - 0.5):
		vc3Position.y = fltHeight
		vc3Speed *= 0.4
		_go(State.LAND)


## Dead: is thrown on its back, lies there, and sinks into the ground.
func _lie(fltDelta: float) -> void:
	var fltHeight: float = nodSwarm.nodGround.get_height(vc3Position.x, vc3Position.z)
	if _fltTime > _FLT_LIE_TIME:
		vc3Position.y -= _FLT_DEEP * fltDelta / _FLT_SINK_TIME
		if _fltTime > _FLT_LIE_TIME + _FLT_SINK_TIME:
			remove()
		return
	vc3Speed.y -= resStats.fltGravity * fltDelta
	vc3Position += vc3Speed * fltDelta
	if vc3Position.y <= fltHeight + 1.2:
		vc3Position.y = fltHeight + 1.2 # Its back is this far from its feet.
		vc3Speed = Vector3(vc3Speed.x, 0.0, vc3Speed.z).move_toward(Vector3.ZERO, 40.0 * fltDelta)
	var basBack: Basis = Basis(Vector3.UP, _fltYaw) * Basis(Vector3.BACK, PI * 0.95)
	_basNow = _basNow.slerp(basBack, minf(9.0 * fltDelta, 1.0)).orthonormalized()


func _to_prey() -> Vector2:
	if nodPrey == null:
		return Vector2.ZERO
	return Vector2(nodPrey.global_position.x - vc3Position.x, nodPrey.global_position.z - vc3Position.z)


func _face(vc2Way: Vector2, fltPart: float) -> void:
	_fltYaw = lerp_angle(_fltYaw, atan2(-vc2Way.x, -vc2Way.y), minf(fltPart, 1.0))


## Stands on the slope, looking along its yaw, with its front raised by fltRear radians.
func _turn_body(fltPart: float, fltRear: float) -> void:
	var vc3Ahead: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, _fltYaw)
	vc3Ahead = vc3Ahead.slide(_vc3Up)
	var basWanted: Basis = Basis.looking_at(vc3Ahead, _vc3Up) * Basis(Vector3.RIGHT, fltRear)
	_basNow = _basNow.slerp(basWanted, minf(fltPart, 1.0)).orthonormalized()


## Three legs at a time, the way insects walk.
func _move_legs(fltPace: float, fltDelta: float) -> void:
	_fltWalked += fltPace * fltDelta
	for intLeg: int in _nodLegArray.size():
		var fltSide: float = signf(_nodLegArray[intLeg].position.x)
		var fltSwing: float = 0.0
		var fltLift: float = 0.0
		if intState == State.DEAD:
			fltLift = 0.9 # Curled up.
		elif not (intState == State.LEAP or intState == State.WARN) and fltPace > 0.3:
			var fltPhase: float = _fltWalked * 1.9 + (PI if intLeg % 2 == 0 else 0.0)
			fltSwing = sin(fltPhase) * 0.45
			fltLift = maxf(cos(fltPhase), 0.0) * 0.35
		elif intState == State.LEAP:
			fltLift = 0.5
		_nodLegArray[intLeg].rotation = _vc3LegArray[intLeg] + Vector3(0.0, fltSwing * fltSide, fltLift * fltSide)


func _cover(matOver: Material) -> void:
	if matOver == _matOver:
		return
	_matOver = matOver
	for nodPart: GeometryInstance3D in _nodPartArray:
		nodPart.material_overlay = matOver


func _on_hurt(objHit: Hit) -> void:
	_fltFlash = 0.06
	if intState != State.LEAP:
		vc3Speed += Vector3(objHit.vc3Way.x, 0.0, objHit.vc3Way.z) * minf(objHit.fltDamage * 0.4, 12.0)
	if nodPrey == null:
		var nodSeen: PhysicsBody3D = nodSwarm.find_prey(vc3Position, resStats.fltForget)
		if nodSeen != null:
			nodSwarm.rouse(vc3Home, nodSeen)


func _on_broke(objHit: Hit) -> void:
	collision_layer = 0
	nodPrey = null
	vc3Speed = vc3Speed * 0.5 + objHit.vc3Way * minf(objHit.fltDamage * 0.35, 28.0) + Vector3.UP * 7.0
	_go(State.DEAD)
	nodSwarm.count_death(self)
