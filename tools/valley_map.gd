extends SceneTree
## Draws the valley from above to user://valley_map.png, for finding places in it: shaded land with height lines every 50 m,
## a grid every 500 m (thicker at 0), the route in yellow and the pads in red. Also prints the pads and the route's length.
## godot --headless --path . -s tools/valley_map.gd
## Add "-- --middle=x:z", "--size=6000" (metres) or "--settings=res://path.tres" for another part or another valley.

const INT_PIXELS: int = 1000


func _init() -> void:
	_run()


func _run() -> void:
	var strPath: String = "res://game/valley/valley_one.tres"
	var fltSize: float = 6000.0
	var vc2Middle: Vector2 = Vector2.INF
	for strArgument: String in OS.get_cmdline_user_args():
		var strValue: String = strArgument.get_slice("=", 1)
		if strArgument.begins_with("--middle="):
			vc2Middle = Vector2(strValue.get_slice(":", 0).to_float(), strValue.get_slice(":", 1).to_float())
		elif strArgument.begins_with("--size="):
			fltSize = strValue.to_float()
		elif strArgument.begins_with("--settings="):
			strPath = strValue
	var resValley: ValleySettings = load(strPath) as ValleySettings
	await resValley.prepare()
	var vc2RouteArray: PackedVector2Array = resValley.vc2RouteArray
	if vc2Middle == Vector2.INF:
		vc2Middle = Vector2.ZERO
		for vc2Point: Vector2 in vc2RouteArray:
			vc2Middle += vc2Point / float(vc2RouteArray.size())
	var fltPixel: float = fltSize / float(INT_PIXELS)
	var vc2Corner: Vector2 = vc2Middle - Vector2.ONE * fltSize * 0.5
	var imgMap: Image = Image.create(INT_PIXELS, INT_PIXELS, false, Image.FORMAT_RGB8)
	var fltAboveArray: PackedFloat32Array = PackedFloat32Array()
	fltAboveArray.resize(INT_PIXELS)
	for intY: int in INT_PIXELS:
		if intY % 200 == 0:
			print("[valley_map] drawing, %d%%" % floori(100.0 * float(intY) / float(INT_PIXELS)))
		var fltBefore: float = 0.0
		for intX: int in INT_PIXELS:
			var vc2At: Vector2 = vc2Corner + Vector2(float(intX), float(intY)) * fltPixel
			var fltHeight: float = resValley.height(vc2At.x, vc2At.y)
			var fltSlope: float = (fltHeight - fltBefore + fltHeight - fltAboveArray[intX]) / fltPixel
			var colLand: Color = Color(0.25, 0.2, 0.15).lerp(Color(1.0, 0.9, 0.7), clampf(fltHeight / 700.0, 0.0, 1.0))
			if resValley.moisture(vc2At.x, vc2At.y) > 0.46:
				colLand = colLand.lerp(Color(0.2, 0.5, 0.2), 0.5)
			colLand = colLand * clampf(0.8 + fltSlope * 0.3, 0.2, 1.4)
			if fltHeight < resValley.sea_level:
				colLand = Color(0.2, 0.3, 0.6)
			elif floorf(fltHeight / 50.0) != floorf(fltAboveArray[intX] / 50.0) or floorf(fltHeight / 50.0) != floorf(fltBefore / 50.0):
				colLand = colLand.darkened(0.35)
			for fltLine: float in [vc2At.x, vc2At.y]:
				if absf(fltLine) < fltPixel * 1.5 or fposmod(fltLine, 500.0) < fltPixel:
					colLand = colLand.lerp(Color.CYAN, 0.35)
			imgMap.set_pixel(intX, intY, colLand)
			fltBefore = fltHeight
			fltAboveArray[intX] = fltHeight
	var fltLength: float = 0.0
	for intPoint: int in vc2RouteArray.size():
		if intPoint > 0:
			fltLength += vc2RouteArray[intPoint].distance_to(vc2RouteArray[intPoint - 1])
			for intStep: int in 40:
				var vc2On: Vector2 = vc2RouteArray[intPoint - 1].lerp(vc2RouteArray[intPoint], float(intStep) / 40.0)
				_dot(imgMap, (vc2On - vc2Corner) / fltPixel, 1, Color.YELLOW)
	print("[valley_map] route: %d points, %.0f m" % [vc2RouteArray.size(), fltLength])
	for resPad: ValleyPad in resValley.resPadArray:
		_dot(imgMap, (resPad.vc2Place - vc2Corner) / fltPixel, maxi(roundi(resPad.fltRadius / fltPixel), 2), Color.RED)
		print("[valley_map] pad %s at %s, %.1f m high" % [resPad.strName, resPad.vc2Place, resValley.height(resPad.vc2Place.x, resPad.vc2Place.y)])
	imgMap.save_png("user://valley_map.png")
	print("[valley_map] saved %s: %.0f m across, middle %s" % [ProjectSettings.globalize_path("user://valley_map.png"), fltSize, vc2Middle])
	quit()


func _dot(imgMap: Image, vc2At: Vector2, intReach: int, colDot: Color) -> void:
	imgMap.fill_rect(Rect2i(Vector2i(vc2At) - Vector2i.ONE * intReach, Vector2i.ONE * (intReach * 2 + 1)), colDot)
