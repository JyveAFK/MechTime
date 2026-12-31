class_name MechOrders
extends RefCounted
## What a mech is asked to do. The player's hands fill it in (PlayerInput), and later a computer opponent or another
## player over the network can. The mech decides what comes of it.

## Where to go, seen from where it looks: x = right, y = back. At most 1 long, which is as fast as it can.
var vc2Move: Vector2 = Vector2.ZERO
## Where to look, in radians: left from north, and up.
var fltYaw: float = 0.0
var fltPitch: float = 0.0
## The jetpack, for as long as it is on.
var bolJet: bool = false
## One dash. The mech turns it off again when it has seen it.
var bolDash: bool = false
## The guns, for as long as they are on.
var bolFireLeft: bool = false
var bolFireRight: bool = false
## One punch. The arms turn it off again when they have seen it.
var bolPunchLeft: bool = false
var bolPunchRight: bool = false
## Keeps that arm drawn back. The punch goes when it is let go.
var bolHoldLeft: bool = false
var bolHoldRight: bool = false


## Looks further to the right and down, in radians.
func turn(vc2By: Vector2) -> void:
	fltYaw = wrapf(fltYaw - vc2By.x, -PI, PI)
	fltPitch = clampf(fltPitch - vc2By.y, -1.4, 1.4)


func let_go() -> void:
	vc2Move = Vector2.ZERO
	bolJet = false
	bolDash = false
	bolFireLeft = false
	bolFireRight = false
	bolPunchLeft = false
	bolPunchRight = false
	bolHoldLeft = false
	bolHoldRight = false
