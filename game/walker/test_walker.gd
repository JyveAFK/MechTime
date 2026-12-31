class_name TestWalker
extends Node3D
## Stands in for the mech until stage 2: a pair of eyes 8 m up that walks, jogs, flies without fuel, and shoots at the ground to
## show where a shot lands. It only turns what the player presses into what it wants; GroundMover does the moving.
##
## WASD and mouse, Shift to jog, Space to fly, left mouse button to shoot. Gamepad: sticks, A to fly, right trigger to shoot.

@export var nodGround: Ground
@export var nodCamera: Camera3D
@export var fltWalkSpeed: float = 7.0
@export var fltJogSpeed: float = 14.0
@export var fltJetSpeed: float = 40.0
## The fastest it goes up, in metres per second.
@export var fltRiseSpeed: float = 25.0
## How hard the jetpack pushes, in metres per second, each second. Gravity takes 20 of it.
@export var fltJetPush: float = 45.0
@export var fltEyeHeight: float = 8.0
@export var fltShotRange: float = 1500.0
## Radians for each pixel the mouse moves.
@export var fltMouseTurn: float = 0.0025
## Radians per second with the stick all the way over.
@export var fltStickTurn: float = 2.5

const _INT_MOST_MARKS: int = 30
const _FLT_STICK_REST: float = 0.15 # A stick closer to its middle than this counts as let go.
const _FLT_SHOT_EACH: float = 0.12 # Seconds between shots.

var objMover: GroundMover
## Metres from the eyes to where the last shot landed, or -1 if it met no ground.
var fltShotDistance: float = -1.0

var _fltShotWait: float = 0.0
var _fltEyes: float = 0.0
var _nodMarkArray: Array[MeshInstance3D] = []
var _intNextMark: int = 0


func _ready() -> void:
	set_physics_process(false)
	set_process_unhandled_input(false)


## Puts it on the ground here, looking along vc2Look, and hands it to the player if bolPlay is on.
func start(vc2Place: Vector2, vc2Look: Vector2, bolPlay: bool) -> void:
	if objMover == null:
		objMover = GroundMover.new(nodGround)
	objMover.place(vc2Place.x, vc2Place.y)
	rotation = Vector3(0.0, atan2(-vc2Look.x, -vc2Look.y), 0.0)
	nodCamera.rotation = Vector3.ZERO
	position = objMover.vc3Position
	_fltEyes = position.y
	nodCamera.position = Vector3(0.0, fltEyeHeight, 0.0)
	reset_physics_interpolation()
	set_physics_process(bolPlay)
	set_process_unhandled_input(bolPlay)


func _unhandled_input(evtInput: InputEvent) -> void:
	if evtInput is InputEventMouseButton and evtInput.is_pressed() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		_fltShotWait = 0.3 # This click was for the window, not a shot.
	elif evtInput.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif evtInput is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_turn((evtInput as InputEventMouseMotion).screen_relative * fltMouseTurn)


func _physics_process(fltDelta: float) -> void:
	var vc2Look: Vector2 = _stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	_turn(vc2Look * vc2Look.length() * fltStickTurn * fltDelta)
	var vc2Keys: Vector2 = Vector2(_key(KEY_D) - _key(KEY_A), _key(KEY_S) - _key(KEY_W)).limit_length(1.0)
	var vc2Stick: Vector2 = _stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	var bolFly: bool = Input.is_physical_key_pressed(KEY_SPACE) or Input.is_joy_button_pressed(0, JOY_BUTTON_A)
	var fltKeySpeed: float = fltJogSpeed if Input.is_physical_key_pressed(KEY_SHIFT) else fltWalkSpeed
	var vc2Wanted: Vector2 = vc2Keys * fltKeySpeed + vc2Stick * fltJogSpeed
	if bolFly or not objMover.bolOnGround:
		vc2Wanted = (vc2Keys + vc2Stick).limit_length(1.0) * fltJetSpeed
	var fltPush: float = fltJetPush if bolFly and objMover.vc3Velocity.y < fltRiseSpeed else 0.0
	objMover.step(vc2Wanted.rotated(-rotation.y), fltPush, fltDelta)
	position = objMover.vc3Position
	# The ground is made of flat triangles; the eyes glide over their edges.
	_fltEyes = lerpf(_fltEyes, position.y, 1.0 - exp(-15.0 * fltDelta)) if objMover.bolOnGround else position.y
	nodCamera.position.y = fltEyeHeight + clampf(_fltEyes - position.y, -1.0, 1.0)
	_fltShotWait -= fltDelta
	var bolMouse: bool = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if _fltShotWait <= 0.0 and (bolMouse or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.5):
		_fltShotWait = _FLT_SHOT_EACH
		shoot()


## Shoots where it looks, and leaves a glowing ball where the ground is hit.
func shoot() -> void:
	var vc3From: Vector3 = nodCamera.global_position
	var vc3Hit: Vector3 = nodGround.find_hit(vc3From, vc3From - nodCamera.global_basis.z * fltShotRange)
	fltShotDistance = -1.0
	if vc3Hit == Vector3.INF:
		return
	fltShotDistance = vc3From.distance_to(vc3Hit)
	if _nodMarkArray.size() < _INT_MOST_MARKS:
		_nodMarkArray.append(_make_mark())
	var nodMark: MeshInstance3D = _nodMarkArray[_intNextMark % _nodMarkArray.size()] if _nodMarkArray.size() == _INT_MOST_MARKS else _nodMarkArray[-1]
	_intNextMark += 1
	nodMark.global_position = vc3Hit
	nodMark.scale = Vector3.ONE * maxf(fltShotDistance * 0.008, 0.5) # Large enough to see from afar.


func _make_mark() -> MeshInstance3D:
	var matMark: StandardMaterial3D = StandardMaterial3D.new()
	matMark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	matMark.albedo_color = Color(1.0, 0.45, 0.1)
	var mshMark: SphereMesh = SphereMesh.new()
	mshMark.radius = 0.5
	mshMark.height = 1.0
	mshMark.material = matMark
	var nodMark: MeshInstance3D = MeshInstance3D.new()
	nodMark.mesh = mshMark
	nodMark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	nodMark.top_level = true
	add_child(nodMark)
	return nodMark


## Radians to the right and down.
func _turn(vc2By: Vector2) -> void:
	rotation.y -= vc2By.x
	nodCamera.rotation.x = clampf(nodCamera.rotation.x - vc2By.y, -1.4, 1.4)


func _key(intKey: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(intKey) else 0.0


func _stick(intAxisX: JoyAxis, intAxisY: JoyAxis) -> Vector2:
	var vc2Stick: Vector2 = Vector2(Input.get_joy_axis(0, intAxisX), Input.get_joy_axis(0, intAxisY)).limit_length(1.0)
	return vc2Stick if vc2Stick.length() > _FLT_STICK_REST else Vector2.ZERO
