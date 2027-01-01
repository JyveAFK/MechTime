class_name MechStats
extends Resource
## How one kind of mech moves. Tune it in the inspector, also while the game runs. Fuel is counted in tanks: 1 = full.

@export_group("On foot")
@export var fltWalkSpeed: float = 7.0
@export var fltJogSpeed: float = 14.0
## How fast it gets up to speed and stops, in metres per second, each second. Lower feels heavier.
@export var fltGrip: float = 26.0
## The steepest ground it can walk on, in degrees.
@export var fltSteepest: float = 45.0
@export var fltEyeHeight: float = 8.0

@export_group("Armour")
@export var fltArmour: float = 100.0
## Coming down faster than this, in metres per second, squashes the insects within fltStompSize metres.
@export var fltStompSpeed: float = 6.0
@export var fltStompSize: float = 7.0
@export var fltStompDamage: float = 60.0

@export_group("Jetpack")
## The speed it leaves the ground with when the jetpack is pressed. A tap is a hop.
@export var fltHopSpeed: float = 13.0
## The fastest it goes up, in metres per second.
@export var fltRiseSpeed: float = 25.0
## How hard it pushes up, in metres per second, each second. Gravity takes fltGravity of it.
@export var fltPush: float = 45.0
## The same while it is still falling, so that a fall can be caught.
@export var fltCatchPush: float = 75.0
@export var fltGravity: float = 20.0
## The fastest it flies along the ground.
@export var fltFlySpeed: float = 40.0
## How fast it changes its way in the air, in metres per second, each second: with the jetpack on, and without.
@export var fltFlyGrip: float = 30.0
@export var fltFallGrip: float = 7.0

@export_group("Dash")
@export var fltDashSpeed: float = 38.0
@export var fltDashTime: float = 0.3
## Seconds from the start of one dash to the next.
@export var fltDashWait: float = 0.8
## How fast it gets up to dash speed, in metres per second, each second.
@export var fltDashGrip: float = 250.0

@export_group("Dive")
## A dash in the air while looking down is a dive, at this many metres per second, to the place under the crosshair. 0 = no dives.
@export var fltDiveSpeed: float = 65.0
## Looking down at least this many degrees.
@export var fltDiveAngle: float = 12.0
## The part of its speed along the ground that it keeps when it lands.
@export_range(0.0, 1.0) var fltDiveKeep: float = 0.2

@export_group("Fuel")
## Seconds of flight in a full tank.
@export var fltFlightTime: float = 6.0
## Seconds on the ground that fill an empty tank.
@export var fltRefillTime: float = 25.0
@export_range(0.0, 1.0) var fltHopFuel: float = 0.1
@export_range(0.0, 1.0) var fltDashFuel: float = 0.1
## What each insect killed with a fist or by landing on it gives back, so that going in pays for getting out. 0 = nothing.
@export_range(0.0, 1.0) var fltCrushFuel: float = 0.15

@export_group("Energy")
## Seconds that fill an empty bar, and seconds after its last use before that starts.
@export var fltEnergyTime: float = 5.0
@export var fltEnergyWait: float = 1.0
## Once it has run dry, the guns wait until this much is back.
@export_range(0.0, 1.0) var fltEnergyBack: float = 0.2

@export_group("Aim")
## About how many seconds the guns are behind the crosshair, and the most degrees they fall behind.
@export var fltAimLag: float = 0.09
@export var fltAimBehind: float = 14.0

@export_group("Punch")
@export var fltPunchDamage: float = 60.0
## A powered punch does this many times the damage.
@export var fltPunchPower: float = 2.0
## The part of a full energy bar that it takes.
@export_range(0.0, 1.0) var fltPunchEnergy: float = 0.33
## How far from the pilot's eyes a fist gets.
@export var fltPunchReach: float = 12.0
@export var fltFistSize: float = 1.4
## Hold the button this many seconds for a powered punch.
@export var fltPunchHold: float = 0.35
## Seconds the arm draws back at least, flies, sticks where it hits, and takes to come back.
@export var fltPunchDraw: float = 0.1
@export var fltPunchTime: float = 0.24
@export var fltPunchStuck: float = 0.09
@export var fltPunchBack: float = 0.45
