class_name MissionScreen
extends Node3D
## The mission in the cockpit: a screen that folds down from the roof with a title, a text and a map, and a line on the dashboard that is always
## there. In the carrier it also has the hangar's page. It shows what it is given; Mission decides what that is.

## The screen, turning on its upper edge.
@export var nodFold: Node3D
@export var nodMap: MissionMap
@export var nodHangarPage: HangarScreen
@export var lblTitle: Label3D
@export var lblText: Label3D
@export var lblFoot: Label3D
@export var lblLine: Label3D
@export var lblScrap: Label3D
## Seconds it takes to fold down or up.
@export var fltFoldTime: float = 0.25

var bolOpen: bool = false
var _fltOpen: float = 0.0
var _basDown: Basis


func _ready() -> void:
	_basDown = nodFold.basis
	nodFold.visible = false


func _process(fltDelta: float) -> void:
	_fltOpen = move_toward(_fltOpen, 1.0 if bolOpen else 0.0, fltDelta / fltFoldTime)
	nodFold.visible = _fltOpen > 0.0
	nodFold.basis = _basDown * Basis(Vector3.RIGHT, (1.0 - smoothstep(0.0, 1.0, _fltOpen)) * PI * 0.5)


func show_page(strTitle: String, strText: String, strFoot: String) -> void:
	_turn_to(false)
	write(lblTitle, strTitle)
	write(lblText, strText)
	write(lblFoot, strFoot)


func show_hangar(nodHangar: Hangar, strTitle: String, strFoot: String) -> void:
	_turn_to(true)
	write(lblTitle, strTitle)
	write(lblFoot, strFoot)
	nodHangarPage.show_rows(nodHangar)


func _turn_to(bolHangar: bool) -> void:
	nodHangarPage.visible = bolHangar
	nodMap.visible = not bolHangar
	lblText.visible = not bolHangar


func show_line(strText: String, intScrap: int) -> void:
	write(lblLine, strText)
	write(lblScrap, "SCRAP %d" % intScrap)


## A label is drawn anew for every text it is given, so it only gets new ones.
static func write(lblAny: Label3D, strText: String) -> void:
	if lblAny.text != strText:
		lblAny.text = strText
