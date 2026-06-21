extends Control

@export var cube_manager_path := NodePath("CubeManager")
@export var vbox_path := NodePath("HSplitContainer/Sidebar/SidebarVBox/ScrollContainer/MarginContainer/VBoxContainer")
@export var cube_container_path := NodePath("HSplitContainer/SubViewportContainer/SubViewport/CubeContainer")
@export var sub_viewport_path := NodePath("HSplitContainer/SubViewportContainer/SubViewport")

@onready var cube_manager: CubeManager = get_node(cube_manager_path)
@onready var vbox: VBoxContainer = get_node(vbox_path)
@onready var cube_container: Node3D = get_node(cube_container_path)
@onready var sub_viewport: SubViewport = get_node(sub_viewport_path)

# Web display order: top, bottom, right, left, back, front
const TILE_ORDER := ["top", "bottom", "right", "left", "back", "front"]

func _side_label(side: String) -> String:
	match side:
		"top": return tr("Top (+Y)")
		"bottom": return tr("Bottom (-Y)")
		"right": return tr("Right (+X)")
		"left": return tr("Left (-X)")
		"back": return tr("Back (+Z)")
		"front": return tr("Front (-Z)")
	return ""
# BoxMesh surface index for each side name
const SIDE_SURFACE := { "right": 0, "left": 1, "top": 2, "bottom": 3, "front": 4, "back": 5 }

var type_option: OptionButton
var group_option: OptionButton
var cube_list_container: VBoxContainer
var textures_container: VBoxContainer
var textures_toggle: Button
var export_container: VBoxContainer
var export_code: TextEdit
var import_text: TextEdit
var file_dialogs: Dictionary = {}
var texture_remove_btns: Dictionary = {}
var _sidebar_wrapper: VBoxContainer
var _lang_selector: OptionButton
var _viewport_hint_label: Label

func _ready() -> void:
	_sidebar_wrapper = get_node("HSplitContainer/Sidebar/SidebarVBox") as VBoxContainer
	var sidebar_bg := StyleBoxFlat.new()
	sidebar_bg.bg_color = Color("#198eff")
	var sidebar_panel: PanelContainer = get_node("HSplitContainer/Sidebar") as PanelContainer
	sidebar_panel.add_theme_stylebox_override("panel", sidebar_bg)

	vbox.add_theme_constant_override("separation", 6)

	var margin = get_node("HSplitContainer/Sidebar/SidebarVBox/ScrollContainer/MarginContainer") as MarginContainer
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)

	var hsplit: HSplitContainer = get_node("HSplitContainer") as HSplitContainer
	var splitter_bg := StyleBoxFlat.new()
	splitter_bg.bg_color = Color("#0066ff")
	splitter_bg.set_corner_radius_all(0)
	hsplit.add_theme_stylebox_override("separator", splitter_bg)

	var root_theme := Theme.new()
	var te_bg := StyleBoxFlat.new()
	te_bg.bg_color = Color.WHITE
	root_theme.set_color("font_color", "TextEdit", Color(0, 0, 0))
	root_theme.set_color("font_placeholder_color", "TextEdit", Color(0, 0, 0))
	root_theme.set_color("font_readonly_color", "TextEdit", Color(0, 0, 0))
	root_theme.set_stylebox("normal", "TextEdit", te_bg)
	root_theme.set_stylebox("focus", "TextEdit", te_bg)
	root_theme.set_stylebox("read_only", "TextEdit", te_bg)
	theme = root_theme

	_create_grid_and_axes()
	_build_viewport_hint()
	_build_sidebar()
	cube_manager.add_cube("fixed")
	_redraw_cube_list()

func _create_grid_and_axes() -> void:
	var grid_size := 8
	var half := grid_size / 2.0
	var grid_mi := MeshInstance3D.new()
	var mesh := ArrayMesh.new()
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()

	var grid_color := Color(0.3, 0.3, 0.3, 0.5)
	for x in range(-half, half + 1):
		vertices.append(Vector3(x, 0, -half))
		vertices.append(Vector3(x, 0, half))
		colors.append(grid_color)
		colors.append(grid_color)
	for z in range(-half, half + 1):
		vertices.append(Vector3(-half, 0, z))
		vertices.append(Vector3(half, 0, z))
		colors.append(grid_color)
		colors.append(grid_color)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh.surface_set_material(0, mat)
	grid_mi.mesh = mesh
	cube_container.add_child(grid_mi)

	var axis_colors := [Color.RED, Color.GREEN, Color.BLUE]
	var axis_length := 4.0
	var dirs := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
	for d in 3:
		var am := ArrayMesh.new()
		var av := PackedVector3Array()
		var ac := PackedColorArray()
		av.append(Vector3.ZERO)
		av.append(dirs[d] * axis_length)
		ac.append(Color.WHITE)
		ac.append(Color.WHITE)
		var arrs := []
		arrs.resize(Mesh.ARRAY_MAX)
		arrs[Mesh.ARRAY_VERTEX] = av
		arrs[Mesh.ARRAY_COLOR] = ac
		am.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrs)
		var amat := StandardMaterial3D.new()
		amat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		amat.albedo_color = axis_colors[d]
		am.surface_set_material(0, amat)
		var ami := MeshInstance3D.new()
		ami.mesh = am
		cube_container.add_child(ami)

