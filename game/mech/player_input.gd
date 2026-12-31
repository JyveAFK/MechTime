class_name PlayerInput
extends Node
## Turns what the player presses into orders for the mech. The keys and buttons are actions in Project Settings > Input Map,
## for mouse and keyboard and for gamepad at once; only the mouse's movement is read here.

@export var nodMech: Mech
## Radians for each pixel the mouse moves.
@export var fltMouseTurn: float = 0.0025
## Radians per second with the stick all the way over.
@export var fltStickTurn: float = 2.6
@export var bolInvertLook: bool = false

## Whether the player steers. Off while the valley loads.
var bolPlaying: bool = false:
	set(bolValue):
		bolPlaying = bolValue
		nodMech.objOrders.let_go()


func _unhandled_input(evtInput: InputEvent) -> void:
	if not bolPlaying:
		return
	if evtInput is InputEventMouseButton and evtInput.is_pressed() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif evtInput.is_action_pressed("ui_cancel") and evtInput is InputEventKey:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif evtInput is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look((evtInput as InputEventMouseMotion).screen_relative * fltMouseTurn)
	elif evtInput.is_action_pressed("dash"):
		nodMech.objOrders.bolDash = true


func _process(fltDelta: float) -> void:
	if not bolPlaying:
		return
	var vc2Look: Vector2 = Input.get_vector("look_left", "look_right", "look_up", "look_down")
	_look(vc2Look * vc2Look.length() * fltStickTurn * fltDelta) # Squared, so that small moves aim finely.
	var vc2Move: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if Input.is_action_pressed("walk"):
		vc2Move *= nodMech.resStats.fltWalkSpeed / nodMech.resStats.fltJogSpeed
	nodMech.objOrders.vc2Move = vc2Move
	nodMech.objOrders.bolJet = Input.is_action_pressed("jetpack")


func _look(vc2By: Vector2) -> void:
	if bolInvertLook:
		vc2By.y = -vc2By.y
	nodMech.objOrders.turn(vc2By)
