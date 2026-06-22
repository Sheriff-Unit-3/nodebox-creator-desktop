extends SubViewportContainer

@onready var camera: Camera3D = get_node_or_null("SubViewport/Camera3D")
var viewport_focused := false

func _ready() -> void:
	focus_entered.connect(_on_focus_entered)
	focus_exited.connect(_on_focus_exited)
	focus_neighbor_left = get_path()
	focus_neighbor_right = get_path()
	focus_neighbor_top = get_path()
	focus_neighbor_bottom = get_path()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		grab_focus()

func _on_focus_entered() -> void:
	viewport_focused = true
	if camera:
		camera.focus_viewport()

func _on_focus_exited() -> void:
	viewport_focused = false
	if camera:
		camera.blur_viewport()

func is_focused() -> bool:
	return viewport_focused
