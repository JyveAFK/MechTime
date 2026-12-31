class_name Hit
extends RefCounted
## One thing hitting another: where, how hard, and what. Made by the Battle, which also deals it out.

var vc3Place: Vector3 = Vector3.ZERO
## Which way the surface faces there.
var vc3Normal: Vector3 = Vector3.UP
## Which way it was going, 1 long.
var vc3Way: Vector3 = Vector3.ZERO
## What was hit. Null = the ground.
var nodBody: PhysicsBody3D = null
var fltDamage: float = 0.0
## A fist rather than a shot, and whether it had energy in it.
var bolFist: bool = false
var bolPowered: bool = false


func _init(vc3At: Vector3, vc3Facing: Vector3, nodHit: PhysicsBody3D = null) -> void:
	vc3Place = vc3At
	vc3Normal = vc3Facing
	nodBody = nodHit
