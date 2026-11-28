class_name TestEnvironment
extends Node3D

var _materials := {}


static func building_defs() -> Array:
	return [
		{"id": "beige", "pos": Vector3(-20, 0, -12), "size": Vector3(9, 5.5, 8), "wall": Color(0.86, 0.78, 0.64), "roof": Color(0.45, 0.28, 0.24), "floors": 2},
		{"id": "white", "pos": Vector3(-6, 0, -13), "size": Vector3(8, 9.0, 7.5), "wall": Color(0.94, 0.94, 0.91), "roof": Color(0.32, 0.34, 0.38), "floors": 3},
		{"id": "terra", "pos": Vector3(8, 0, -11.5), "size": Vector3(11, 4.2, 8), "wall": Color(0.76, 0.45, 0.34), "roof": Color(0.4, 0.22, 0.2), "floors": 1},
		{"id": "slate", "pos": Vector3(24, 0, -13), "size": Vector3(8.5, 11.0, 8), "wall": Color(0.62, 0.7, 0.74), "roof": Color(0.25, 0.28, 0.32), "floors": 4},
	]


static func find_building(id: String) -> Dictionary:
	for building in building_defs():
		if building["id"] == id:
			return building
	return {}


static func south_face_z(building: Dictionary) -> float:
	var pos: Vector3 = building["pos"]
	var size: Vector3 = building["size"]
	return pos.z + size.z * 0.5


func _ready() -> void:
	_build_ground()
	_build_patches()
	_build_road()
	for building in building_defs():
		_build_building(building)
	_build_trees()
	_build_grass()


func _build_ground() -> void:
	var body := StaticBody3D.new()
	body.name = "Ground"
	body.collision_layer = GameConstants.WORLD_LAYER
	body.collision_mask = 0
	body.position = Vector3(0, -1, 0)
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = "GroundMesh"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(400, 2, 400)
	mesh_node.mesh = mesh
	mesh_node.material_override = _color_mat(Color(0.3, 0.5, 0.28), 0.96)
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(400, 2, 400)
	shape_node.shape = shape
	body.add_child(mesh_node)
	body.add_child(shape_node)
	add_child(body)


func _build_patches() -> void:
	var spots: Array[Vector3] = [
		Vector3(-14, 0.02, 16), Vector3(20, 0.02, 20), Vector3(-28, 0.02, -20),
		Vector3(10, 0.02, -28), Vector3(30, 0.02, 6), Vector3(-6, 0.02, 26),
	]
	var radii: Array[float] = [6.0, 4.5, 7.0, 5.0, 3.5, 5.5]
	for i in spots.size():
		var mesh_node := MeshInstance3D.new()
		mesh_node.name = "GrassPatch_%d" % i
		var mesh := CylinderMesh.new()
		mesh.top_radius = radii[i]
		mesh.bottom_radius = radii[i]
		mesh.height = 0.02
		mesh.radial_segments = 18
		mesh_node.mesh = mesh
		mesh_node.position = spots[i]
		mesh_node.material_override = _color_mat(Color(0.24, 0.42, 0.22), 1.0)
		mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mesh_node)


func _build_road() -> void:
	_visual_box("Road", Vector3(0, 0.03, 0), Vector3(110, 0.04, 8.0), Color(0.16, 0.17, 0.19), 0.95)
	_visual_box("SidewalkNorth", Vector3(0, 0.025, -4.7), Vector3(110, 0.03, 1.4), Color(0.55, 0.54, 0.5), 0.9)
	_visual_box("SidewalkSouth", Vector3(0, 0.025, 4.7), Vector3(110, 0.03, 1.4), Color(0.55, 0.54, 0.5), 0.9)
	_visual_box("EdgeNorth", Vector3(0, 0.055, -3.55), Vector3(108, 0.012, 0.12), Color(0.9, 0.9, 0.86), 0.55)
	_visual_box("EdgeSouth", Vector3(0, 0.055, 3.55), Vector3(108, 0.012, 0.12), Color(0.9, 0.9, 0.86), 0.55)
	var dash_x := -48.0
	var dash_index := 0
	while dash_x < 48.0:
		if absf(dash_x) > 2.4:
			_visual_box("Dash_%d" % dash_index, Vector3(dash_x, 0.06, 0), Vector3(1.5, 0.012, 0.16), Color(0.9, 0.76, 0.28), 0.5)
			dash_index += 1
		dash_x += 4.2
	var stripe_z := -2.4
	var stripe_index := 0
	while stripe_z <= 2.4:
		_visual_box("Crosswalk_%d" % stripe_index, Vector3(0, 0.06, stripe_z), Vector3(3.2, 0.012, 0.36), Color(0.93, 0.93, 0.9), 0.45)
		stripe_index += 1
		stripe_z += 0.95
	_visual_box("Path", Vector3(0, 0.028, 9.4), Vector3(2.4, 0.02, 8.6), Color(0.46, 0.36, 0.24), 0.95)


