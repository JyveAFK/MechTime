class_name GroundMover
extends RefCounted
## Moves something with feet over the ground: walking, falling, flying and landing. It can't walk up a cliff, slides along
## one it runs into, and slides down when it stands on ground that is too steep. It knows nothing of keys or fuel: whoever
## uses it says how fast it wants to go and how hard it is pushed up.

## Where the feet are.
var vc3Position: Vector3 = Vector3.ZERO
var vc3Velocity: Vector3 = Vector3.ZERO
var bolOnGround: bool = false
## Standing on ground too steep to hold on to.
var bolSliding: bool = false

## Metres from the middle to the front. Cliffs stop it from this far.
var fltRadius: float = 2.5
## The steepest ground it can walk on, in degrees.
var fltSteepest: float = 45.0:
	set(fltValue):
		fltSteepest = fltValue
		_fltClimb = tan(deg_to_rad(fltSteepest))
var fltGravity: float = 20.0
## How fast it gets up to speed and stops, in metres per second, each second.
var fltGrip: float = 40.0
var fltGripInAir: float = 25.0
## The fastest it slides down a cliff, in metres per second.
var fltSlideSpeed: float = 25.0

const _FLT_STRIDE: float = 1.0 # A longer way is cut into parts of this many metres, so that nothing is jumped over.

var _nodGround: Ground
var _fltClimb: float = tan(deg_to_rad(45.0)) # Metres up for each metre forward.


func _init(nodGround: Ground) -> void:
	_nodGround = nodGround


## Puts it down on the ground here, standing still.
func place(fltX: float, fltZ: float) -> void:
	vc3Position = Vector3(fltX, _nodGround.get_height(fltX, fltZ), fltZ)
	vc3Velocity = Vector3.ZERO
	bolOnGround = true
	bolSliding = false


## One moment of fltDelta seconds. vc2Wanted is the speed it wants along x and z; fltPush is how hard it is pushed up, in metres
## per second, each second (more than the gravity lifts it off).
func step(vc2Wanted: Vector2, fltPush: float, fltDelta: float) -> void:
	var vc2Speed: Vector2 = Vector2(vc3Velocity.x, vc3Velocity.z)
	if bolOnGround and fltPush > fltGravity:
		bolOnGround = false
	bolSliding = false
	if bolOnGround:
		var vc2Slope: Vector2 = _nodGround.get_slope(vc3Position.x, vc3Position.z, fltRadius)
		var fltSlope: float = vc2Slope.length()
		if fltSlope > _fltClimb:
			bolSliding = true
			var vc2Down: Vector2 = -vc2Slope / fltSlope
			vc2Wanted = vc2Down * fltSlideSpeed / sqrt(1.0 + fltSlope * fltSlope)
		vc3Velocity.y = 0.0
	else:
		vc3Velocity.y += (fltPush - fltGravity) * fltDelta
	vc2Speed = vc2Speed.move_toward(vc2Wanted, (fltGrip if bolOnGround else fltGripInAir) * fltDelta)
	var vc2Way: Vector2 = vc2Speed * fltDelta
	var intParts: int = maxi(ceili(vc2Way.length() / _FLT_STRIDE), 1)
	var bolStopped: bool = false
	for intPart: int in intParts:
		var vc2Part: Vector2 = vc2Way / float(intParts)
		if vc2Part != Vector2.ZERO and not _is_open(vc2Part):
			# Go along the cliff instead: leave out the part that goes up it.
			var vc2Up: Vector2 = _nodGround.get_slope(vc3Position.x + vc2Part.x, vc3Position.z + vc2Part.y, fltRadius).normalized()
			vc2Part -= vc2Up * maxf(vc2Part.dot(vc2Up), 0.0)
			if not _is_open(vc2Part):
				vc2Part = Vector2.ZERO
			bolStopped = true
		var fltFrom: float = _nodGround.get_height(vc3Position.x, vc3Position.z)
		vc3Position += Vector3(vc2Part.x, vc3Velocity.y * fltDelta / float(intParts), vc2Part.y)
		_meet_ground(vc2Part.length(), fltFrom)
		if bolStopped:
			vc2Speed = vc2Part * float(intParts) / maxf(fltDelta, 0.0001)
			vc2Way = vc2Part * float(intParts)
	vc3Velocity.x = vc2Speed.x
	vc3Velocity.z = vc2Speed.y


## Whether there is no cliff in the way of this small move.
func _is_open(vc2Move: Vector2) -> bool:
	var fltLength: float = vc2Move.length()
	if fltLength == 0.0:
		return true
	var vc2Ahead: Vector2 = vc2Move * (1.0 + fltRadius / fltLength)
	if _nodGround.get_height(vc3Position.x + vc2Ahead.x, vc3Position.z + vc2Ahead.y) - vc3Position.y > _fltClimb * (fltLength + fltRadius):
		return false
	# Going up a cliff at a slant is not steep along the way, so look at the ground itself too.
	var vc2Next: Vector2 = Vector2(vc3Position.x, vc3Position.z) + vc2Move
	return _nodGround.get_height(vc2Next.x, vc2Next.y) <= vc3Position.y + 0.001 \
			or _nodGround.get_slope(vc2Next.x, vc2Next.y, fltRadius).length() <= _fltClimb


## Keeps the feet on the ground, or lets go of it where it falls away, or lands. fltFrom was the ground's height before a move of
## fltLength metres.
func _meet_ground(fltLength: float, fltFrom: float) -> void:
	var fltHeight: float = _nodGround.get_height(vc3Position.x, vc3Position.z)
	if bolOnGround:
		if not bolSliding and fltFrom - fltHeight > _fltClimb * 1.5 * fltLength + 0.05:
			bolOnGround = false
		else:
			vc3Position.y = fltHeight
	elif vc3Position.y <= fltHeight:
		vc3Position.y = fltHeight
		vc3Velocity.y = maxf(vc3Velocity.y, 0.0)
		bolOnGround = vc3Velocity.y == 0.0
