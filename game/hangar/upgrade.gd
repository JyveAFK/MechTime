class_name Upgrade
extends Resource
## One thing that the hangar can build into the mech, in one or more steps. Tune it in the inspector.

## What the saved campaign calls it. Don't change it once it has been in a game.
@export var strId: String = ""
@export var strName: String = ""
@export_multiline var strText: String = ""
## The price of each step, in scrap. There are as many steps as prices.
@export var intPriceArray: Array[int] = []
## What every step adds to the mech's numbers: the name of a number in MechStats, and how much. Below 0 takes off.
@export var dicAdd: Dictionary[String, float] = {}