func _build_sidebar() -> void:
	_build_cubes_section()
	vbox.add_child(_make_divider())
	_build_textures_section()
	vbox.add_child(_make_divider())
	_build_export_section()
	vbox.add_child(_make_divider())
	_build_import_section()
	_build_footer()

func _make_divider() -> ColorRect:
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 1)
	sep.color = Color("#0066ff")
	sep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return sep

func _make_label(text: String, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", Color.WHITE)
	if bold:
		l.add_theme_font_size_override("font_size", ThemeDB.fallback_font_size + 4)
	return l

func _make_white_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_color_override("font_color", Color.BLACK)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.WHITE
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.border_color = Color.BLACK
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	b.add_theme_stylebox_override("normal", sb)
	return b

func _make_red_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_color_override("font_color", Color.WHITE)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#bc0000")
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.border_color = Color.BLACK
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	b.add_theme_stylebox_override("normal", sb)
	return b

func _show_confirm(message: String, on_yes: Callable) -> void:
	var dlg := AcceptDialog.new()
	dlg.dialog_text = message
	dlg.ok_button_text = tr("Yes")
	dlg.add_cancel_button(tr("No"))
	dlg.confirmed.connect(on_yes)
	dlg.confirmed.connect(dlg.queue_free)
	dlg.canceled.connect(dlg.queue_free)
	dlg.close_requested.connect(dlg.queue_free)
	add_child(dlg)
	dlg.popup_centered()

func _make_option_btn() -> OptionButton:
	var ob := OptionButton.new()
	ob.add_theme_color_override("font_color", Color.BLACK)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.WHITE
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.border_color = Color.BLACK
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	ob.add_theme_stylebox_override("normal", sb)
	ob.add_theme_font_size_override("font_size", 12)
	return ob

func _build_cubes_section() -> void:
	var header := HBoxContainer.new()
	header.add_child(_make_label(tr("Cubes"), true))
	header.add_spacer(false)

	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 5)

	type_option = _make_option_btn()
	type_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	type_option.add_item("fixed")
	type_option.add_item("connected")
	type_option.add_item("wallmounted")
	type_option.selected = 0
	type_option.item_selected.connect(_on_type_changed)
	controls.add_child(type_option)

	group_option = _make_option_btn()
	group_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(group_option)

	var new_btn := _make_white_button(tr("New Cube"))
	new_btn.pressed.connect(_on_new_cube)
	controls.add_child(new_btn)

	vbox.add_child(header)
	vbox.add_child(controls)

	_update_group_dropdown("fixed")

	cube_list_container = VBoxContainer.new()
	vbox.add_child(cube_list_container)

func _update_group_dropdown(nodebox_type: String) -> void:
	group_option.clear()
	var groups := []
	match nodebox_type:
		"fixed":
			groups = ["fixed"]
		"connected":
			groups = ["fixed", "connect_top", "connect_bottom", "connect_front",
				"connect_back", "connect_left", "connect_right",
				"disconnected_top", "disconnected_bottom", "disconnected_front",
				"disconnected_back", "disconnected_left", "disconnected_right",
				"disconnected", "disconnected_sides"]
		"wallmounted":
			groups = ["wall_top", "wall_bottom", "wall_side"]
	for g in groups:
		group_option.add_item(g)
	group_option.selected = 0

func _on_type_changed(index: int) -> void:
	var new_type := type_option.get_item_text(index)
	if Global.current_nodebox_type == new_type:
		return
	var has_cubes := false
	for section in Global.cubes:
		if not Global.cubes[section].is_empty():
			has_cubes = true
			break
	if has_cubes:
		for i in type_option.item_count:
			if type_option.get_item_text(i) == Global.current_nodebox_type:
				type_option.selected = i
				break
		_show_confirm(tr("This will clear all existing cubes. Continue?"),
			func(): _do_type_change(new_type))
		return
	_do_type_change(new_type)

func _do_type_change(new_type: String) -> void:
	cube_manager.clear_all()
	Global.current_nodebox_type = new_type
	for idx in type_option.item_count:
		if type_option.get_item_text(idx) == new_type:
			type_option.selected = idx
			break
	_update_group_dropdown(new_type)
	if new_type == "fixed":
		cube_manager.add_cube("fixed")
	_redraw_cube_list()