func _build_building(data: Dictionary) -> void:
	var pos: Vector3 = data["pos"]
	var size: Vector3 = data["size"]
	var floors: int = int(data["floors"])
	var body := StaticBody3D.new()
	body.name = "Building_%s" % data["id"]
	body.collision_layer = GameConstants.WORLD_LAYER
	body.collision_mask = 0
	body.position = pos
	var mesh_node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_node.mesh = mesh
	mesh_node.material_override = _color_mat(data["wall"], 0.86)
	mesh_node.position = Vector3(0, size.y * 0.5, 0)
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	shape_node.shape = shape
	shape_node.position = Vector3(0, size.y * 0.5, 0)
	body.add_child(mesh_node)
	body.add_child(shape_node)
	_add_box(body, "Roof", Vector3(0, size.y + 0.16, 0), Vector3(size.x + 0.45, 0.32, size.z + 0.45), data["roof"], 0.8)
	_add_box(body, "Door", Vector3(0, 1.05, size.z * 0.5 + 0.04), Vector3(1.15, 2.1, 0.08), Color(0.32, 0.2, 0.12), 0.75)
	if floors <= 2:
		var awning: Color = (data["wall"] as Color).darkened(0.18)
		_add_box(body, "Awning", Vector3(0, 2.45, size.z * 0.5 + 0.45), Vector3(size.x * 0.72, 0.08, 1.05), awning, 0.7)
	_add_windows(body, size, floors)
	add_child(body)


func _add_windows(body: Node3D, size: Vector3, floors: int) -> void:
	var cols := 3 if size.x >= 9.0 else 2
	for row in floors:
		var y := 1.6 + float(row) * 2.15
		if y > size.y - 0.65:
			continue
		for col in cols:
			var t := 0.5 if cols == 1 else float(col) / float(cols - 1)
			var x := lerpf(-size.x * 0.32, size.x * 0.32, t)
			if row == 0 and absf(x) < 0.75:
				continue
			_add_window(body, Vector3(x, y, size.z * 0.5 + 0.04), false)
			_add_window(body, Vector3(x, y, -size.z * 0.5 - 0.04), false)
		_add_window(body, Vector3(size.x * 0.5 + 0.04, y, 0), true)
		_add_window(body, Vector3(-size.x * 0.5 - 0.04, y, 0), true)


func _add_window(parent: Node3D, pos: Vector3, thin_on_x: bool) -> void:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = "Window"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.08, 0.95, 0.7) if thin_on_x else Vector3(0.78, 0.95, 0.08)
	mesh_node.mesh = mesh
	mesh_node.material_override = _window_mat()
	mesh_node.position = pos
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mesh_node)


func _build_trees() -> void:
	var trees: Array = [
		{"pos": Vector3(-18, 0, 9), "scale": 1.15},
		{"pos": Vector3(-30, 0, 14), "scale": 0.9},
		{"pos": Vector3(-10, 0, 20), "scale": 1.3},
		{"pos": Vector3(7, 0, 18), "scale": 1.0},
		{"pos": Vector3(18, 0, 11), "scale": 1.2},
		{"pos": Vector3(32, 0, 16), "scale": 0.85},
		{"pos": Vector3(26, 0, 24), "scale": 1.25},
		{"pos": Vector3(-24, 0, 24), "scale": 1.05},
		{"pos": Vector3(14, 0, -26), "scale": 1.15},
		{"pos": Vector3(-16, 0, -26), "scale": 0.95},
		{"pos": Vector3(38, 0, -8), "scale": 1.1},
		{"pos": Vector3(-40, 0, 8), "scale": 1.35},
	]
	for i in trees.size():
		_build_tree(i, trees[i]["pos"], float(trees[i]["scale"]))


