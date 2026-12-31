class_name Crosshair
extends Node3D
## Where the pilot looks (a ring) and where the guns point (a dot that trails behind it). It hangs in the world, as far away as what is
## looked at, and not on the screen, so that both eyes see it in the right place in VR. Belongs under the mech's head.

@export var nodRing: MeshInstance3D
@export var nodDot: MeshInstance3D
## How big the ring is, in metres for each metre of distance.
@export var fltSize: float = 0.034
@export var colPlain: Color = Color(1.0, 0.95, 0.85, 0.85)
## On something that can be hit.
@export var colTarget: Color = Color(1.0, 0.42, 0.1, 1.0)

var _matRing: ShaderMaterial


func _ready() -> void:
	_matRing = nodRing.material_override as ShaderMaterial


## bolTarget = something to hit is in the ring, bolReach = and a fist can get there, which adds four marks to the ring.
func show_aim(fltDistance: float, vc3Guns: Vector3, bolTarget: bool, bolReach: bool) -> void:
	_put(nodRing, Vector3.FORWARD * maxf(fltDistance, 2.0))
	_put(nodDot, to_local(vc3Guns))
	_matRing.set_shader_parameter("colLine", colTarget if bolTarget else colPlain)
	_matRing.set_shader_parameter("bolMarks", bolTarget and bolReach)


func _put(nodMark: MeshInstance3D, vc3Place: Vector3) -> void:
	nodMark.position = vc3Place
	nodMark.scale = Vector3.ONE * vc3Place.length() * fltSize
