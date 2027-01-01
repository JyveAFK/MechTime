class_name Battle
extends Node3D
## Where the fighting happens: flies the shots, finds what a line or a fist meets (the ground or a physics body), and deals out all
## damage. Everything that can be hit is a physics body with an Armour under it; the ground comes from Ground.

## Something was hit, after its armour has taken it.
signal dealt(objHit: Hit)

@export var nodGround: Ground
@export var nodEffects: BattleEffects
## Draws the shots: one long box for each.
@export var nodTracers: MultiMeshInstance3D
@export var fltTracerLength: float = 9.0

## Which physics layers things are on (their names are in Project Settings > Layer Names): solid things that a mech can't walk through,
## insects, and mechs.
const INT_THINGS: int = 1
const INT_INSECTS: int = 2
const INT_MECHS: int = 4
## What the player's shots and fists meet.
const INT_TARGETS: int = INT_THINGS | INT_INSECTS

const _INT_MOST_SHOTS: int = 256

class Shot:
	var vc3Before: Vector3
	var vc3Now: Vector3
	var vc3Start: Vector3
	var vc3Speed: Vector3
	var fltLeft: float # Metres it still flies.
	var resGun: GunStats

var _objShotArray: Array[Shot] = []
var _shpBall: SphereShape3D = SphereShape3D.new()
var _shpMech: CapsuleShape3D = CapsuleShape3D.new()


func _ready() -> void:
	nodTracers.multimesh.instance_count = _INT_MOST_SHOTS
	nodTracers.multimesh.visible_instance_count = 0


## What the line between two places meets first, or null. The damage is still to be filled in.
func find_hit(vc3From: Vector3, vc3To: Vector3) -> Hit:
	var vc3Ground: Vector3 = nodGround.find_hit(vc3From, vc3To)
	var vc3End: Vector3 = vc3To if vc3Ground == Vector3.INF else vc3Ground
	var objHit: Hit = null
	if vc3From != vc3End:
		var qryLine: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(vc3From, vc3End, INT_TARGETS)
		qryLine.hit_from_inside = true
		var dicFound: Dictionary = get_world_3d().direct_space_state.intersect_ray(qryLine)
		if not dicFound.is_empty():
			objHit = Hit.new(dicFound["position"], dicFound["normal"], dicFound["collider"] as PhysicsBody3D)
			if objHit.vc3Normal == Vector3.ZERO: # It started inside.
				objHit.vc3Normal = (vc3From - vc3To).normalized()
	if objHit == null and vc3Ground != Vector3.INF:
		objHit = Hit.new(vc3Ground, nodGround.get_normal(vc3Ground.x, vc3Ground.z))
	if objHit != null:
		objHit.vc3Way = (vc3To - vc3From).normalized()
	return objHit


## Everything on these layers that a ball touches, such as a fist, or else the ground. Empty = nothing.
func find_touched(vc3Middle: Vector3, fltRadius: float, intLayers: int = INT_TARGETS) -> Array[Hit]:
	var objHitArray: Array[Hit] = []
	_shpBall.radius = fltRadius
	for dicFound: Dictionary in get_world_3d().direct_space_state.intersect_shape(_ask(_shpBall, vc3Middle, intLayers)):
		var nodBody: PhysicsBody3D = dicFound["collider"] as PhysicsBody3D
		if nodBody == null:
			continue
		var vc3Out: Vector3 = vc3Middle - nodBody.global_position
		vc3Out.y = 0.0
		vc3Out = vc3Out.normalized() if vc3Out.length() > 0.01 else Vector3.UP
		objHitArray.append(Hit.new(vc3Middle - vc3Out * fltRadius * 0.7, vc3Out, nodBody))
	var fltHeight: float = nodGround.get_height(vc3Middle.x, vc3Middle.z)
	if objHitArray.is_empty() and vc3Middle.y - fltRadius < fltHeight:
		objHitArray.append(Hit.new(Vector3(vc3Middle.x, fltHeight, vc3Middle.z), nodGround.get_normal(vc3Middle.x, vc3Middle.z)))
	return objHitArray


## How far something with feet here has to move to stand clear of every solid thing. Zero = it does already.
func find_way_out(vc3Feet: Vector3, fltRadius: float, fltHeight: float) -> Vector3:
	_shpMech.radius = fltRadius
	_shpMech.height = maxf(fltHeight, fltRadius * 2.0)
	var vc3PairArray: Array[Vector3] = get_world_3d().direct_space_state.collide_shape(_ask(_shpMech, vc3Feet + Vector3.UP * _shpMech.height * 0.5, INT_THINGS), 8)
	var vc3Out: Vector3 = Vector3.ZERO
	for intPair: int in range(0, vc3PairArray.size(), 2): # The deepest point of the one, then of the other.
		var vc3This: Vector3 = vc3PairArray[intPair + 1] - vc3PairArray[intPair]
		if vc3This.length() > vc3Out.length():
			vc3Out = vc3This
	return vc3Out


