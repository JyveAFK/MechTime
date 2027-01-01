class_name MissionPlan
extends Resource
## One mission: what the pilot reads, where to go, and how hard it gets. Tune it in the inspector.

@export var strTitle: String = ""
@export_multiline var strBriefing: String = ""
## The dashboard's line on the way out, on the way back.
@export var strOrderOut: String = ""
@export var strOrderBack: String = ""

@export_group("Places")
## Names of the valley's pads.
@export var strDrop: String = "drop"
@export var strGoal: String = "goal"
@export var strExtraction: String = "extraction"
## Metres above the drop at which the carrier lets go.
@export var fltDropHeight: float = 220.0
## Flying over a pad higher than this doesn't count as being there.
@export var fltThereHeight: float = 12.0

@export_group("The way back")
## Once the goal is reached, this many insects at a time come out of the ground ahead.
@export var intGroup: int = 5
## Seconds to the first group, and from one to the next.
@export var fltGroupFirst: float = 4.0
@export var fltGroupEach: float = 14.0
## No new group while more than this many are alive.
@export var intGroupMost: int = 16
## The least and most metres from the mech at which they come out.
@export var fltGroupNear: float = 70.0
@export var fltGroupFar: float = 110.0

@export_group("Extraction")
## Scrap paid for getting it done, on top of what was collected.
@export var intReward: int = 40
## Seconds from reaching the extraction pad until the carrier is there.
@export var fltCarrierTime: float = 18.0
## Metres above the pad at which it waits, and how fast it pulls the mech up.
@export var fltCarrierHeight: float = 40.0
@export var fltLiftSpeed: float = 11.0

@export_group("Losing the mech")
@export var fltEjectTime: float = 4.5
## Metres that the pilot is thrown up.
@export var fltEjectHeight: float = 55.0
