class_name ValleySettings
extends NoiseTerrainSettings
## The recipe for the campaign's valley: NoisyTerrain's land from a fixed seed, plus gentle bumps, and flat pads
## without trees at listed places. Everything about the valley's shape is in the resource (valley_one.tres).

@export_group("Valley")
## The flat places. Move one in the inspector and the land follows at the next start.
@export var resPadArray: Array[ValleyPad] = []
## Points along the middle of the valley floor, from one end to the other. The land doesn't use them: they are for whatever has to
## find its way through the valley.
@export var vc2RouteArray: PackedVector2Array = PackedVector2Array()
## Metres the ground goes up and down, so that the canyon floor is not a table top. 0 = off.
@export_range(0.0, 20.0, 0.1) var fltBumpHeight: float = 3.0
## Metres from one bump to the next.
@export_range(20.0, 500.0, 1.0) var fltBumpSize: float = 110.0

const _INT_PAD_VALUES: int = 5

var _nseBump: FastNoiseLite = FastNoiseLite.new()
# The pads as plain numbers, five each, as threads read them: x, z, height, radius, blend.
var _fltPadArray: PackedFloat32Array = PackedFloat32Array()


func prepare() -> void:
	_setup(_nseBump, 20, 1.0 / fltBumpSize, 2, FastNoiseLite.FRACTAL_FBM)
	_fltPadArray = PackedFloat32Array()
	await super.prepare()
	var fltNewArray: PackedFloat32Array = PackedFloat32Array()
	for resPad: ValleyPad in resPadArray:
		if resPad == null:
			continue
		var fltHeight: float = height(resPad.vc2Place.x, resPad.vc2Place.y) + resPad.fltLift
		fltNewArray.append_array([resPad.vc2Place.x, resPad.vc2Place.y, fltHeight, resPad.fltRadius, maxf(resPad.fltBlend, 0.1)])
	_fltPadArray = fltNewArray


func height(x: float, z: float) -> float:
	var fltHeight: float = super.height(x, z)
	if fltBumpHeight > 0.0:
		fltHeight += _nseBump.get_noise_2d(x, z) * fltBumpHeight * smoothstep(sea_level + 2.0, sea_level + 6.0, fltHeight)
	for intAt: int in range(0, _fltPadArray.size(), _INT_PAD_VALUES):
		var fltPart: float = _pad_part(intAt, x, z)
		if fltPart > 0.0:
			fltHeight = lerpf(fltHeight, _fltPadArray[intAt + 2], fltPart)
	return fltHeight


## No trees on the pads, or close to them.
func tree_moisture(x: float, z: float) -> float:
	var fltMoisture: float = moisture(x, z)
	for intAt: int in range(0, _fltPadArray.size(), _INT_PAD_VALUES):
		fltMoisture *= 1.0 - _pad_part(intAt, x, z)
	return fltMoisture


## The pad with this name, or null.
func get_pad(strName: String) -> ValleyPad:
	for resPad: ValleyPad in resPadArray:
		if resPad != null and resPad.strName == strName:
			return resPad
	return null


## The point along the route to head for, some 400 m on, to get from one place to another through the valley. Close by, that other place itself.
func get_next_point(vc2From: Vector2, vc2To: Vector2) -> Vector2:
	var intFrom: int = _nearest_point(vc2From)
	var intTo: int = _nearest_point(vc2To)
	if absi(intTo - intFrom) <= 2:
		return vc2To
	return vc2RouteArray[intFrom + 2 * signi(intTo - intFrom)]


## Metres from one place to another by the route.
func get_way_length(vc2From: Vector2, vc2To: Vector2) -> float:
	var intAt: int = _nearest_point(vc2From)
	var intTo: int = _nearest_point(vc2To)
	var intStep: int = signi(intTo - intAt)
	if absi(intTo - intAt) <= 2:
		return vc2From.distance_to(vc2To)
	intAt += intStep
	var fltLength: float = vc2From.distance_to(vc2RouteArray[intAt])
	while intAt != intTo:
		fltLength += vc2RouteArray[intAt].distance_to(vc2RouteArray[intAt + intStep])
		intAt += intStep
	return fltLength + vc2RouteArray[intTo].distance_to(vc2To)


## Which way the valley goes on from here, towards the last point of the route.
func get_way_on(vc2Place: Vector2) -> Vector2:
	return vc2RouteArray[mini(_nearest_point(vc2Place) + 3, vc2RouteArray.size() - 1)] - vc2Place


func _nearest_point(vc2Place: Vector2) -> int:
	var intNearest: int = 0
	for intPoint: int in vc2RouteArray.size():
		if vc2RouteArray[intPoint].distance_to(vc2Place) < vc2RouteArray[intNearest].distance_to(vc2Place):
			intNearest = intPoint
	return intNearest


## How much of a pad this place is: 1 on its level part, 0 past its edge. intAt is where the pad starts in _fltPadArray.
func _pad_part(intAt: int, x: float, z: float) -> float:
	var fltX: float = x - _fltPadArray[intAt]
	var fltZ: float = z - _fltPadArray[intAt + 1]
	var fltRadius: float = _fltPadArray[intAt + 3]
	var fltEnd: float = fltRadius + _fltPadArray[intAt + 4]
	var fltSquared: float = fltX * fltX + fltZ * fltZ
	if fltSquared >= fltEnd * fltEnd:
		return 0.0
	return smoothstep(fltEnd, fltRadius, sqrt(fltSquared))
