class_name MechDust
extends Node3D
## The dust a mech kicks up: rolling out from its feet when it lands, dashes or steps, and blown aside by the jetpack near the ground.

@export var nodMech: Mech
## One burst at a time, for landings and dashes.
@export var nodBurst: GPUParticles3D
@export var nodStep: GPUParticles3D
## Keeps going for as long as the jetpack blows on the ground.
@export var nodWash: GPUParticles3D
## The jetpack stirs up dust below this many metres.
@export var fltWashHeight: float = 18.0
@export var bolOn: bool = true


func _ready() -> void:
	nodMech.landed.connect(_on_landed)
	nodMech.dashed.connect(_on_dashed)
	nodMech.stepped.connect(_on_stepped)


func _physics_process(_fltDelta: float) -> void:
	if nodMech.objMover == null:
		return
	var fltHeight: float = nodMech.get_clearance()
	nodWash.emitting = bolOn and nodMech.bolJetOn and fltHeight < fltWashHeight
	nodWash.position.y = -fltHeight
	nodWash.amount_ratio = clampf(1.0 - fltHeight / fltWashHeight, 0.1, 1.0)


func _on_landed(fltSpeed: float) -> void:
	if fltSpeed > 4.0:
		_burst(nodBurst, clampf(fltSpeed / 25.0, 0.3, 1.0))


func _on_dashed(_vc3Way: Vector3) -> void:
	if nodMech.get_clearance() < 3.0:
		_burst(nodBurst, 0.7)


func _on_stepped(bolLeft: bool) -> void:
	nodStep.position.x = -1.5 if bolLeft else 1.5
	_burst(nodStep, 1.0)


func _burst(nodParticles: GPUParticles3D, fltPart: float) -> void:
	if bolOn:
		nodParticles.amount_ratio = fltPart
		nodParticles.restart()
