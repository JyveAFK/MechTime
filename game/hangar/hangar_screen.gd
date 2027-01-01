class_name HangarScreen
extends Node3D
## The hangar's page on the cockpit's screen: a list with names, what there is now and prices, and what the chosen one does.

@export var lblNames: Label3D
@export var lblStates: Label3D
@export var lblPrices: Label3D
@export var lblText: Label3D
## Lies behind the chosen row.
@export var nodBar: Node3D
## Metres from one row to the next. Has to fit the labels' font and line spacing.
@export var fltRowHeight: float = 0.0315


func show_rows(nodHangar: Hangar) -> void:
	var strNameArray: PackedStringArray = []
	var strStateArray: PackedStringArray = []
	var strPriceArray: PackedStringArray = []
	for intRow: int in nodHangar.get_row_count():
		var strRowArray: PackedStringArray = nodHangar.get_row(intRow)
		strNameArray.append(strRowArray[0])
		strStateArray.append(strRowArray[1])
		strPriceArray.append(strRowArray[2])
	MissionScreen.write(lblNames, "\n".join(strNameArray))
	MissionScreen.write(lblStates, "\n".join(strStateArray))
	MissionScreen.write(lblPrices, "\n".join(strPriceArray))
	MissionScreen.write(lblText, nodHangar.get_text())
	nodBar.position.y = lblNames.position.y - (float(nodHangar.intRow) + 0.5) * fltRowHeight