func _on_new_cube() -> void:
	var section := _current_section()
	if section.begins_with("wallmounted_") and not Global.cubes[section].is_empty():
		var dlg := AcceptDialog.new()
		dlg.dialog_text = tr("Wallmounted nodeboxes can only have 1 cube per direction")
		add_child(dlg)
		dlg.popup_centered()
		return
	cube_manager.add_cube(section)
	_redraw_cube_list()

func _current_section() -> String:
	if type_option.selected < 0 or group_option.selected < 0:
		return "fixed"
	var t := type_option.get_item_text(type_option.selected)
	if t == "fixed":
		return "fixed"
	var g := group_option.get_item_text(group_option.selected)
	return t + "_" + g

func _redraw_cube_list() -> void:
	_clear_children(cube_list_container)
	var section := _current_section()
	var arr = Global.cubes.get(section, [])
	for cube in arr:
		_render_cube_entry(cube)

func _clear_children(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()

func _make_expand_toggle() -> Button:
	var b := Button.new()
	b.text = "+"
	b.custom_minimum_size = Vector2(20, 20)
	b.add_theme_color_override("font_color", Color.WHITE)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#00a5ff")
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.border_color = Color("#0081ff")
	sb.set_corner_radius_all(4)
	b.add_theme_stylebox_override("normal", sb)
	return b

func _render_cube_entry(cube: Dictionary) -> void:
	var entry := VBoxContainer.new()
	entry.add_theme_constant_override("separation", 0)

	var entry_bg := StyleBoxFlat.new()
	entry_bg.bg_color = Color("#00b7ff")
	entry.add_theme_stylebox_override("panel", entry_bg)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 5)

	var expand_btn := _make_expand_toggle()
	header.add_child(expand_btn)

	var label := Label.new()
	label.name = "CubeLabel"
	label.add_theme_color_override("font_color", Color.WHITE)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(label)

	var remove_btn := _make_red_button(tr("Remove"))
	remove_btn.add_theme_font_size_override("font_size", 12)
	header.add_child(remove_btn)

	entry.add_child(header)

	expand_btn.pressed.connect(func():
		var existing = entry.get_meta("configurator", null) as HBoxContainer
		if existing:
			existing.queue_free()
			entry.set_meta("configurator", null)
			expand_btn.text = "+"
		else:
			var config := _make_configurator(cube, label)
			entry.add_child(config)
			entry.set_meta("configurator", config)
			expand_btn.text = "-"
	)

	remove_btn.pressed.connect(func():
		cube_manager.remove_cube(cube)
		_redraw_cube_list()
	)

	cube_list_container.add_child(entry)
	_update_cube_label(label, cube)

func _update_cube_label(label: Label, cube: Dictionary) -> void:
	var p: Vector3 = cube.position
	var e: Vector3 = cube.extents
	label.text = "(" + str(snapped(p.x, 0.01)) + ", " + str(snapped(p.y, 0.01)) + ", " + str(snapped(p.z, 0.01)) + "; " + str(snapped(e.x, 0.01)) + ", " + str(snapped(e.y, 0.01)) + ", " + str(snapped(e.z, 0.01)) + ")"

func _make_fieldset(title: String) -> VBoxContainer:
	var fs := VBoxContainer.new()
	var title_lbl := Label.new()
	title_lbl.text = title
	title_lbl.add_theme_color_override("font_color", Color.WHITE)
	title_lbl.add_theme_font_size_override("font_size", ThemeDB.fallback_font_size + 1)
	title_lbl.add_theme_color_override("font_outline_color", Color.WHITE)
	fs.add_child(title_lbl)
	fs.add_theme_constant_override("separation", 2)
	return fs

func _make_configurator(cube: Dictionary, label: Label) -> HBoxContainer:
	var config := HBoxContainer.new()
	config.add_theme_constant_override("separation", 10)

	var pos_fs := _make_fieldset(tr("Position"))
	for axis_info in [{"name":"x","display":"X"}, {"name":"y","display":"Y"}, {"name":"z","display":"Z"}]:
		var a: String = axis_info.name
		var display: String = axis_info.display
		var init_val: float = _get_axis(cube.position, a) * Global.resolution
		var field := _make_spin_field(display, init_val,
			func(val: float):
				var v: float = val / Global.resolution
				var nv: Vector3 = cube.position
				match a:
					"x": nv.x = v
					"y": nv.y = v
					"z": nv.z = v
				cube.position = nv
				cube_manager.update_cube_mesh(cube)
				_update_cube_label(label, cube)
		)
		pos_fs.add_child(field)
	config.add_child(pos_fs)

	var scale_fs := _make_fieldset(tr("Scale"))
	for axis_info in [{"name":"x","display":"X"}, {"name":"y","display":"Y"}, {"name":"z","display":"Z"}]:
		var a: String = axis_info.name
		var display: String = axis_info.display
		var init_val: float = _get_axis(cube.extents, a) * Global.resolution
		var field := _make_spin_field(display, init_val,
			func(val: float):
				var v: float = val / Global.resolution
				var nv: Vector3 = cube.extents
				match a:
					"x": nv.x = v
					"y": nv.y = v
					"z": nv.z = v
				cube.extents = nv
				cube_manager.update_cube_mesh(cube)
				_update_cube_label(label, cube)
		)
		scale_fs.add_child(field)
	config.add_child(scale_fs)

	return config

