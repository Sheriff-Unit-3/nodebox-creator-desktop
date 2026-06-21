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