func _build_tree(index: int, pos: Vector3, scale: float) -> void:
	var body := StaticBody3D.new()
	body.name = "Tree_%d" % index
	body.position = pos
	body.collision_layer = GameConstants.WORLD_LAYER
	body.collision_mask = 0
	var trunk_h := 1.55 * scale
	var trunk_r := 0.16 * scale
	var trunk := MeshInstance3D.new()
	trunk.name = "Trunk"
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = trunk_r * 0.72
	trunk_mesh.bottom_radius = trunk_r
	trunk_mesh.height = trunk_h
	trunk_mesh.radial_segments = 8
	trunk.mesh = trunk_mesh
	trunk.material_override = _color_mat(Color(0.4, 0.27, 0.16), 0.9)
	trunk.position = Vector3(0, trunk_h * 0.5, 0)
	var shape_node := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = trunk_r + 0.05
	shape.height = trunk_h
	shape_node.shape = shape
	shape_node.position = trunk.position
	body.add_child(trunk)
	body.add_child(shape_node)
	_foliage(body, Vector3(0, trunk_h + 0.25 * scale, 0), 1.05 * scale, Color(0.16, 0.46, 0.22))
	_foliage(body, Vector3(0.15 * scale, trunk_h + 0.85 * scale, 0), 0.72 * scale, Color(0.22, 0.55, 0.26))
	add_child(body)


func _foliage(parent: Node3D, pos: Vector3, radius: float, color: Color) -> void:
	var mesh_node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 1.65
	mesh.radial_segments = 12
	mesh.rings = 6
	mesh_node.mesh = mesh
	mesh_node.material_override = _color_mat(color, 0.88)
	mesh_node.position = pos
	parent.add_child(mesh_node)


func _build_grass() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261128
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var attempts := 0
	while transforms.size() < 240 and attempts < 2500:
		attempts += 1
		var point := Vector3(rng.randf_range(-48, 48), 0.0, rng.randf_range(-36, 32))
		if not _grass_allowed(point):
			continue
		var yaw := rng.randf_range(0.0, TAU)
		var scale_xz := rng.randf_range(0.7, 1.25)
		var basis := Basis.from_euler(Vector3(0, yaw, 0)).scaled(Vector3(scale_xz, rng.randf_range(0.7, 1.2), scale_xz))
		transforms.append(Transform3D(basis, point))
		colors.append(Color(0.16, rng.randf_range(0.34, 0.58), 0.16))
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = _grass_mesh()
	multi.instance_count = transforms.size()
	for i in transforms.size():
		multi.set_instance_transform(i, transforms[i])
		multi.set_instance_color(i, colors[i])
	var instance := MultiMeshInstance3D.new()
	instance.name = "Grass"
	instance.multimesh = multi
	instance.material_override = _grass_material()
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


func _grass_allowed(point: Vector3) -> bool:
	if absf(point.z) < 5.4 and absf(point.x) < 56.0:
		return false
	if absf(point.x) < 1.6 and point.z > 4.0 and point.z < 15.0:
		return false
	for building in building_defs():
		var pos: Vector3 = building["pos"]
		var size: Vector3 = building["size"]
		if absf(point.x - pos.x) < size.x * 0.5 + 0.8 and absf(point.z - pos.z) < size.z * 0.5 + 0.8:
			return false
	return true


func _grass_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_grass_card(tool, Vector3(1, 0, 0), 0.55, 0.2)
	_grass_card(tool, Vector3(0, 0, 1), 0.48, 0.16)
	return tool.commit()


func _grass_card(tool: SurfaceTool, axis: Vector3, height: float, half_width: float) -> void:
	var normal := axis.cross(Vector3.UP).normalized()
	var a := -axis * half_width
	var b := axis * half_width
	var c := b + Vector3(0, height, 0)
	var d := a + Vector3(0, height, 0)
	_tri(tool, a, b, c, normal)
	_tri(tool, a, c, d, normal)
	_tri(tool, a, c, b, -normal)
	_tri(tool, a, d, c, -normal)


func _tri(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	tool.set_normal(normal)
	tool.add_vertex(a)
	tool.set_normal(normal)
	tool.add_vertex(b)
	tool.set_normal(normal)
	tool.add_vertex(c)


func _grass_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color.WHITE
	material.roughness = 1.0
	material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


func _visual_box(node_name: String, pos: Vector3, size: Vector3, color: Color, rough: float) -> void:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_node.mesh = mesh
	mesh_node.position = pos
	mesh_node.material_override = _color_mat(color, rough)
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh_node)


func _add_box(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, color: Color, rough: float) -> void:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_node.mesh = mesh
	mesh_node.position = pos
	mesh_node.material_override = _color_mat(color, rough)
	parent.add_child(mesh_node)


func _color_mat(color: Color, rough: float) -> StandardMaterial3D:
	var key := "%s|%.2f" % [color.to_html(), rough]
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = rough
	_materials[key] = material
	return material


func _window_mat() -> StandardMaterial3D:
	if _materials.has("window"):
		return _materials["window"]
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.55, 0.76, 0.86)
	material.roughness = 0.18
	material.emission_enabled = true
	material.emission = Color(0.62, 0.82, 0.92)
	material.emission_energy_multiplier = 0.35
	_materials["window"] = material
	return material
