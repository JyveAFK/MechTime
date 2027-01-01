class_name GunArm
extends Node3D
## An arm that holds a gun and points it. Its origin is the shoulder, and it points to -Z. MechArms tells it where to aim and when to fire, and
## the Hangar which gun it holds.

## The gun it starts with. See fit().
@export var resGun: GunStats
## Where the gun is held. A "Hand" marker in your own model of the arm moves it: see dicAttach of the arm's slot.
@export var nodHand: Node3D
@export var nodFlash: Node3D

const _FLT_FLASH_TIME: float = 0.045

var nodGun: ModelSlot
## Shots left, for a gun that has rounds.
var intRounds: int = 0
var _trnHand: Transform3D
var _fltWait: float = 0.0 # Seconds until the next shot.
var _fltKick: float = 0.0 # How far the gun is back, 0 to 1.
var _fltFlashLeft: float = 0.0


func _ready() -> void:
	_trnHand = nodHand.transform
	fit(resGun)
	nodFlash.visible = false


## Puts this gun in its hand, with all its rounds.
func fit(resNew: GunStats) -> void:
	if nodGun == null or resNew != resGun:
		if nodGun != null:
			nodGun.queue_free()
			nodHand.remove_child(nodGun)
		nodGun = resNew.scnModel.instantiate() as ModelSlot
		nodHand.add_child(nodGun)
		MechArms.hide_shadows(nodGun)
	resGun = resNew
	let_go()


func let_go() -> void:
	intRounds = resGun.intRounds
	_fltWait = 0.0
	_fltKick = 0.0
	_fltFlashLeft = 0.0


func aim_at(vc3Place: Vector3) -> void:
	look_at(vc3Place, Vector3.UP)


## One moment. Fires if it should and can, at vc3Place, and says whether it did.
func step(fltDelta: float, bolTrigger: bool, vc3Place: Vector3, nodMech: Mech) -> bool:
	_fltWait -= fltDelta
	if not bolTrigger or _fltWait > 0.0:
		_fltWait = maxf(_fltWait, -fltDelta)
		return false
	if resGun.intRounds > 0:
		if intRounds == 0:
			return false
		intRounds -= 1
	elif nodMech.bolSpent or not nodMech.use_energy(resGun.fltEnergy):
		return false
	_fltWait += 1.0 / resGun.fltRate
	var vc3Muzzle: Vector3 = get_muzzle()
	var vc3Way: Vector3 = (vc3Place - vc3Muzzle).normalized()
	for intPellet: int in resGun.intPellets:
		var fltStray: float = tan(deg_to_rad(resGun.fltStray)) * sqrt(randf())
		var vc3Strayed: Vector3 = (vc3Way + (global_basis.x * fltStray).rotated(vc3Way, randf() * TAU)).normalized()
		nodMech.nodBattle.fire(global_position, vc3Muzzle, vc3Strayed, resGun)
	_fltKick = 1.0
	_fltFlashLeft = _FLT_FLASH_TIME
	nodFlash.rotation.z = randf() * TAU
	return true


func get_muzzle() -> Vector3:
	var nodMuzzle: Node3D = nodGun.get_marker("Muzzle")
	return nodMuzzle.global_position if nodMuzzle != null else nodGun.global_position


func _process(fltDelta: float) -> void:
	_fltKick *= exp(-14.0 * fltDelta)
	nodHand.transform = _trnHand.translated(Vector3.BACK * _fltKick * resGun.fltRecoil)
	nodFlash.visible = _fltFlashLeft > 0.0
	nodFlash.global_position = get_muzzle()
	_fltFlashLeft -= fltDelta