func _get_axis(v: Vector3, axis: String) -> float:
	match axis:
		"x": return v.x
		"y": return v.y
		"z": return v.z
	return 0.0

func _make_spin_field(display_name: String, initial_value: float, on_change: Callable) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	var lbl := Label.new()
	lbl.text = display_name
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.add_theme_font_size_override("font_size", ThemeDB.fallback_font_size - 2)
	hb.add_child(lbl)

	var sp := SpinBox.new()
	sp.min_value = -48
	sp.max_value = 48
	sp.step = 1
	sp.value = initial_value
	sp.value_changed.connect(on_change)
	sp.custom_minimum_size = Vector2(70, 0)
	hb.add_child(sp)
	return hb

func _build_textures_section() -> void:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 5)

	textures_toggle = Button.new()
	textures_toggle.text = "+"
	textures_toggle.custom_minimum_size = Vector2(20, 20)
	textures_toggle.add_theme_color_override("font_color", Color.WHITE)
	var toggle_sb := StyleBoxFlat.new()
	toggle_sb.bg_color = Color("#00a5ff")
	toggle_sb.border_width_left = 1
	toggle_sb.border_width_right = 1
	toggle_sb.border_width_top = 1
	toggle_sb.border_width_bottom = 1
	toggle_sb.border_color = Color("#0081ff")
	toggle_sb.set_corner_radius_all(4)
	textures_toggle.add_theme_stylebox_override("normal", toggle_sb)
	textures_toggle.add_theme_font_size_override("font_size", ThemeDB.fallback_font_size - 2)
	header.add_child(textures_toggle)

	var title := _make_label(tr("Textures"), true)
	header.add_child(title)
	header.add_spacer(false)

	var set_default_btn := _make_white_button(tr("Set Default"))
	set_default_btn.add_theme_font_size_override("font_size", 12)
	set_default_btn.pressed.connect(_on_set_default_texture)
	header.add_child(set_default_btn)

	var clear_all_btn := _make_red_button(tr("Clear All"))
	clear_all_btn.add_theme_font_size_override("font_size", 12)
	clear_all_btn.pressed.connect(_on_clear_all_textures)
	header.add_child(clear_all_btn)

	vbox.add_child(header)

	textures_container = VBoxContainer.new()
	textures_container.visible = false
	vbox.add_child(textures_container)

	for side in TILE_ORDER:
		var label: String = _side_label(side)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		var row_bg := StyleBoxFlat.new()
		row_bg.bg_color = Color("#009cff")
		row.add_theme_stylebox_override("panel", row_bg)

		var des := Label.new()
		des.text = label
		des.add_theme_color_override("font_color", Color.WHITE)
		des.custom_minimum_size = Vector2(100, 0)
		row.add_child(des)

		var fn_lbl := Label.new()
		fn_lbl.name = "filename_" + side
		fn_lbl.add_theme_color_override("font_color", Color.WHITE)
		fn_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(fn_lbl)

		var remove_btn := Button.new()
		remove_btn.text = "×"
		remove_btn.visible = false
		remove_btn.add_theme_color_override("font_color", Color("#bc0000"))
		remove_btn.add_theme_font_size_override("font_size", ThemeDB.fallback_font_size + 4)
		texture_remove_btns[side] = remove_btn
		row.add_child(remove_btn)

		textures_container.add_child(row)

		row.gui_input.connect(func(event: InputEvent, s: String = side):
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				_open_texture_picker(s)
		)

		remove_btn.pressed.connect(func(s: String = side):
			_clear_texture(s)
		)

	textures_toggle.pressed.connect(func():
		textures_container.visible = not textures_container.visible
		textures_toggle.text = "-" if textures_container.visible else "+"
	)

func _open_texture_picker(side: String) -> void:
	if side in file_dialogs:
		file_dialogs[side].popup_centered()
		return
	var fd := FileDialog.new()
	fd.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	fd.add_filter("*.png, *.jpg, *.jpeg", "Images")
	fd.access = FileDialog.ACCESS_FILESYSTEM
	file_dialogs[side] = fd
	fd.file_selected.connect(func(path: String, s := side): _on_texture_selected(s, path))
	add_child(fd)
	fd.popup_centered()

