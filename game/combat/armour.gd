class_name Armour
extends Node
## How much something can take. Put it under a physics body, and the Battle finds it there when that body is hit.

signal hurt(objHit: Hit)
## It has nothing left. Sent once, after the last hurt.
signal broke(objHit: Hit)

@export var fltMost: float = 100.0
## It splashes when it is hit, rather than sparks.
@export var bolFlesh: bool = false

var fltLeft: float = 0.0
## Nothing hurts it.
var bolSafe: bool = false


func _ready() -> void:
	mend()


## The armour of a body, or null if it can't be damaged.
static func of(nodBody: Node) -> Armour:
	if nodBody != null:
		for nodChild: Node in nodBody.get_children():
			if nodChild is Armour:
				return nodChild as Armour
	return null


func mend() -> void:
	fltLeft = fltMost


## Only the Battle calls this, so that all damage goes through one place.
func take(objHit: Hit) -> void:
	if fltLeft <= 0.0 or bolSafe:
		return
	fltLeft = maxf(fltLeft - objHit.fltDamage, 0.0)
	hurt.emit(objHit)
	if fltLeft == 0.0:
		broke.emit(objHit)
