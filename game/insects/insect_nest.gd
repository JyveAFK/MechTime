class_name InsectNest
extends StaticBody3D
## A nest: keeps a few insects round it as guards, and sends out more for as long as something attacks. Destroy it to stop them. It works
## only while there is prey within reach, so nests further off cost nothing.

@export var nodSwarm: Swarm
@export var nodArmour: Armour
@export var nodShape: CollisionShape3D
## The model, and what is left of it once it is destroyed.
@export var nodWhole: Node3D
@export var nodRuin: Node3D
@export var nodSmoke: GPUParticles3D
## Drawn over it for a moment when it is hit.
@export var matFlash: Material

@export_group("Insects")
## How many are round it when nothing is going on, and at most in a fight.
@export var intGuards: int = 6
@export var intMost: int = 16
## Seconds between two that come out in a fight.
@export var fltEach: float = 1.8
## Metres. The guards come out when prey is this near.
@export var fltWake: float = 380.0
## Metres. It fights when prey is this near, and for a while after it was hit from further away.
@export var fltAlarm: float = 150.0
## Metres from its middle to its edge.
@export var fltRadius: float = 5.5

var bolStanding: bool = true
var _fltWait: float = 0.0
var _fltAngry: float = 0.0 # Seconds.
var _fltFlash: float = 0.0


func _ready() -> void:
	nodArmour.hurt.connect(_on_hurt)
	nodArmour.broke.connect(_on_broke)
	nodSwarm.add_nest(self)
	start()


func start() -> void:
	nodArmour.mend()
	_fltWait = 0.0
	_fltAngry = 0.0
	_stand(true)


## One moment. Called by the Swarm.
func step(fltDelta: float) -> void:
	_fltWait -= fltDelta
	_fltAngry -= fltDelta
	if not bolStanding or _fltWait > 0.0:
		return
	_fltWait = 0.3
	var nodPrey: PhysicsBody3D = nodSwarm.find_prey(global_position, fltWake)
	if nodPrey == null:
		return
	var bolFight: bool = _fltAngry > 0.0 or nodPrey.global_position.distance_to(global_position) < fltAlarm
	var intHere: int = nodSwarm.get_count_of(global_position)
	if intHere >= (intMost if bolFight else intGuards):
		return
	var vc2Place: Vector2 = Vector2(global_position.x, global_position.z) + Vector2.from_angle(randf() * TAU) * (fltRadius + 2.0)
	nodSwarm.send(vc2Place, global_position, nodPrey if bolFight else null)
	if bolFight and intHere >= intGuards:
		_fltWait = fltEach


func _process(fltDelta: float) -> void:
	if _fltFlash > 0.0:
		_fltFlash -= fltDelta
		if _fltFlash <= 0.0:
			_cover(null)
	nodSmoke.emitting = nodArmour.fltLeft < nodArmour.fltMost * 0.5 and nodSwarm.nodBattle.nodEffects.bolOn


func _on_hurt(_objHit: Hit) -> void:
	_fltFlash = 0.06
	_cover(matFlash)
	_fltAngry = 15.0
	var nodPrey: PhysicsBody3D = nodSwarm.find_prey(global_position, fltWake)
	if nodPrey != null:
		nodSwarm.rouse(global_position, nodPrey)


func _on_broke(_objHit: Hit) -> void:
	_stand(false)
	nodSwarm.nodBattle.nodEffects.show_blast(global_position + Vector3.UP * 4.0)
	nodSwarm.nodBattle.nodEffects.show_splat(global_position + Vector3.UP * 5.0)


func _stand(bolUp: bool) -> void:
	bolStanding = bolUp
	nodWhole.visible = bolUp
	nodRuin.visible = not bolUp
	nodShape.set_deferred("disabled", not bolUp)


func _cover(matOver: Material) -> void:
	for nodPart: Node in nodWhole.find_children("*", "GeometryInstance3D", true, false):
		(nodPart as GeometryInstance3D).material_overlay = matOver