func _side_to_tile_index(side: String) -> int:
	return TILE_ORDER.find(side)

func _on_texture_selected(side: String, path: String) -> void:
	if side == "all":
		for s in TILE_ORDER:
			_apply_texture(s, path)
		return
	if side in SIDE_SURFACE:
		_apply_texture(side, path)

func _apply_texture(side: String, path: String) -> void:
	var surface_idx = SIDE_SURFACE.get(side, 0) as int
	var mat = Global.face_materials[surface_idx]
	var tex := load(path) as Texture2D
	if not tex:
		return
	mat.albedo_texture = tex
	mat.albedo_color = Color.WHITE
	var fn: String = path.get_file()
	var tile_idx := _side_to_tile_index(side)
	var fn_label := textures_container.get_child(tile_idx).get_node("filename_" + side) as Label
	if fn_label:
		fn_label.text = fn
	if side in texture_remove_btns:
		texture_remove_btns[side].visible = true

func _clear_texture(side: String) -> void:
	var surface_idx = SIDE_SURFACE.get(side, 0) as int
	var mat = Global.face_materials[surface_idx]
	mat.albedo_texture = null
	mat.albedo_color = Global.FACE_COLORS[side]
	var tile_idx := _side_to_tile_index(side)
	var fn_label: Label = textures_container.get_child(tile_idx).get_node("filename_" + side) as Label
	if fn_label:
		fn_label.text = ""
	if side in texture_remove_btns:
		texture_remove_btns[side].visible = false

func _on_set_default_texture() -> void:
	var fd := FileDialog.new()
	fd.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	fd.add_filter("*.png, *.jpg, *.jpeg", "Images")
	fd.access = FileDialog.ACCESS_FILESYSTEM
	add_child(fd)
	fd.file_selected.connect(func(path: String):
		for side in TILE_ORDER:
			_apply_texture(side, path)
	)
	fd.popup_centered()

func _on_clear_all_textures() -> void:
	for side in TILE_ORDER:
		_clear_texture(side)

func _build_export_section() -> void:
	var header := HBoxContainer.new()
	header.add_child(_make_label(tr("Export Node Box"), true))
	header.add_spacer(false)
	var export_btn := _make_white_button(tr("Export"))
	export_btn.add_theme_font_size_override("font_size", 12)
	export_btn.pressed.connect(_on_export)
	header.add_child(export_btn)
	vbox.add_child(header)

	export_container = VBoxContainer.new()
	export_container.visible = false
	vbox.add_child(export_container)

	export_code = TextEdit.new()
	export_code.editable = false
	export_code.custom_minimum_size = Vector2(0, 100)
	export_code.syntax_highlighter = null
	var export_bg := StyleBoxFlat.new()
	export_bg.bg_color = Color.WHITE
	export_code.add_theme_stylebox_override("normal", export_bg)
	export_code.add_theme_stylebox_override("focus", export_bg)
	export_code.add_theme_stylebox_override("read_only", export_bg)
	export_code.add_theme_color_override("font_color", Color(0, 0, 0))
	export_code.add_theme_color_override("font_readonly_color", Color(0, 0, 0))
	export_container.add_child(export_code)

	var copy_btn := _make_white_button(tr("Copy"))
	copy_btn.add_theme_font_size_override("font_size", 12)
	copy_btn.pressed.connect(_on_copy_export)
	export_container.add_child(copy_btn)

func _on_export() -> void:
	export_container.visible = true
	export_code.text = _generate_export_code()

func _on_copy_export() -> void:
	DisplayServer.clipboard_set(export_code.text)

func _generate_export_code() -> String:
	var t := type_option.get_item_text(type_option.selected)
	var lines := PackedStringArray()
	lines.append("node_box = {")
	lines.append("    type = \"" + t + "\",")
	match t:
		"fixed":
			lines.append("    fixed = {")
			lines.append(_format_boxes("fixed"))
			lines.append("    }")
		"connected":
			var sections := ["fixed", "connect_top", "connect_bottom", "connect_front",
				"connect_back", "connect_left", "connect_right",
				"disconnected_top", "disconnected_bottom", "disconnected_front",
				"disconnected_back", "disconnected_left", "disconnected_right",
				"disconnected", "disconnected_sides"]
			var added_any: bool = false
			for s in sections:
				var key: String = "connected_" + s
				var boxes: Array = Global.cubes.get(key, [])
				if boxes.is_empty():
					continue
				lines.append("    " + s + " = {")
				lines.append(_format_boxes(key))
				lines.append("    },")
				added_any = true
			if added_any:
				lines[lines.size() - 1] = lines[lines.size() - 1].trim_suffix(",")
		"wallmounted":
			var sections := ["wall_top", "wall_bottom", "wall_side"]
			var added_any: bool = false
			for s in sections:
				var key: String = "wallmounted_" + s
				var boxes: Array = Global.cubes.get(key, [])
				if boxes.is_empty():
					continue
				var cube: Dictionary = boxes[0]
				var pos: Array = _cube_to_pos(cube)
				lines.append("    " + s + " = { " + _format_pos(pos) + " },")
				added_any = true
			if added_any:
				lines[lines.size() - 1] = lines[lines.size() - 1].trim_suffix(",")
	lines.append("}")
	return "\n".join(lines)

