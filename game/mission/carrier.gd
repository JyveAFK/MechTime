class_name Carrier
extends Node3D
## The flying carrier: holds the mech above the drop, flies off once it is launched, and comes to fetch it. Its origin is where the feet of the
## mech are that hangs in it, and -Z is its front.

## It hangs still where it was sent.
var bolThere: bool = false

const _FLT_AWAY_TIME: float = 14.0
const _FLT_FAR: float = 900.0 # Metres off at which it comes into view.
const _FLT_HIGH: float = 300.0

var _vc3From: Vector3 = Vector3.ZERO
var _vc3To: Vector3 = Vector3.ZERO
var _fltTime: float = 0.0 # Seconds that the flight takes. 0 = it isn't flying.
var _fltFlown: float = 0.0
var _bolLeaving: bool = false


func wait_at(vc3Place: Vector3, fltYaw: float) -> void:
	position = vc3Place
	rotation = Vector3(0.0, fltYaw, 0.0)
	_fltTime = 0.0
	bolThere = true
	visible = true


## Flies off, forwards and up.
func leave() -> void:
	_fly(position, position - basis.z * _FLT_FAR * 1.5 + Vector3.UP * _FLT_HIGH, _FLT_AWAY_TIME, true)


## Flies in from far off, the way it faces.
func come_to(vc3Place: Vector3, fltSeconds: float) -> void:
	_fly(vc3Place + basis.z * _FLT_FAR + Vector3.UP * _FLT_HIGH, vc3Place, fltSeconds, false)


func get_time_left() -> float:
	return maxf(_fltTime - _fltFlown, 0.0)


func _fly(vc3From: Vector3, vc3To: Vector3, fltSeconds: float, bolLeaving: bool) -> void:
	_vc3From = vc3From
	_vc3To = vc3To
	_fltTime = maxf(fltSeconds, 0.01)
	_fltFlown = 0.0
	_bolLeaving = bolLeaving
	position = vc3From
	bolThere = false
	visible = true


func _process(fltDelta: float) -> void:
	if _fltTime == 0.0:
		return
	_fltFlown = minf(_fltFlown + fltDelta, _fltTime)
	# Off slowly and then fast, or in fast and then slowly.
	position = _vc3From.lerp(_vc3To, ease(_fltFlown / _fltTime, 2.2 if _bolLeaving else 0.35))
	if _fltFlown == _fltTime:
		_fltTime = 0.0
		visible = not _bolLeaving
		bolThere = not _bolLeaving