## Fires a shot from vc3Muzzle. vc3Back is where the gun is held: whatever is between the two is hit at once, so that a barrel
## that pokes into something doesn't shoot past it.
func fire(vc3Back: Vector3, vc3Muzzle: Vector3, vc3Way: Vector3, resGun: GunStats) -> void:
	var objNear: Hit = find_hit(vc3Back, vc3Muzzle)
	if objNear != null:
		_land(objNear, resGun)
		return
	if _objShotArray.size() >= _INT_MOST_SHOTS:
		return
	var objShot: Shot = Shot.new()
	objShot.vc3Before = vc3Muzzle
	objShot.vc3Now = vc3Muzzle
	objShot.vc3Start = vc3Muzzle
	objShot.vc3Speed = vc3Way * resGun.fltShotSpeed
	objShot.fltLeft = resGun.fltRange
	objShot.resGun = resGun
	_objShotArray.append(objShot)


## A shot of this gun hits something.
func _land(objHit: Hit, resGun: GunStats) -> void:
	objHit.fltDamage = resGun.fltDamage
	deal(objHit)
	if resGun.fltBlast <= 0.0:
		return
	nodEffects.show_blast(objHit.vc3Place)
	for objNear: Hit in find_touched(objHit.vc3Place, resGun.fltBlast):
		if objNear.nodBody == objHit.nodBody or Armour.of(objNear.nodBody) == null:
			continue
		var vc3To: Vector3 = objNear.nodBody.global_position - objHit.vc3Place
		objNear.vc3Place = objNear.nodBody.global_position + Vector3.UP
		objNear.vc3Way = vc3To.normalized()
		objNear.vc3Normal = Vector3.UP
		objNear.fltDamage = resGun.fltDamage * lerpf(1.0, 0.4, clampf(vc3To.length() / resGun.fltBlast, 0.0, 1.0))
		deal(objNear)


## The one place where damage is done.
func deal(objHit: Hit) -> void:
	nodEffects.show_hit(objHit)
	var nodArmour: Armour = Armour.of(objHit.nodBody)
	if nodArmour != null:
		nodArmour.take(objHit)
	dealt.emit(objHit)


func get_shot_count() -> int:
	return _objShotArray.size()


func _physics_process(fltDelta: float) -> void:
	for intShot: int in range(_objShotArray.size() - 1, -1, -1):
		var objShot: Shot = _objShotArray[intShot]
		if objShot.fltLeft <= 0.0:
			_objShotArray.remove_at(intShot)
			continue
		var vc3Next: Vector3 = objShot.vc3Now + objShot.vc3Speed * fltDelta
		var objHit: Hit = find_hit(objShot.vc3Now, vc3Next)
		objShot.vc3Before = objShot.vc3Now
		objShot.vc3Now = vc3Next
		objShot.fltLeft -= objShot.vc3Speed.length() * fltDelta
		if objHit != null:
			_objShotArray.remove_at(intShot)
			_land(objHit, objShot.resGun)


func _process(_fltDelta: float) -> void:
	var fltPart: float = Engine.get_physics_interpolation_fraction()
	nodTracers.multimesh.visible_instance_count = _objShotArray.size()
	for intShot: int in _objShotArray.size():
		var objShot: Shot = _objShotArray[intShot]
		var vc3Head: Vector3 = objShot.vc3Before.lerp(objShot.vc3Now, fltPart)
		var fltLong: float = clampf(vc3Head.distance_to(objShot.vc3Start), 0.1, fltTracerLength)
		var vc3Way: Vector3 = objShot.vc3Speed.normalized()
		var basWay: Basis = Basis.looking_at(vc3Way, Vector3.RIGHT if absf(vc3Way.y) > 0.99 else Vector3.UP)
		nodTracers.multimesh.set_instance_transform(intShot, Transform3D(basWay.scaled_local(Vector3(1.0, 1.0, fltLong)), vc3Head - vc3Way * fltLong * 0.5))


func _ask(shpAny: Shape3D, vc3Middle: Vector3, intLayers: int) -> PhysicsShapeQueryParameters3D:
	var qryShape: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	qryShape.shape = shpAny
	qryShape.transform = Transform3D(Basis.IDENTITY, vc3Middle)
	qryShape.collision_mask = intLayers
	return qryShape
