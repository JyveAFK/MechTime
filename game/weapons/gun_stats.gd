class_name GunStats
extends Resource
## One kind of gun. Tune it in the inspector, also while the game runs.

## What the saved campaign calls it. Don't change it once it has been in a game.
@export var strId: String = ""
## For the hangar: its name, what it is good at, and its price in scrap.
@export var strName: String = ""
@export_multiline var strText: String = ""
@export var intPrice: int = 0
## What it looks like: a ModelSlot whose barrel points to -Z, with a Marker3D called "Muzzle" at its end.
@export var scnModel: PackedScene
## For each pellet.
@export var fltDamage: float = 8.0
## How many fly with every shot. Each strays on its own.
@export var intPellets: int = 1
## Everything within this many metres of where a shot lands is hurt too, less the further away it is. 0 = it doesn't blow up.
@export var fltBlast: float = 0.0
## Shots a second.
@export var fltRate: float = 5.0
## Metres per second.
@export var fltShotSpeed: float = 420.0
## Metres a shot flies.
@export var fltRange: float = 500.0
## The part of a full energy bar that one shot takes.
@export_range(0.0, 1.0) var fltEnergy: float = 0.015
## Shots it has for a whole mission. They cost no energy. 0 = it shoots with energy, for as long as there is some.
@export var intRounds: int = 0
## Degrees that a shot can stray.
@export var fltStray: float = 0.25
## Metres the gun jumps back with each shot.
@export var fltRecoil: float = 0.55
