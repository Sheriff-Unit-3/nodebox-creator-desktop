extends Node

var resolution := 16
enum NodeboxType {fixed, connected, wallmounted}
var cubes := {
	# Fixed Nodeboxes
	"fixed": [],
	# Connected Nodeboxes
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
	# Wallmounted Nodeboxes
	"wallmounted_wall_top": [],
	"wallmounted_wall_bottom": [],
	"wallmounted_wall_side": []
}
var face_materials: Array[StandardMaterial3D]
var current_nodebox_type := NodeboxType.fixed
var current_group := "fixed"

func create_cube() -> Dictionary:
	return {
		"position": Vector3(0,0,0),
		"extents": Vector3(1,1,1),
		"mesh_instance": null,
		"section": current_group
	}

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
