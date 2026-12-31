class_name InsectStats
extends Resource
## One kind of insect. Tune it in the inspector, also while the game runs.

@export var fltArmour: float = 24.0

@export_group("Moving")
## Metres per second along the ground, also up a cliff. A little faster than a mech jogs, and much slower than it flies.
@export var fltSpeed: float = 17.0
## The same while nothing is going on.
@export var fltRoamSpeed: float = 4.0
## How fast it gets up to speed and turns, in metres per second, each second.
@export var fltGrip: float = 45.0
## Metres it keeps from the others.
@export var fltApart: float = 4.5

@export_group("Hunting")
## Metres at which it notices something to attack, and at which it gives up.
@export var fltSight: float = 150.0
@export var fltForget: float = 320.0
## How far it stays from its prey while it waits for its turn.
@export var fltRing: float = 27.0
## Seconds between its attacks: the least and the most.
@export var fltWaitLeast: float = 1.0
@export var fltWaitMost: float = 3.0

@export_group("Leaping")
## It leaps from this far away, at prey whose feet are at most this high.
@export var fltLeapReach: float = 14.0
@export var fltLeapHeight: float = 8.0
## Seconds it rears up first, as a warning. The leap goes to where the prey is when that ends, so whoever moves gets away.
@export var fltWarning: float = 0.45
## Metres per second, which decides how long a leap takes.
@export var fltLeapSpeed: float = 24.0
@export var fltGravity: float = 25.0
@export var fltBite: float = 3.0
## Metres round its middle in which it bites.
@export var fltBiteSize: float = 1.5
## Seconds it lies there after a leap.
@export var fltDazed: float = 0.7
