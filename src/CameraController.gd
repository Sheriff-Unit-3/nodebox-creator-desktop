extends Camera3D

var sensitivity := 0.3
var yaw := -135.0
var pitch := -25.0
var zoom := 5.0
var origin := Vector3(0.5, 0.0, 0.5)

var orbiting := false
var last_mouse_pos := Vector2()
var viewport_focused := false

var orbit_left := false
var orbit_right := false
var orbit_up := false
var orbit_down := false
var zoom_in := false
var zoom_out := false

func _ready() -> void:
	current = true
	camera_recalc()
	set_process(false)

func _process(_delta: float) -> void:
	if not (zoom_in or zoom_out or orbit_left or orbit_right or orbit_up or orbit_down):
		set_process(false)
		return
	if zoom_in:
		zoom = max(zoom - 0.15, 1.0)
	if zoom_out:
		zoom = min(zoom + 0.15, 20.0)
	if orbit_left:
		yaw = fmod(yaw - 2.0, 360.0)
	if orbit_right:
		yaw = fmod(yaw + 2.0, 360.0)
	if orbit_up:
		pitch = clamp(pitch - 2.0, -89.9, 89.9)
	if orbit_down:
		pitch = clamp(pitch + 2.0, -89.9, 89.9)
	camera_recalc()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			if event.pressed:
				orbiting = true
				last_mouse_pos = event.position
			else:
				orbiting = false
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = clamp(zoom - 0.5, 1.0, 20.0)
			camera_recalc()
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = clamp(zoom + 0.5, 1.0, 20.0)
			camera_recalc()
			get_viewport().set_input_as_handled()

	if event is InputEventMouseMotion and orbiting:
		var delta = event.position - last_mouse_pos
		yaw = fmod(yaw - delta.x * sensitivity, 360.0)
		pitch = clamp(pitch - delta.y * sensitivity, -89.9, 89.9)
		camera_recalc()
		last_mouse_pos = event.position
		get_viewport().set_input_as_handled()

	if event is InputEventKey:
		if not viewport_focused or event.echo:
			return
		if event.pressed:
			set_process(true)
		match event.keycode:
			KEY_EQUAL, KEY_KP_ADD:
				zoom_in = event.pressed
				get_viewport().set_input_as_handled()
			KEY_MINUS, KEY_KP_SUBTRACT:
				zoom_out = event.pressed
				get_viewport().set_input_as_handled()
			KEY_A, KEY_LEFT:
				orbit_left = event.pressed
				get_viewport().set_input_as_handled()
			KEY_D, KEY_RIGHT:
				orbit_right = event.pressed
				get_viewport().set_input_as_handled()
			KEY_W, KEY_UP:
				orbit_up = event.pressed
				get_viewport().set_input_as_handled()
			KEY_S, KEY_DOWN:
				orbit_down = event.pressed
				get_viewport().set_input_as_handled()

func camera_recalc() -> void:
	zoom = clamp(zoom, 1.0, 20.0)
	var hdist := zoom * cos(deg_to_rad(pitch))
	var vdist := zoom * sin(deg_to_rad(pitch))

	var x := origin.x - hdist * sin(deg_to_rad(yaw))
	var z := origin.z - hdist * cos(deg_to_rad(yaw))
	var y := origin.y - vdist

	position = Vector3(x, y, z)
	look_at(origin)

func focus_viewport() -> void:
	viewport_focused = true
	orbit_left = Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	orbit_right = Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	orbit_up = Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	orbit_down = Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	zoom_in = Input.is_key_pressed(KEY_EQUAL) or Input.is_key_pressed(KEY_KP_ADD)
	zoom_out = Input.is_key_pressed(KEY_MINUS) or Input.is_key_pressed(KEY_KP_SUBTRACT)
	if orbit_left or orbit_right or orbit_up or orbit_down or zoom_in or zoom_out:
		set_process(true)

func blur_viewport() -> void:
	viewport_focused = false
	orbit_left = false
	orbit_right = false
	orbit_up = false
	orbit_down = false
	zoom_in = false
	zoom_out = false
