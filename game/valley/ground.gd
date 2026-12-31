class_name Ground
extends Node
## Answers every question the game has about the ground: how high it is, how steep, and where a line meets it. There are no
## physics shapes for the ground, so use this and not a physics ray. Mechs, insects and shots all share it.
##
## It gives the ground as it is drawn near the player: flat triangles between points 2.7 m apart, not the smooth curve that
## NoiseTerrain.get_height() works out. On cliffs those two can be metres apart. Past about 400 m from the camera the land
## is drawn more coarsely, so there it can still differ from the picture.
##
## Main thread only. Works once the terrain's settings are prepared (its start-up stage 2). It takes scene positions as world
## positions, so the terrain's shift_distance has to be 0.

@export var nodTerrain: NoiseTerrain

# Heights of points, kept so that each is worked out once: 256 x 256 points, about 680 m across. A point further off takes
# over the place of one that is a whole number of those away.
const _INT_KEPT: int = 256
const _INT_NONE: int = -0x7FFFFFFF

var _resSettings: NoiseTerrainSettings
var _fltSpacing: float = 0.0 # Metres between the points of the ground; 0 = not known yet.
var _bolTurns: bool = false # Whether squares may be split along their other diagonal.
var _intKeptXArray: PackedInt32Array = PackedInt32Array()
var _intKeptZArray: PackedInt32Array = PackedInt32Array()
var _fltKeptArray: PackedFloat32Array = PackedFloat32Array()


## Height of the ground here.
func get_height(fltX: float, fltZ: float) -> float:
	if _fltSpacing == 0.0:
		_start()
	var fltU: float = fltX / _fltSpacing
	var fltW: float = fltZ / _fltSpacing
	var intX: int = floori(fltU)
	var intZ: int = floori(fltW)
	return _in_square(_corners(intX, intZ), fltU - float(intX), fltW - float(intZ))


## How the ground slopes here, measured across fltReach metres to each side: which way is up along x and z, and as its length how many
## metres it climbs for each metre (1 = 45 degrees). A wider reach overlooks small bumps.
func get_slope(fltX: float, fltZ: float, fltReach: float = 1.5) -> Vector2:
	return Vector2(get_height(fltX + fltReach, fltZ) - get_height(fltX - fltReach, fltZ),
			get_height(fltX, fltZ + fltReach) - get_height(fltX, fltZ - fltReach)) / (2.0 * fltReach)


## Which way the ground faces here, for tilting something that stands on it.
func get_normal(fltX: float, fltZ: float, fltReach: float = 1.5) -> Vector3:
	var vc2Slope: Vector2 = get_slope(fltX, fltZ, fltReach)
	return Vector3(-vc2Slope.x, 1.0, -vc2Slope.y).normalized()


## Where the line between two places first meets the ground, or Vector3.INF if it doesn't. A line that starts below
## the ground meets it at once. It never skips a ridge, however thin: it goes from triangle to triangle.
func find_hit(vc3From: Vector3, vc3To: Vector3) -> Vector3:
	if _fltSpacing == 0.0:
		_start()
	var vc2From: Vector2 = Vector2(vc3From.x, vc3From.z) / _fltSpacing
	var vc2Along: Vector2 = Vector2(vc3To.x, vc3To.z) / _fltSpacing - vc2From
	var intX: int = floori(vc2From.x)
	var intZ: int = floori(vc2From.y)
	if vc3From.y <= get_height(vc3From.x, vc3From.z):
		return vc3From
	var intStepX: int = 1 if vc2Along.x > 0.0 else -1
	var intStepZ: int = 1 if vc2Along.y > 0.0 else -1
	# How far along the line (0 to 1) the next square starts along x and z, and how much further each one after that.
	var fltNextX: float = INF
	var fltNextZ: float = INF
	var fltEachX: float = INF
	var fltEachZ: float = INF
	if vc2Along.x != 0.0:
		fltEachX = absf(1.0 / vc2Along.x)
		fltNextX = (float(intX + maxi(intStepX, 0)) - vc2From.x) / vc2Along.x
	if vc2Along.y != 0.0:
		fltEachZ = absf(1.0 / vc2Along.y)
		fltNextZ = (float(intZ + maxi(intStepZ, 0)) - vc2From.y) / vc2Along.y
	var fltAt: float = 0.0
	while fltAt < 1.0:
		var fltEnd: float = minf(minf(fltNextX, fltNextZ), 1.0)
		var vc4Corners: Vector4 = _corners(intX, intZ)
		var fltHighest: float = maxf(maxf(vc4Corners.x, vc4Corners.y), maxf(vc4Corners.z, vc4Corners.w))
		if minf(lerpf(vc3From.y, vc3To.y, fltAt), lerpf(vc3From.y, vc3To.y, fltEnd)) <= fltHighest:
			var fltHit: float = _hit_in_square(vc4Corners, vc2From - Vector2(float(intX), float(intZ)), vc2Along, vc3From.y, vc3To.y - vc3From.y, fltAt, fltEnd)
			if fltHit <= 1.0:
				return vc3From.lerp(vc3To, fltHit)
		fltAt = fltEnd
		if fltNextX < fltNextZ:
			intX += intStepX
			fltNextX += fltEachX
		else:
			intZ += intStepZ
			fltNextZ += fltEachZ
	return Vector3.INF


