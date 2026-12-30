extends Node3D
## The main scene for now: a fuel drum on the ground in front of a still camera, to show that the terrain and your
## own models work. It puts the drum and camera on the ground, and shows how far the loading is.

@export var nodTerrain: NoiseTerrain
## Holds the drum and the camera. Moved up or down to the ground, once its height is known.
@export var nodStand: Node3D
@export var lblLoading: Label

## The land within this many metres has to be finished before the loading text goes.
const FLT_READY_RADIUS: float = 400.0

var _intDone: int = 0
var _intTotal: int = 0


func _ready() -> void:
	nodTerrain.stage_started.connect(_on_stage_started)
	nodTerrain.progress.connect(_on_progress)
	_show_loading()


func _process(_fltDelta: float) -> void:
	if nodTerrain.start_stage == 3 and nodTerrain.is_ready_around(FLT_READY_RADIUS):
		lblLoading.hide()
		set_process(false)
		print("[MechTime] ready after %.1f s" % (float(Time.get_ticks_msec()) / 1000.0))


func _on_stage_started(intStep: int, _intSteps: int, _strTitle: String) -> void:
	if intStep == 3: # The noise is ready, so the ground's height is known.
		nodStand.position.y = nodTerrain.get_height(nodStand.position.x, nodStand.position.z)
	_show_loading()


func _on_progress(intDone: int, intTotal: int) -> void:
	_intDone = intDone
	_intTotal = intTotal
	_show_loading()


func _show_loading() -> void:
	var strText: String = "Loading %d/3: %s" % [maxi(nodTerrain.start_stage, 1), nodTerrain.start_stage_title]
	if _intTotal > 0:
		strText += ", %d of %d pieces of land" % [_intDone, _intTotal]
	lblLoading.text = strText