func _cube_to_pos(cube: Dictionary) -> Array:
	return [
		cube.position.x - 0.5,
		cube.position.y - 0.5,
		cube.position.z - 0.5,
		cube.position.x + cube.extents.x - 0.5,
		cube.position.y + cube.extents.y - 0.5,
		cube.position.z + cube.extents.z - 0.5
	]

func _format_pos(pos: Array) -> String:
	var parts := pos.map(func(v: float) -> String: return str(snapped(v, 0.01)))
	return ", ".join(parts)

func _format_boxes(section: String) -> String:
	var lines := PackedStringArray()
	var arr: Array = Global.cubes.get(section, [])
	for cube in arr:
		var pos := _cube_to_pos(cube)
		lines.append("        {" + _format_pos(pos) + "},")
	return "\n".join(lines)

func _build_import_section() -> void:
	var header := HBoxContainer.new()
	header.add_child(_make_label(tr("Import Node Box"), true))
	header.add_spacer(false)
	var import_btn := _make_white_button(tr("Import"))
	import_btn.add_theme_font_size_override("font_size", 12)
	import_btn.pressed.connect(_on_import)
	header.add_child(import_btn)
	vbox.add_child(header)

	import_text = TextEdit.new()
	import_text.placeholder_text = tr("Paste node box code here and press import!")
	import_text.custom_minimum_size = Vector2(0, 100)
	var import_bg := StyleBoxFlat.new()
	import_bg.bg_color = Color.WHITE
	import_text.add_theme_stylebox_override("normal", import_bg)
	import_text.add_theme_stylebox_override("focus", import_bg)
	import_text.add_theme_color_override("font_color", Color(0, 0, 0))
	import_text.add_theme_color_override("font_placeholder_color", Color(0, 0, 0))
	vbox.add_child(import_text)

func _build_footer() -> void:
	var footer_links := HBoxContainer.new()
	footer_links.alignment = 1
	footer_links.add_theme_constant_override("separation", 10)

	var icon_data := [
		{"path": "res://icons/luanti-tools.png", "hint": "Luanti Tools"},
		{"path": "res://icons/codeberg.png", "hint": "Codeberg"},
		{"path": "res://icons/luanti.png", "hint": "Luanti Forum"}
	]
	for data in icon_data:
		var img := Image.new()
		var err = img.load(ProjectSettings.globalize_path(data.path))
		if err != OK:
			continue
		if img.get_width() > 32 or img.get_height() > 32:
			img.resize(32, 32, Image.INTERPOLATE_LANCZOS)
		var tex := ImageTexture.create_from_image(img)
		var btn := TextureButton.new()
		btn.texture_normal = tex
		btn.tooltip_text = data.hint
		btn.custom_minimum_size = Vector2(32, 32)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color.TRANSPARENT
		sb.border_width_left = 1
		sb.border_width_right = 1
		sb.border_width_top = 1
		sb.border_width_bottom = 1
		sb.border_color = Color(1, 1, 1, 0.5)
		sb.set_corner_radius_all(10)
		btn.add_theme_stylebox_override("normal", sb)
		footer_links.add_child(btn)

	_sidebar_wrapper.add_child(_make_divider())
	_sidebar_wrapper.add_child(footer_links)

	var lang_selector_hb := HBoxContainer.new()
	lang_selector_hb.alignment = 1
	_lang_selector = OptionButton.new()
	_lang_selector.add_item("English")
	_lang_selector.add_item("Español")
	_lang_selector.add_item("Deutsch")
	_lang_selector.add_item("Français")
	_lang_selector.add_theme_color_override("font_color", Color.BLACK)
	var lang_sb := StyleBoxFlat.new()
	lang_sb.bg_color = Color.WHITE
	lang_sb.border_width_left = 1
	lang_sb.border_width_right = 1
	lang_sb.border_width_top = 1
	lang_sb.border_width_bottom = 1
	lang_sb.border_color = Color.BLACK
	lang_sb.set_corner_radius_all(5)
	_lang_selector.add_theme_stylebox_override("normal", lang_sb)
	_lang_selector.add_theme_font_size_override("font_size", 12)
	_lang_selector.item_selected.connect(_on_lang_selected)
	lang_selector_hb.add_child(_lang_selector)
	_sidebar_wrapper.add_child(lang_selector_hb)

	var locale_to_idx := {"en": 0, "es": 1, "de": 2, "fr": 3}
	var cur := TranslationServer.get_locale()
	if cur in locale_to_idx:
		_lang_selector.selected = locale_to_idx[cur]

	var attribution := Label.new()
	attribution.text = tr("Luanti logo by erle, licensed under CC BY-SA 3.0")
	attribution.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	attribution.add_theme_font_size_override("font_size", ThemeDB.fallback_font_size - 4)
	attribution.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sidebar_wrapper.add_child(attribution)