## Whether nothing but air lies between two places, as far as the ground goes.
func is_clear(vc3From: Vector3, vc3To: Vector3) -> bool:
	return find_hit(vc3From, vc3To) == Vector3.INF


## Metres between the points that the ground is drawn with.
func get_spacing() -> float:
	if _fltSpacing == 0.0:
		_start()
	return _fltSpacing


func _start() -> void:
	_resSettings = nodTerrain.settings
	_fltSpacing = _resSettings.cell_size / float(1 << nodTerrain.max_lod) / float(nodTerrain.cell_resolution)
	_bolTurns = _resSettings.has_cliffs()
	_intKeptXArray.resize(_INT_KEPT * _INT_KEPT)
	_intKeptXArray.fill(_INT_NONE)
	_intKeptZArray.resize(_INT_KEPT * _INT_KEPT)
	_fltKeptArray.resize(_INT_KEPT * _INT_KEPT)


## Height of one of the points that the ground is drawn with.
func _point(intX: int, intZ: int) -> float:
	var intAt: int = (intZ & (_INT_KEPT - 1)) * _INT_KEPT + (intX & (_INT_KEPT - 1))
	if _intKeptXArray[intAt] != intX or _intKeptZArray[intAt] != intZ:
		_intKeptXArray[intAt] = intX
		_intKeptZArray[intAt] = intZ
		_fltKeptArray[intAt] = _resSettings.height(float(intX) * _fltSpacing, float(intZ) * _fltSpacing)
	return _fltKeptArray[intAt]


## Heights of a square's corners: first, one along x, one along z, one along both.
func _corners(intX: int, intZ: int) -> Vector4:
	return Vector4(_point(intX, intZ), _point(intX + 1, intZ), _point(intX, intZ + 1), _point(intX + 1, intZ + 1))


## Whether this square is split from its first corner to its last. The same rule as NoiseTerrain._turned().
func _is_turned(vc4Corners: Vector4) -> bool:
	return _bolTurns and absf(vc4Corners.x - vc4Corners.w) < absf(vc4Corners.y - vc4Corners.z)


## Height inside a square, 0 to 1 along x and z, on whichever of its two triangles that is.
func _in_square(vc4Corners: Vector4, fltU: float, fltW: float) -> float:
	if _is_turned(vc4Corners):
		if fltU > fltW:
			return vc4Corners.x + (vc4Corners.y - vc4Corners.x) * fltU + (vc4Corners.w - vc4Corners.y) * fltW
		return vc4Corners.x + (vc4Corners.w - vc4Corners.z) * fltU + (vc4Corners.z - vc4Corners.x) * fltW
	if fltU + fltW <= 1.0:
		return vc4Corners.x + (vc4Corners.y - vc4Corners.x) * fltU + (vc4Corners.z - vc4Corners.x) * fltW
	return vc4Corners.w + (vc4Corners.z - vc4Corners.w) * (1.0 - fltU) + (vc4Corners.y - vc4Corners.w) * (1.0 - fltW)


## How far along the line it goes under the ground between fltAt and fltEnd, which lie in this square. INF = it doesn't.
## vc2From is where the line starts, seen from the square's first corner, in squares.
func _hit_in_square(vc4Corners: Vector4, vc2From: Vector2, vc2Along: Vector2, fltY: float, fltRise: float, fltAt: float, fltEnd: float) -> float:
	# The ground is flat on each side of the diagonal, so it is enough to compare heights at both ends and there.
	var fltCross: float = -1.0
	if _is_turned(vc4Corners):
		if vc2Along.x != vc2Along.y:
			fltCross = (vc2From.y - vc2From.x) / (vc2Along.x - vc2Along.y)
	elif vc2Along.x + vc2Along.y != 0.0:
		fltCross = (1.0 - vc2From.x - vc2From.y) / (vc2Along.x + vc2Along.y)
	var fltBefore: float = fltAt
	var fltGapBefore: float = _gap(vc4Corners, vc2From + vc2Along * fltAt, fltY + fltRise * fltAt)
	if fltGapBefore <= 0.0:
		return fltAt
	for fltNext: float in ([fltCross, fltEnd] if fltCross > fltAt and fltCross < fltEnd else [fltEnd]):
		var fltGap: float = _gap(vc4Corners, vc2From + vc2Along * fltNext, fltY + fltRise * fltNext)
		if fltGap <= 0.0:
			return lerpf(fltBefore, fltNext, fltGapBefore / (fltGapBefore - fltGap))
		fltBefore = fltNext
		fltGapBefore = fltGap
	return INF


func _gap(vc4Corners: Vector4, vc2At: Vector2, fltY: float) -> float:
	return fltY - _in_square(vc4Corners, clampf(vc2At.x, 0.0, 1.0), clampf(vc2At.y, 0.0, 1.0))
