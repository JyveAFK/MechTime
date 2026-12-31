class_name BattleEffects
extends Node3D
## Sparks, dust, fire, smoke and goo where something is hit or blows up. The particles are the children in battle.tscn; a few copies of each
## are made at the start and used in turn. The flash of light stays when the rest is switched off.

@export var nodSparks: GPUParticles3D
@export var nodDust: GPUParticles3D
## On top of the sparks, for a fist with energy in it.
@export var nodPower: GPUParticles3D
@export var nodFire: GPUParticles3D
@export var nodSmoke: GPUParticles3D
## What insects are full of.
@export var nodGoo: GPUParticles3D
@export var nodFlash: OmniLight3D
## How many of each can be seen at once.
@export var intCopies: int = 6
@export var bolOn: bool = true

const _FLT_FLASH_TIME: float = 0.18

var _dicCopies: Dictionary[GPUParticles3D, Array] = {}
var _dicNext: Dictionary[GPUParticles3D, int] = {}
var _fltFlash: float = 0.0
var _fltFlashLeft: float = 0.0


func _ready() -> void:
	for nodKind: GPUParticles3D in [nodSparks, nodDust, nodPower, nodFire, nodSmoke, nodGoo]:
		_dicCopies[nodKind] = [nodKind]
		_dicNext[nodKind] = 0
		for intCopy: int in intCopies - 1:
			var nodCopy: GPUParticles3D = nodKind.duplicate() as GPUParticles3D
			add_child(nodCopy)
			_dicCopies[nodKind].append(nodCopy)


func _process(fltDelta: float) -> void:
	_fltFlashLeft = maxf(_fltFlashLeft - fltDelta, 0.0)
	nodFlash.light_energy = _fltFlash * _fltFlashLeft / _FLT_FLASH_TIME
	nodFlash.visible = _fltFlashLeft > 0.0


func show_hit(objHit: Hit) -> void:
	var fltSize: float = 1.0 if objHit.bolFist else 0.45
	if objHit.nodBody == null:
		_burst(nodDust, objHit.vc3Place, objHit.vc3Normal, fltSize)
	elif Armour.of(objHit.nodBody) != null and Armour.of(objHit.nodBody).bolFlesh:
		_burst(nodGoo, objHit.vc3Place, objHit.vc3Normal, fltSize * 0.6)
	else:
		_burst(nodSparks, objHit.vc3Place, objHit.vc3Normal, fltSize)
	if objHit.bolPowered:
		_burst(nodPower, objHit.vc3Place, objHit.vc3Normal, 1.0)
		_flash(objHit.vc3Place + objHit.vc3Normal * 2.0, Color(0.45, 0.75, 1.0), 12.0)


func show_blast(vc3Place: Vector3) -> void:
	_burst(nodFire, vc3Place, Vector3.UP, 1.0)
	_burst(nodSmoke, vc3Place, Vector3.UP, 1.0)
	_burst(nodSparks, vc3Place, Vector3.UP, 1.0)
	_flash(vc3Place + Vector3.UP * 2.0, Color(1.0, 0.6, 0.25), 16.0)


## An insect bursts.
func show_splat(vc3Place: Vector3) -> void:
	_burst(nodGoo, vc3Place, Vector3.UP, 1.0)


## Something comes out of the ground.
func show_dig(vc3Place: Vector3) -> void:
	_burst(nodDust, vc3Place, Vector3.UP, 1.0)


## fltPart = how many of its particles, 0 to 1.
func _burst(nodKind: GPUParticles3D, vc3Place: Vector3, vc3Way: Vector3, fltPart: float) -> void:
	if not bolOn:
		return
	var nodNext: GPUParticles3D = _dicCopies[nodKind][_dicNext[nodKind]]
	_dicNext[nodKind] = (_dicNext[nodKind] + 1) % intCopies
	nodNext.look_at_from_position(vc3Place, vc3Place + vc3Way, Vector3.RIGHT if absf(vc3Way.y) > 0.9 else Vector3.UP)
	nodNext.amount_ratio = fltPart
	nodNext.restart()


func _flash(vc3Place: Vector3, colLight: Color, fltEnergy: float) -> void:
	nodFlash.global_position = vc3Place
	nodFlash.light_color = colLight
	_fltFlash = fltEnergy
	_fltFlashLeft = _FLT_FLASH_TIME
