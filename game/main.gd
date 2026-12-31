extends Node3D
## The main scene: loads the valley, marks its pads, and puts the mech down at the drop. Shows how far the loading is, and after
## that the frame rate and the keys. Keys: 1 to 6 switch the graphics effects, Tab goes to the next pad,
## F3 hides the text.

@export var nodTerrain: NoiseTerrain
@export var nodMech: Mech
@export var nodInput: PlayerInput
@export var nodCockpit: Cockpit
@export var nodSwitches: GraphicsSwitches
## Holds what stands on the extraction pad. Moved there once the ground's height is known.
@export var nodExtraction: Node3D
## Things to shoot and punch, placed from the drop pad with -Z along the valley. Put on the ground once its height is known.
@export var nodTargets: Node3D
@export var lblInfo: Label
## One is put on every pad: see pad_marker.gd.
@export var scnMarker: PackedScene

## The land within this many metres has to be finished before the loading text goes.
const FLT_READY_RADIUS: float = 500.0

var bolReady: bool = false
var _resValley: ValleySettings
var _intDone: int = 0
var _intTotal: int = 0
var _intPad: int = 0
var _intNextPad: int = 0 # The one the compass points at.


func _ready() -> void:
	_resValley = nodTerrain.settings as ValleySettings
	nodTerrain.stage_started.connect(_on_stage_started)
	nodTerrain.progress.connect(_on_progress)
	_show_loading()


func _process(_fltDelta: float) -> void:
	if bolReady:
		_show_info()
		var resNext: ValleyPad = _resValley.resPadArray[_intNextPad]
		if Vector2(nodMech.position.x, nodMech.position.z).distance_to(resNext.vc2Place) < resNext.fltRadius:
			_point_compass((_intNextPad + 1) % _resValley.resPadArray.size())
	elif nodTerrain.start_stage == 3 and nodTerrain.is_ready_around(FLT_READY_RADIUS):
		bolReady = true
		go_to_pad(0, true)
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
	elif evtKey.physical_keycode == KEY_TAB and bolReady:
		go_to_pad((_intPad + 1) % _resValley.resPadArray.size(), true)


## Puts the mech on a pad, looking along the valley. bolPlay = the player steers it.
func go_to_pad(intPad: int, bolPlay: bool) -> void:
	_intPad = intPad
	var vc2Place: Vector2 = _resValley.resPadArray[intPad].vc2Place
	# Look towards the route's point a few further on than the nearest one.
	var vc2RouteArray: PackedVector2Array = _resValley.vc2RouteArray
	var intNearest: int = 0
	for intPoint: int in vc2RouteArray.size():
		if vc2RouteArray[intPoint].distance_to(vc2Place) < vc2RouteArray[intNearest].distance_to(vc2Place):
			intNearest = intPoint
	nodMech.start(vc2Place, vc2RouteArray[mini(intNearest + 3, vc2RouteArray.size() - 1)] - vc2Place, bolPlay)
	nodInput.bolPlaying = bolPlay
	_point_compass((intPad + 1) % _resValley.resPadArray.size())


func _point_compass(intPad: int) -> void:
	_intNextPad = intPad
	nodCockpit.strPlace = _resValley.resPadArray[intPad].strName
	nodCockpit.vc3Place = _on_ground(_resValley.resPadArray[intPad].vc2Place)


func _on_stage_started(intStep: int, _intSteps: int, _strTitle: String) -> void:
	if intStep == 3: # The noise is ready, so the ground's height is known, and land is built round the mech.
		for resPad: ValleyPad in _resValley.resPadArray:
			var nodMarker: PadMarker = scnMarker.instantiate() as PadMarker
			nodMarker.strName = resPad.strName
			nodMarker.position = _on_ground(resPad.vc2Place)
			add_child(nodMarker)
		nodExtraction.position = _on_ground(_resValley.get_pad("extraction").vc2Place)
		go_to_pad(0, false)
		_place_targets()
	_show_loading()


func _place_targets() -> void:
	nodTargets.position = nodMech.position
	nodTargets.rotation.y = nodMech.objOrders.fltYaw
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
	var intKey: int = 1
	for strSwitch: String in GraphicsSwitches.DIC_SWITCHES:
		strText += "%d: %s %s   " % [intKey, GraphicsSwitches.DIC_SWITCHES[strSwitch], "on" if nodSwitches.get(strSwitch) else "off"]
		intKey += 1
	strText += "\nWASD and mouse, Ctrl: walk, Space: jetpack (tap to hop), Shift: dash\nMouse buttons: guns, Q and E: punch (hold for power), Tab: next pad, F3: hide this, Esc: free the mouse"
	strText += "\nGamepad: sticks, A: jetpack, B: dash, triggers: guns, shoulder buttons: punch (hold for power)"
	lblInfo.text = strText