func _on_import() -> void:
	var code := import_text.text
	if code.is_empty():
		return
	var has_cubes := false
	for section in Global.cubes:
		if not Global.cubes[section].is_empty():
			has_cubes = true
			break
	if has_cubes:
		_show_confirm(tr("This will clear all existing cubes. Continue?"),
			func(): _do_import(code))
		return
	_do_import(code)

func _do_import(code: String) -> void:
	cube_manager.clear_all()
	var processed: String = _preprocess_math(code)
	var type_match: RegExMatch = RegEx.create_from_string("type\\s*=\\s*\"(\\w+)\"").search(processed)
	if not type_match:
		return
	var nodebox_type := type_match.get_string(1)
	if nodebox_type == "leveled":
		nodebox_type = "fixed"

	var found := false
	for idx in type_option.item_count:
		if type_option.get_item_text(idx) == nodebox_type:
			type_option.selected = idx
			found = true
			break
	if not found:
		return

	Global.current_nodebox_type = nodebox_type
	_update_group_dropdown(nodebox_type)

	match nodebox_type:
		"fixed":
			var content: String = _get_table_content(processed, "fixed")
			if content.is_empty():
				return
			var boxes: Array = _parse_boxes(content)
			for b in boxes:
				var cube: Dictionary = cube_manager.add_cube("fixed")
				cube.position = b.position
				cube.extents = b.extents
				cube_manager.update_cube_mesh(cube)
		"connected":
			var sections := ["fixed", "connect_top", "connect_bottom", "connect_front",
				"connect_back", "connect_left", "connect_right",
				"disconnected_top", "disconnected_bottom", "disconnected_front",
				"disconnected_back", "disconnected_left", "disconnected_right",
				"disconnected", "disconnected_sides"]
			for s in sections:
				var key: String = "connected_" + s
				var content: String = _get_table_content(processed, s)
				if content.is_empty():
					continue
				var boxes: Array = _parse_boxes(content)
				for b in boxes:
					var cube: Dictionary = cube_manager.add_cube(key)
					cube.position = b.position
					cube.extents = b.extents
					cube_manager.update_cube_mesh(cube)
		"wallmounted":
			var sections := ["wall_top", "wall_bottom", "wall_side"]
			for s in sections:
				var key: String = "wallmounted_" + s
				var content: String = _get_table_content(processed, s)
				if content.is_empty():
					continue
				var boxes: Array = _parse_boxes(content)
				if boxes.is_empty():
					continue
				var cube: Dictionary = cube_manager.add_cube(key)
				cube.position = boxes[0].position
				cube.extents = boxes[0].extents
				cube_manager.update_cube_mesh(cube)
	_redraw_cube_list()

func _parse_boxes(content: String) -> Array:
	var result := []
	var pattern := RegEx.create_from_string("\\{\\s*\\{\\s*(-?\\d+\\.?\\d*)\\s*,\\s*(-?\\d+\\.?\\d*)\\s*,\\s*(-?\\d+\\.?\\d*)\\s*,\\s*(-?\\d+\\.?\\d*)\\s*,\\s*(-?\\d+\\.?\\d*)\\s*,\\s*(-?\\d+\\.?\\d*)\\s*\\}\\s*\\}|(-?\\d+\\.?\\d*)\\s*,\\s*(-?\\d+\\.?\\d*)\\s*,\\s*(-?\\d+\\.?\\d*)\\s*,\\s*(-?\\d+\\.?\\d*)\\s*,\\s*(-?\\d+\\.?\\d*)\\s*,\\s*(-?\\d+\\.?\\d*)")
	for m in pattern.search_all(content):
		var x1 := float(m.get_string(1)) if not m.get_string(1).is_empty() else float(m.get_string(7))
		var y1 := float(m.get_string(2)) if not m.get_string(2).is_empty() else float(m.get_string(8))
		var z1 := float(m.get_string(3)) if not m.get_string(3).is_empty() else float(m.get_string(9))
		var x2 := float(m.get_string(4)) if not m.get_string(4).is_empty() else float(m.get_string(10))
		var y2 := float(m.get_string(5)) if not m.get_string(5).is_empty() else float(m.get_string(11))
		var z2 := float(m.get_string(6)) if not m.get_string(6).is_empty() else float(m.get_string(12))
		result.append({
			"position": Vector3(x1 + 0.5, y1 + 0.5, z1 + 0.5),
			"extents": Vector3(x2 - x1, y2 - y1, z2 - z1)
		})
	return result

