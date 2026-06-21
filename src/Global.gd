extends Node

var resolution := 16
var cubes := {
	"fixed": [],
	"connected_fixed": [],
	"connected_connect_top": [],
	"connected_connect_bottom": [],
	"connected_connect_front": [],
	"connected_connect_back": [],
	"connected_connect_left": [],
	"connected_connect_right": [],
	"connected_disconnected_top": [],
	"connected_disconnected_bottom": [],
	"connected_disconnected_front": [],
	"connected_disconnected_back": [],
	"connected_disconnected_left": [],
	"connected_disconnected_right": [],
	"connected_disconnected": [],
	"connected_disconnected_sides": [],
	"wallmounted_wall_top": [],
	"wallmounted_wall_bottom": [],
	"wallmounted_wall_side": []
}
var face_materials: Array[StandardMaterial3D] = []
var _cube_counter := 0
var current_nodebox_type := "fixed"

# BoxMesh surface index: 0=right(+X), 1=left(-X), 2=top(+Y), 3=bottom(-Y), 4=front(-Z), 5=back(+Z)
const FACE_COLORS := {
	"right": Color("#ff0000"),
	"left": Color("#00ffff"),
	"top": Color("#00ff00"),
	"bottom": Color("#ff00ff"),
	# Three.js convention: front=+Z, back=-Z. Godot convention: front=-Z, back=+Z.
	# Swap hex values so -Z face = yellow (matches web) and +Z face = blue (matches web).
	"front": Color("#ffff00"),
	"back": Color("#0000ff")
}
const SURFACE_ORDER := ["right", "left", "top", "bottom", "front", "back"]

# ---- Theme Colors ----
const BG_PRIMARY := Color("#198eff")
const BG_DIVIDER := Color("#0066ff")
const BG_SURFACE := Color("#009cff")
const BG_SURFACE_LIGHT := Color("#00b7ff")
const BG_TOGGLE := Color("#00a5ff")
const BG_TOGGLE_HOVER := Color("#00bfff")
const BG_TOGGLE_PRESSED := Color("#0090d0")

const BORDER_ACCENT := Color("#0081ff")
const BORDER_INPUT := Color.BLACK

const BTN_PRIMARY := Color("#198eff")
const BTN_PRIMARY_HOVER := Color("#1fa0ff")
const BTN_PRIMARY_PRESSED := Color("#0070cc")

const BTN_WHITE_BG := Color.WHITE
const BTN_WHITE_HOVER := Color("#cccccc")
const BTN_WHITE_PRESSED := Color("#b3b3b3")

const BTN_DANGER := Color("#bc0000")
const BTN_DANGER_HOVER := Color("#ff0000")
const BTN_DANGER_PRESSED := Color("#e00000")

const TEXT_PRIMARY := Color.WHITE
const TEXT_SECONDARY := Color(1, 1, 1, 0.8)
const TEXT_DARK := Color.BLACK

const INPUT_BG := Color.WHITE

const SUCCESS := Color("#28a745")
const SUCCESS_BORDER := Color("#1e7e34")

const DIALOG_BG := Color("#198eff")
const DIALOG_TEXT := Color.WHITE
const DIALOG_SEPARATION := 16

const HINT_BG := Color(0.2, 0.2, 0.2, 0.85)

func _ready() -> void:
	_initialize_face_materials()
	_load_translations()

func _load_translations() -> void:
	for locale in ["en", "es", "de", "fr"]:
		var path: String = "res://locale/translations." + locale + ".translation"
		var trans: Translation = load(path)
		if trans:
			TranslationServer.add_translation(trans)

func _initialize_face_materials() -> void:
	for side in SURFACE_ORDER:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.albedo_color = FACE_COLORS[side]
		face_materials.append(mat)

func create_cube() -> Dictionary:
	_cube_counter += 1
	return {
		"name": "Cube " + str(_cube_counter),
		"position": Vector3(0, 0, 0),
		"extents": Vector3(1, 1, 1),
		"mesh_instance": null,
		"section": "fixed"
	}
