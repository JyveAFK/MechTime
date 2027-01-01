extends Node3D
## The main scene: loads the valley, puts everything on its ground, and starts the Mission. Shows how far the loading is, and after
## that the frame rate and the keys. Keys for trying things out: 1 to 7 switch the graphics effects, F3 hides the text, F4 sends all
## insects at once, F5 goes to the next pad.

@export var nodTerrain: NoiseTerrain
@export var nodMech: Mech
@export var nodMission: Mission
@export var nodCockpit: Cockpit
@export var nodSwitches: GraphicsSwitches
## Holds what stands on the extraction pad. Moved there once the ground's height is known.
@export var nodExtraction: Node3D
## The same for the goal pad.
@export var nodGoal: Node3D
## Things to shoot and punch, placed from the drop pad with -Z along the valley. Put on the ground once its height is known.
@export var nodTargets: Node3D
@export var nodSwarm: Swarm
## The insect nests, where they are to stand in the valley. Put on the ground once its height is known.
@export var nodNests: Node3D
@export var lblInfo: Label
## One is put on every pad: see pad_marker.gd.
@export var scnMarker: PackedScene

## Where the campaign is kept between games. "" = nowhere: for the tools, so that they never touch the player's own.
@export var strSaveFile: String = "user://campaign.cfg"

## The land within this many metres has to be finished before the loading text goes.
const FLT_READY_RADIUS: float = 500.0

var bolReady: bool = false
var _resValley: ValleySettings
var _intDone: int = 0
var _intTotal: int = 0
var _intPad: int = 0


func _ready() -> void:
	_resValley = nodTerrain.settings as ValleySettings
	nodMission.nodHangar.open(strSaveFile)
	nodTerrain.stage_started.connect(_on_stage_started)
	nodTerrain.progress.connect(_on_progress)
	_show_loading()


func _process(_fltDelta: float) -> void:
	if bolReady:
		if nodMission.intStage == Mission.Stage.WAIT: # A new start can be far from the land that is there.
			nodMission.bolLandReady = nodTerrain.is_ready_around(FLT_READY_RADIUS)
		_show_info()
	elif nodTerrain.start_stage == 3 and nodTerrain.is_ready_around(FLT_READY_RADIUS):
		bolReady = true
		nodMission.bolLandReady = true
		nodSwarm.nodPreyArray.append(nodMech.nodArmour.get_parent() as PhysicsBody3D)
		nodSwarm.bolRunning = true
		print("[MechTime] ready after %.1f s" % (float(Time.get_ticks_msec()) / 1000.0))


func _unhandled_key_input(evtInput: InputEvent) -> void:
	var evtKey: InputEventKey = evtInput as InputEventKey
	if evtKey == null or not evtKey.pressed or evtKey.echo:
		return
	var strSwitchArray: Array[String] = GraphicsSwitches.DIC_SWITCHES.keys()
	var intSwitch: int = evtKey.physical_keycode - KEY_1
	if intSwitch >= 0 and intSwitch < strSwitchArray.size():
		nodSwitches.set(strSwitchArray[intSwitch], not nodSwitches.get(strSwitchArray[intSwitch]))
	elif evtKey.physical_keycode == KEY_F3:
		lblInfo.visible = not lblInfo.visible
	elif evtKey.physical_keycode == KEY_F5 and nodMission.nodInput.bolPlaying:
		go_to_pad((_intPad + 1) % _resValley.resPadArray.size())
	elif evtKey.physical_keycode == KEY_F4 and bolReady:
		nodSwarm.send_all(nodMech.nodArmour.get_parent() as PhysicsBody3D)


## Puts the mech on a pad, looking along the valley, as good as new.
func go_to_pad(intPad: int) -> void:
	_intPad = intPad
	var vc2Place: Vector2 = _resValley.resPadArray[intPad].vc2Place
	nodMech.start(vc2Place, _resValley.get_way_on(vc2Place), true)


func _on_stage_started(intStep: int, _intSteps: int, _strTitle: String) -> void:
	if intStep == 3: # The noise is ready, so the ground's height is known, and land is built round the mech.
		for resPad: ValleyPad in _resValley.resPadArray:
			var nodMarker: PadMarker = scnMarker.instantiate() as PadMarker
			nodMarker.strName = resPad.strName
			nodMarker.position = _on_ground(resPad.vc2Place)
			add_child(nodMarker)
		nodExtraction.position = _on_ground(_resValley.get_pad("extraction").vc2Place)
		nodGoal.position = _on_ground(_resValley.get_pad("goal").vc2Place)
		_place_targets()
		for nodNest: Node3D in nodNests.get_children():
			nodNest.global_position = _on_ground(Vector2(nodNest.global_position.x, nodNest.global_position.z))
		nodMission.begin()
	_show_loading()


func _place_targets() -> void:
	var vc2Drop: Vector2 = _resValley.get_pad("drop").vc2Place
	var vc2Way: Vector2 = _resValley.get_way_on(vc2Drop)
	nodTargets.position = _on_ground(vc2Drop)
	nodTargets.rotation.y = atan2(-vc2Way.x, -vc2Way.y)
	for nodTarget: Node3D in nodTargets.get_children():
		nodTarget.global_position = _on_ground(Vector2(nodTarget.global_position.x, nodTarget.global_position.z))


func _on_progress(intDone: int, intTotal: int) -> void:
	_intDone = intDone
	_intTotal = intTotal
	if not bolReady:
		_show_loading()


func _on_ground(vc2Place: Vector2) -> Vector3:
	return Vector3(vc2Place.x, nodMech.nodGround.get_height(vc2Place.x, vc2Place.y), vc2Place.y)


func _show_loading() -> void:
	var strText: String = "Loading %d/3: %s" % [maxi(nodTerrain.start_stage, 1), nodTerrain.start_stage_title]
	if _intTotal > 0:
		strText += ", %d of %d pieces of land" % [_intDone, _intTotal]
	lblInfo.text = strText


func _show_info() -> void:
	var strText: String = "%.0f fps, %.1f ms\n" % [Engine.get_frames_per_second(), 1000.0 / maxf(Engine.get_frames_per_second(), 1.0)]
	strText += "%d insects, %.1f ms for them, %d killed\n" % [nodSwarm.get_alive_count(), nodSwarm.fltStepTime, nodSwarm.intKilled]
	if nodMission.intStage == Mission.Stage.WAIT and not nodMission.bolLandReady:
		strText += "Building the land at the drop, %d of %d pieces\n" % [_intDone, _intTotal]
	var intKey: int = 1
	for strSwitch: String in GraphicsSwitches.DIC_SWITCHES:
		strText += "%d: %s %s   " % [intKey, GraphicsSwitches.DIC_SWITCHES[strSwitch], "on" if nodSwitches.get(strSwitch) else "off"]
		intKey += 1
	strText += "\nWASD and mouse, Ctrl: walk, Space: jetpack (tap to hop), Shift: dash (in the air, looking down: dive)\nMouse buttons: guns, Q and E: punch (hold for power), Tab: briefing, hangar and map, R: accept or buy, WASD or arrows: choose in the hangar\nF3: hide this, F4: 40 insects at once, F5: next pad, Esc: free the mouse"
	strText += "\nGamepad: sticks, A: jetpack, B: dash or dive, triggers: guns, shoulder buttons: punch (hold for power), View: briefing, hangar and map, Y: accept or buy, stick or D-pad: choose in the hangar"
	lblInfo.text = strText
