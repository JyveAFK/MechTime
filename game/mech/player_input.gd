class_name PlayerInput
extends Node
## Turns what the player presses into orders for the mech. The keys and buttons are actions in Project Settings > Input Map,
## for mouse and keyboard and for gamepad at once; only the mouse's movement is read here.

## The mission's buttons. They work while the player steers or looks round.
signal screen_asked
signal use_asked
signal launch_asked
## Up, down, left or right in the hangar: y = 1 is down. Only while the player doesn't steer.
signal menu_asked(vc2Way: Vector2i)

@export var nodMech: Mech
## Radians for each pixel the mouse moves.
@export var fltMouseTurn: float = 0.0025
## Radians per second with the stick all the way over.
@export var fltStickTurn: float = 2.6
@export var bolInvertLook: bool = false
## The gamepad shakes with shots, punches and hits.
@export var bolRumble: bool = true

## Whether the player steers. Off while the valley loads.
var bolPlaying: bool = false:
	set(bolValue):
		bolPlaying = bolValue
		nodMech.objOrders.let_go()
## The player can look round and press the mission's buttons, also when not steering: in the carrier, and thrown out of the mech.
var bolLooking: bool = false

var _bolClickSpent: bool = false # The click that caught the mouse doesn't also fire.
var _intPad: int = -1 # The gamepad in use, or -1 for mouse and keyboard.


func _ready() -> void:
	nodMech.nodArms.fired.connect(func(_bolLeft: bool) -> void: _rumble(0.35, 0.15, 0.07))
	nodMech.nodArms.fist_landed.connect(func(_bolLeft: bool, bolPowered: bool) -> void: _rumble(1.0, 1.0 if bolPowered else 0.6, 0.3 if bolPowered else 0.18))

	nodMech.nodArmour.hurt.connect(func(_objHit: Hit) -> void: _rumble(0.6, 0.5, 0.15))


func _input(evtInput: InputEvent) -> void:
	if evtInput is InputEventJoypadButton or (evtInput is InputEventJoypadMotion and absf((evtInput as InputEventJoypadMotion).axis_value) > 0.3):
		_intPad = evtInput.device
	elif evtInput is InputEventKey or evtInput is InputEventMouseButton:
		_intPad = -1


func _unhandled_input(evtInput: InputEvent) -> void:
	if not bolPlaying and not bolLooking:
		return
	if evtInput is InputEventMouseButton and evtInput.is_pressed() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_bolClickSpent = true
	elif evtInput.is_action_pressed("ui_cancel") and evtInput is InputEventKey:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif evtInput is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look((evtInput as InputEventMouseMotion).screen_relative * fltMouseTurn)
	elif evtInput.is_action_pressed("screen"):
		screen_asked.emit()
	elif evtInput.is_action_pressed("use"):
		use_asked.emit()
	elif not bolPlaying:
		if evtInput.is_action_pressed("jetpack"):
			launch_asked.emit()
	elif evtInput.is_action_pressed("dash"):
		nodMech.objOrders.bolDash = true
	elif evtInput.is_action_pressed("punch_left"):
		nodMech.objOrders.bolPunchLeft = true
	elif evtInput.is_action_pressed("punch_right"):
		nodMech.objOrders.bolPunchRight = true


func _process(fltDelta: float) -> void:
	if not bolPlaying and not bolLooking:
		return
	var vc2Look: Vector2 = Input.get_vector("look_left", "look_right", "look_up", "look_down")
	_look(vc2Look * vc2Look.length() * fltStickTurn * fltDelta) # Squared, so that small moves aim finely.
	if not bolPlaying:
		var vc2Way: Vector2i = Vector2i(int(Input.is_action_just_pressed("menu_right")) - int(Input.is_action_just_pressed("menu_left")),
				int(Input.is_action_just_pressed("menu_down")) - int(Input.is_action_just_pressed("menu_up")))
		if vc2Way != Vector2i.ZERO:
			menu_asked.emit(vc2Way)
		return
	var vc2Move: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if Input.is_action_pressed("walk"):
		vc2Move *= nodMech.resStats.fltWalkSpeed / nodMech.resStats.fltJogSpeed
	nodMech.objOrders.vc2Move = vc2Move
	nodMech.objOrders.bolJet = Input.is_action_pressed("jetpack")
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		_bolClickSpent = false
	nodMech.objOrders.bolFireLeft = Input.is_action_pressed("fire_left") and not _bolClickSpent
	nodMech.objOrders.bolFireRight = Input.is_action_pressed("fire_right") and not _bolClickSpent
	nodMech.objOrders.bolHoldLeft = Input.is_action_pressed("punch_left")
	nodMech.objOrders.bolHoldRight = Input.is_action_pressed("punch_right")


func _rumble(fltWeak: float, fltStrong: float, fltTime: float) -> void:
	if bolRumble and _intPad >= 0:
		Input.start_joy_vibration(_intPad, fltWeak, fltStrong, fltTime)


func _look(vc2By: Vector2) -> void:
	if bolInvertLook:
		vc2By.y = -vc2By.y
	nodMech.objOrders.turn(vc2By)
