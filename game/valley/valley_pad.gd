class_name ValleyPad
extends Resource
## One flat, bare place in the valley, such as the goal. Its height is that of the land at its middle.

## What the game calls it: "drop", "goal" or "extraction" for now.
@export var strName: String = ""
## The middle: world x and z in metres.
@export var vc2Place: Vector2 = Vector2.ZERO
## Metres from the middle that are dead level.
@export_range(5.0, 200.0, 1.0, "or_greater") var fltRadius: float = 30.0
## Metres past that over which it runs into the land around it.
@export_range(1.0, 200.0, 1.0, "or_greater") var fltBlend: float = 25.0
## Raises the pad (or lowers it, below 0), in metres.
@export_range(-20.0, 20.0, 0.1, "or_greater", "or_less") var fltLift: float = 0.0
