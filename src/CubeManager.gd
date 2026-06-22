extends Node
class_name CubeManager

@export var cube_container_path := NodePath("../HSplitContainer/SubViewportContainer/SubViewport/CubeContainer")
@onready var cube_container: Node3D = get_node(cube_container_path)

static var _cube_mesh: ArrayMesh = null

static func _ensure_cube_mesh() -> ArrayMesh:
	if _cube_mesh:
		return _cube_mesh
	var mesh := ArrayMesh.new()
	var h := 0.5
	var face_data := [
		{ # Right (+X)
			"verts": [Vector3(h, -h, -h), Vector3(h, -h, h), Vector3(h, h, -h), Vector3(h, h, h)],
			"normal": Vector3(1, 0, 0)
		},
		{ # Left (-X)
			"verts": [Vector3(-h, -h, h), Vector3(-h, -h, -h), Vector3(-h, h, h), Vector3(-h, h, -h)],
			"normal": Vector3(-1, 0, 0)
		},
		{ # Top (+Y)
			"verts": [Vector3(-h, h, -h), Vector3(h, h, -h), Vector3(-h, h, h), Vector3(h, h, h)],
			"normal": Vector3(0, 1, 0)
		},
		{ # Bottom (-Y)
			"verts": [Vector3(-h, -h, h), Vector3(h, -h, h), Vector3(-h, -h, -h), Vector3(h, -h, -h)],
			"normal": Vector3(0, -1, 0)
		},
		{ # Front (-Z)
			"verts": [Vector3(-h, -h, -h), Vector3(h, -h, -h), Vector3(-h, h, -h), Vector3(h, h, -h)],
			"normal": Vector3(0, 0, -1)
		},
		{ # Back (+Z)
			"verts": [Vector3(h, -h, h), Vector3(-h, -h, h), Vector3(h, h, h), Vector3(-h, h, h)],
			"normal": Vector3(0, 0, 1)
		}
	]
	for i in 6:
		var fd = face_data[i]
		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		var uvs := PackedVector2Array()
		for j in 4:
			verts.append(fd.verts[j])
			normals.append(fd.normal)
		uvs.append(Vector2(0, 1))
		uvs.append(Vector2(1, 1))
		uvs.append(Vector2(0, 0))
		uvs.append(Vector2(1, 0))
		var indices := PackedInt32Array([0, 1, 2, 2, 1, 3])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(i, Global.face_materials[i])
	_cube_mesh = mesh
	return mesh

func add_cube(section: String) -> Dictionary:
	var cube: Dictionary = Global.create_cube()
	cube.section = section
	var mi := MeshInstance3D.new()
	mi.mesh = _ensure_cube_mesh()
	cube_container.add_child(mi)
	if cube_container.owner:
		mi.owner = cube_container.owner
	cube.mesh_instance = mi
	update_cube_mesh(cube)
	Global.cubes[section].append(cube)
	return cube

func remove_cube(cube: Dictionary) -> void:
	var mesh: MeshInstance3D = cube.mesh_instance as MeshInstance3D
	if mesh:
		mesh.queue_free()
	cube.mesh_instance = null
	var section: String = cube.section
	var arr: Array = Global.cubes[section]
	var idx: int = arr.find(cube)
	if idx >= 0:
		arr.remove_at(idx)

func update_cube_mesh(cube: Dictionary) -> void:
	var mi: MeshInstance3D = cube.mesh_instance as MeshInstance3D
	if not mi:
		return
	mi.position = cube.position + cube.extents / 2.0
	mi.scale = cube.extents

func clear_section(section: String) -> void:
	var arr: Array = Global.cubes[section]
	for cube in arr:
		var mesh: MeshInstance3D = cube.mesh_instance as MeshInstance3D
		if mesh:
			mesh.queue_free()
	arr.clear()

func set_section_visible(section: String) -> void:
	for sec in Global.cubes:
		var is_visible: bool = sec == section
		for cube in Global.cubes[sec]:
			var mi: MeshInstance3D = cube.mesh_instance as MeshInstance3D
			if mi:
				mi.visible = is_visible

func clear_all() -> void:
	for section in Global.cubes:
		clear_section(section)

func get_section_label(section: String) -> String:
	var parts: PackedStringArray = section.split("_", true, 1)
	return parts[1] if parts.size() > 1 else parts[0]
