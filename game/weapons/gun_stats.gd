class_name GunStats
extends Resource
## One kind of gun. Tune it in the inspector, also while the game runs.

## What it looks like: a ModelSlot whose barrel points to -Z, with a Marker3D called "Muzzle" at its end.
@export var scnModel: PackedScene
@export var fltDamage: float = 8.0
## Shots a second.
@export var fltRate: float = 5.0
## Metres per second.
@export var fltShotSpeed: float = 420.0
## Metres a shot flies.
@export var fltRange: float = 500.0
## The part of a full energy bar that one shot takes.
@export_range(0.0, 1.0) var fltEnergy: float = 0.015
## Degrees that a shot can stray.
@export var fltStray: float = 0.25
## Metres the gun jumps back with each shot.
@export var fltRecoil: float = 0.55
