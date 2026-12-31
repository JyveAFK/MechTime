class_name GraphicsSwitches
extends Node
## Every heavy graphics effect of the game, each with its own switch. The game plays the same with all of them off.
## They can be changed in the inspector or while the game runs. Effects of the WorldEnvironment are not here: that node is Jyve's.

@export var nodTerrain: NoiseTerrain
@export var nodSun: DirectionalLight3D
@export var nodSky: NoiseTerrainSky
@export var nodDust: MechDust
@export var nodEffects: BattleEffects
@export var nodDamage: MechDamage
@export var nodCockpitDamage: CockpitDamage
## What the detailed ground is made of.
@export var resGround: NoiseTerrainSurface

@export_group("Switches")
## Gravel, slabs and loose rock with bumps, within a few hundred metres. Costs graphics memory: see atlas_slots in resGround.
@export var bolDetailedGround: bool = true:
	set(bolValue):
		bolDetailedGround = bolValue
		_apply_ground()
## Cliffs throw their shadows right across the valley. Off = real shadows only close by.
@export var bolLongShadows: bool = true:
	set(bolValue):
		bolLongShadows = bolValue
		_apply_shadows()
## Shadows of clouds drift over the land.
@export var bolCloudShadows: bool = true:
	set(bolValue):
		bolCloudShadows = bolValue
		_apply_clouds()
## Smoother edges (4 samples a pixel). Off = none.
@export var bolSmoothEdges: bool = true:
	set(bolValue):
		bolSmoothEdges = bolValue
		_apply_edges()
## Dust from the mech's feet and jetpack.
@export var bolDust: bool = true:
	set(bolValue):
		bolDust = bolValue
		_apply_dust()
## Sparks, dust, fire and smoke from shots and punches, and from a damaged mech.
@export var bolSparks: bool = true:
	set(bolValue):
		bolSparks = bolValue
		_apply_sparks()
## Scratches and burns on the mech's arms. The cockpit's cracks are always there: they show the player how bad it is.
@export var bolMarks: bool = true:
	set(bolValue):
		bolMarks = bolValue
		_apply_marks()

@export_group("Shadows")
@export var fltLongShadows: float = 1500.0
@export var fltShortShadows: float = 250.0

## The switches by name, for a menu: property and what the player reads.
const DIC_SWITCHES: Dictionary[String, String] = {
	"bolDetailedGround": "detailed ground",
	"bolLongShadows": "long shadows",
	"bolCloudShadows": "cloud shadows",
	"bolSmoothEdges": "smooth edges",
	"bolDust": "dust",
	"bolSparks": "sparks and smoke",
	"bolMarks": "damage marks",
}


func _ready() -> void:
	_apply_ground()
	_apply_shadows()
	_apply_clouds()
	_apply_edges()
	_apply_dust()
	_apply_sparks()
	_apply_marks()


func _apply_ground() -> void:
	if not is_node_ready():
		return
	var resWanted: NoiseTerrainSurface = resGround if bolDetailedGround else null
	if nodTerrain.surface != resWanted:
		nodTerrain.set_surface(resWanted)


func _apply_shadows() -> void:
	if is_node_ready():
		nodSun.directional_shadow_max_distance = fltLongShadows if bolLongShadows else fltShortShadows


func _apply_clouds() -> void:
	if is_node_ready():
		nodSky.cloud_shadow_strength = 0.65 if bolCloudShadows else 0.0


func _apply_edges() -> void:
	if is_node_ready():
		get_viewport().msaa_3d = Viewport.MSAA_4X if bolSmoothEdges else Viewport.MSAA_DISABLED


func _apply_dust() -> void:
	if is_node_ready():
		nodDust.bolOn = bolDust


func _apply_sparks() -> void:
	if is_node_ready():
		nodEffects.bolOn = bolSparks
		nodDamage.bolOn = bolSparks
		nodCockpitDamage.bolOn = bolSparks


func _apply_marks() -> void:
	if is_node_ready():
		nodDamage.bolMarks = bolMarks