func _get_table_content(code: String, keyword: String) -> String:
	var idx := code.find(keyword)
	if idx < 0:
		return ""
	var brace := code.find("{", idx)
	if brace < 0:
		return ""
	var depth := 0
	for i in range(brace, code.length()):
		if code[i] == "{":
			depth += 1
		elif code[i] == "}":
			depth -= 1
			if depth == 0:
				return code.substr(brace + 1, i - brace - 1)
	return ""

func _preprocess_math(code: String) -> String:
	var result: String = code
	var frac_pattern := RegEx.create_from_string("(\\d+)/(\\d+)")
	while true:
		var m: RegExMatch = frac_pattern.search(result)
		if not m:
			break
		var num := float(m.get_string(1))
		var den := float(m.get_string(2))
		var replacement: String = str(num / den) if den != 0 else m.get_string(0)
		result = result.substr(0, m.get_start()) + replacement + result.substr(m.get_end())
	return result

func _build_viewport_hint() -> void:
	_viewport_hint_label = Label.new()
	_viewport_hint_label.text = tr("Controls: +/- zoom | Arrow keys or WASD to orbit | Click viewport to focus")
	_viewport_hint_label.add_theme_color_override("font_color", Color.WHITE)
	_viewport_hint_label.add_theme_font_size_override("font_size", 14)
	_viewport_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hint_container := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.2, 0.2, 0.2, 0.85)
	sb.set_corner_radius_all(4)
	hint_container.add_theme_stylebox_override("panel", sb)
	hint_container.add_child(_viewport_hint_label)
	hint_container.custom_minimum_size = Vector2(0, 28)
	var vp_container: SubViewportContainer = get_node("HSplitContainer/SubViewportContainer") as SubViewportContainer
	vp_container.add_child(hint_container)
	hint_container.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 4)

func _on_lang_selected(index: int) -> void:
	var locale_map := ["en", "es", "de", "fr"]
	if index >= 0 and index < locale_map.size():
		TranslationServer.set_locale(locale_map[index])

func _rebuild_ui() -> void:
	if not export_container:
		return
	var export_was_visible := export_container.visible
	var export_text := export_code.text
	var textures_was_visible := textures_container.visible
	var textures_toggle_text := textures_toggle.text
	var import_code := import_text.text

	for c in vbox.get_children():
		vbox.remove_child(c)
		c.queue_free()

	while _sidebar_wrapper.get_child_count() > 1:
		var c = _sidebar_wrapper.get_child(_sidebar_wrapper.get_child_count() - 1)
		_sidebar_wrapper.remove_child(c)
		c.queue_free()

	_build_sidebar()

	export_container.visible = export_was_visible
	export_code.text = export_text
	textures_container.visible = textures_was_visible
	textures_toggle.text = textures_toggle_text
	import_text.text = import_code

	for side in TILE_ORDER:
		var mat = Global.face_materials[SIDE_SURFACE[side]]
		if mat.albedo_texture:
			var tile_idx := _side_to_tile_index(side)
			var fn_label := textures_container.get_child(tile_idx).get_node("filename_" + side) as Label
			if fn_label:
				fn_label.text = mat.albedo_texture.resource_path.get_file()
			if side in texture_remove_btns:
				texture_remove_btns[side].visible = true

	_redraw_cube_list()

	var locale_to_idx := {"en": 0, "es": 1, "de": 2, "fr": 3}
	var cur := TranslationServer.get_locale()
	if cur in locale_to_idx and _lang_selector:
		_lang_selector.selected = locale_to_idx[cur]

	_viewport_hint_label.text = tr("Controls: +/- zoom | Arrow keys or WASD to orbit | Click viewport to focus")

func _notification(what: int) -> void:
	match what:
		NOTIFICATION_TRANSLATION_CHANGED:
			_rebuild_ui()
		NOTIFICATION_WM_CLOSE_REQUEST:
			_on_close_requested()

func _on_close_requested() -> void:
	var has_cubes := false
	for section in Global.cubes:
		if not Global.cubes[section].is_empty():
			has_cubes = true
			break
	if has_cubes:
		_show_confirm(tr("Are you sure that you want to leave?"),
			func(): get_tree().quit())
	else:
		get_tree().quit()
