class_name PracticeTarget
extends StaticBody3D
## Something to shoot and punch until there are enemies: rocks when it is hit, smokes when it is half gone, blows up, and stands there
## again a while later.

@export var nodBattle: Battle
@export var nodArmour: Armour
## The part that rocks. Holds the model.
@export var nodRock: Node3D
@export var nodShape: CollisionShape3D
@export var nodSmoke: GPUParticles3D
## Seconds until it is back.
@export var fltBack: float = 8.0
## How far it rocks for each point of damage.
@export var fltGive: float = 0.03
## Drawn over it for a moment when it is hit.
@export var matFlash: Material

var bolStanding: bool = true
var _vc2Tilt: Vector2 = Vector2.ZERO
var _vc2TiltSpeed: Vector2 = Vector2.ZERO
var _fltWait: float = 0.0
var _fltFlash: float = 0.0


func _ready() -> void:
	nodArmour.hurt.connect(_on_hurt)
	nodArmour.broke.connect(_on_broke)


func _process(fltDelta: float) -> void:
	fltDelta = minf(fltDelta, 0.03)
	_vc2TiltSpeed += (-_vc2Tilt * 90.0 - _vc2TiltSpeed * 5.0) * fltDelta
	_vc2Tilt = (_vc2Tilt + _vc2TiltSpeed * fltDelta).limit_length(0.5)
	nodRock.rotation = Vector3(_vc2Tilt.y, 0.0, -_vc2Tilt.x)
	if _fltFlash > 0.0:
		_fltFlash -= fltDelta
		if _fltFlash <= 0.0:
			_cover(null)
	nodSmoke.emitting = bolStanding and nodArmour.fltLeft < nodArmour.fltMost * 0.5 and nodBattle.nodEffects.bolOn


func _physics_process(fltDelta: float) -> void:
	if not bolStanding:
		_fltWait -= fltDelta
		if _fltWait <= 0.0:
			nodArmour.mend()
			_vc2Tilt = Vector2.ZERO
			_vc2TiltSpeed = Vector2.ZERO
			_stand(true)


func _on_hurt(objHit: Hit) -> void:
	var vc3Push: Vector3 = objHit.vc3Way * global_basis.orthonormalized()
	_vc2TiltSpeed += Vector2(vc3Push.x, vc3Push.z) * objHit.fltDamage * fltGive
	_fltFlash = 0.06
	_cover(matFlash)


func _on_broke(_objHit: Hit) -> void:
	_fltWait = fltBack
	_stand(false)
	nodBattle.nodEffects.show_blast(global_position + Vector3.UP * 3.0)


func _stand(bolUp: bool) -> void:
	bolStanding = bolUp
	nodRock.visible = bolUp
	nodShape.set_deferred("disabled", not bolUp)


func _cover(matOver: Material) -> void:
	for nodPart: Node in nodRock.find_children("*", "GeometryInstance3D", true, false):
		(nodPart as GeometryInstance3D).material_overlay = matOver
