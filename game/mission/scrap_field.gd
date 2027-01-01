class_name ScrapField
extends Node3D
## The small scrap that lies about: heaps placed by hand, and what insects and nests leave behind. It flies to the mech when that comes
## near, and is counted. All pieces are made at the start and used again.

signal collected

@export var nodMech: Mech
@export var nodGround: Ground
@export var scnScrap: PackedScene
## Holds the heaps: only their x and z count.
@export var nodHeaps: Node3D
## The most pieces at once. When there are more, the oldest that an insect or nest left goes.
@export var intMost: int = 180
@export var intHeapPieces: int = 7
@export var intNestPieces: int = 12
## What an insect leaves on top of its own piece when it is crushed rather than shot.
@export var intCrushPieces: int = 2
## Metres from the middle of the mech at which pieces come to it.
@export var fltReach: float = 17.0
## How fast they come, in metres per second, each second.
@export var fltPull: float = 90.0
## Pieces further away than this aren't drawn.
@export var fltSeen: float = 400.0

class Piece:
	var nodLook: Node3D
	var bolUsed: bool = false
	var bolOfHeap: bool = false
	var bolPulled: bool = false
	var fltSpeed: float = 0.0

## Pieces collected.
var intCount: int = 0
var _objPieceArray: Array[Piece] = []
var _intNext: int = 0
var _intStep: int = 0


func _ready() -> void:
	for intPiece: int in intMost:
		var objPiece: Piece = Piece.new()
		objPiece.nodLook = scnScrap.instantiate() as Node3D
		objPiece.nodLook.visible = false
		add_child(objPiece.nodLook)
		_objPieceArray.append(objPiece)


## Nothing collected, and only the heaps. The ground's height has to be known.
func restart() -> void:
	intCount = 0
	_intNext = 0
	for objPiece: Piece in _objPieceArray:
		_clear(objPiece)
	for nodHeap: Node3D in nodHeaps.get_children():
		_scatter(nodHeap.global_position, intHeapPieces, true)


## Leaves this many pieces on the ground round here.
func drop(vc3Place: Vector3, intPieces: int) -> void:
	_scatter(vc3Place, intPieces, false)


func get_lying_count() -> int:
	return _objPieceArray.filter(func(objPiece: Piece) -> bool: return objPiece.bolUsed).size()


func _scatter(vc3Place: Vector3, intPieces: int, bolOfHeap: bool) -> void:
	for intPiece: int in intPieces:
		var objPiece: Piece = _find_free()
		if objPiece == null:
			return
		# Each a little further out than the last, all the way round.
		var vc2Off: Vector2 = Vector2.from_angle(float(intPiece) * 2.4 + randf() * 0.5) * 1.6 * sqrt(float(intPiece))
		var fltX: float = vc3Place.x + vc2Off.x
		var fltZ: float = vc3Place.z + vc2Off.y
		_clear(objPiece)
		objPiece.bolUsed = true
		objPiece.bolOfHeap = bolOfHeap
		objPiece.nodLook.position = Vector3(fltX, nodGround.get_height(fltX, fltZ), fltZ)
		objPiece.nodLook.rotation.y = randf() * TAU


func _find_free() -> Piece:
	for bolTakeOld: bool in [false, true]:
		for intTry: int in _objPieceArray.size():
			var objPiece: Piece = _objPieceArray[_intNext]
			_intNext = (_intNext + 1) % _objPieceArray.size()
			if not objPiece.bolUsed or (bolTakeOld and not objPiece.bolOfHeap):
				return objPiece
	return null


func _clear(objPiece: Piece) -> void:
	objPiece.bolUsed = false
	objPiece.bolPulled = false
	objPiece.fltSpeed = 0.0
	objPiece.nodLook.visible = false


func _physics_process(fltDelta: float) -> void:
	if nodMech.objMover == null:
		return
	_intStep += 1
	var bolMayTake: bool = not nodMech.bolHeld and nodMech.nodArmour.fltLeft > 0.0
	var vc3Middle: Vector3 = nodMech.objMover.vc3Position + Vector3.UP * 4.0
	for intPiece: int in _objPieceArray.size():
		var objPiece: Piece = _objPieceArray[intPiece]
		if not objPiece.bolUsed:
			continue
		if objPiece.bolPulled:
			objPiece.fltSpeed += fltPull * fltDelta
			# Always faster than the mech, so that it can't outrun them.
			var fltWay: float = (objPiece.fltSpeed + nodMech.objMover.vc3Velocity.length()) * fltDelta
			objPiece.nodLook.position = objPiece.nodLook.position.move_toward(vc3Middle, fltWay)
			if objPiece.nodLook.position.distance_squared_to(vc3Middle) < 9.0:
				_clear(objPiece)
				intCount += 1
				collected.emit()
		elif (_intStep + intPiece) % 4 == 0:
			var fltAway: float = objPiece.nodLook.position.distance_to(vc3Middle)
			objPiece.nodLook.visible = fltAway < fltSeen
			objPiece.bolPulled = bolMayTake and fltAway < fltReach
