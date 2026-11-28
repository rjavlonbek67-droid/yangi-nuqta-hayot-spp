class_name PlayerController
extends CharacterBody3D

enum Locomotion { STAND, WALK, RUN, JUMP, FALL }

const BODY_RADIUS := 0.32
const BODY_HEIGHT := 1.76
const EYE_HEIGHT := 1.58
const CAMERA_PIVOT_HEIGHT := 1.28

const WALK_SPEED := 4.4
const RUN_SPEED := 8.0
const GROUND_ACCEL := 22.0
const GROUND_DECEL := 28.0
const AIR_ACCEL := 10.0
const GRAVITY := 24.0
const JUMP_VELOCITY := 7.6
const TERMINAL_VELOCITY := 42.0
const COYOTE_TIME := 0.12
const JUMP_BUFFER := 0.12

var locomotion: Locomotion = Locomotion.STAND
var camera_rig: CameraRig
var avatar: Node3D

var _coyote := 0.0
var _jump_buffer := 0.0


func _ready() -> void:
	set_physics_process(true)
	add_to_group("player")
	collision_layer = GameConstants.PLAYER_LAYER
	collision_mask = GameConstants.WORLD_LAYER
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(50.0)
	safe_margin = 0.08
	_build_collision()
	_build_avatar()
	_build_camera()
	if GameSession.mode == GameSession.Mode.CONTINUE:
		var data := SaveManager.load_game()
		if data.is_empty() or not apply_loaded_state(data):
			apply_new_game()
	else:
		apply_new_game()


func _physics_process(delta: float) -> void:
	if _jump_buffer > 0.0:
		_jump_buffer = maxf(_jump_buffer - delta, 0.0)
	if Input.is_action_just_pressed("jump"):
		_jump_buffer = JUMP_BUFFER

	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var wish := Vector3.ZERO
	if camera_rig:
		wish = camera_rig.get_flat_basis() * Vector3(input_dir.x, 0.0, input_dir.y)
	if wish.length() > 1.0:
		wish = wish.normalized()

	var moving := wish.length() > 0.08
	var running := moving and Input.is_action_pressed("run")
	var target := wish.normalized() * (RUN_SPEED if running else WALK_SPEED) if moving else Vector3.ZERO
	var rate := GROUND_ACCEL if moving else GROUND_DECEL
	if not is_on_floor():
		rate = AIR_ACCEL if moving else AIR_ACCEL * 0.35
	velocity.x = move_toward(velocity.x, target.x, rate * delta)
	velocity.z = move_toward(velocity.z, target.z, rate * delta)

	if is_on_floor():
		_coyote = COYOTE_TIME
		if velocity.y < 0.0:
			velocity.y = -0.08
	else:
		_coyote = maxf(_coyote - delta, 0.0)
		velocity.y -= GRAVITY * delta
		velocity.y = maxf(velocity.y, -TERMINAL_VELOCITY)

	if _jump_buffer > 0.0 and (is_on_floor() or _coyote > 0.0):
		velocity.y = JUMP_VELOCITY
		_jump_buffer = 0.0
		_coyote = 0.0

	if moving and avatar and avatar.visible:
		var face := atan2(-wish.x, -wish.z)
		avatar.rotation.y = lerp_angle(avatar.rotation.y, face, 1.0 - exp(-10.0 * delta))

	move_and_slide()
	_update_locomotion(moving, running)


func apply_new_game() -> void:
	teleport(GameConstants.SPAWN_POSITION)
	if camera_rig:
		camera_rig.set_yaw(GameConstants.SPAWN_YAW)
		camera_rig.set_pitch(GameConstants.DEFAULT_PITCH)
		camera_rig.set_first_person(false)


func apply_loaded_state(data: Dictionary) -> bool:
	var player_data: Variant = data.get("player", null)
	if typeof(player_data) != TYPE_DICTIONARY or not player_data.has("x"):
		return false
	var settings_data: Variant = data.get("settings", {})
	if typeof(settings_data) == TYPE_DICTIONARY and not (settings_data as Dictionary).is_empty():
		Settings.apply_dict(settings_data)
	var camera_data: Variant = data.get("camera", {})
	if typeof(camera_data) == TYPE_DICTIONARY and (camera_data as Dictionary).has("distance"):
		Settings.set_camera_distance(float(camera_data["distance"]))
	teleport(Vector3(float(player_data["x"]), float(player_data["y"]), float(player_data["z"])))
	if camera_rig:
		camera_rig.set_yaw(float(player_data.get("yaw", 0.0)))
		if typeof(camera_data) == TYPE_DICTIONARY:
			camera_rig.set_first_person(str(camera_data.get("mode", "third_person")) == "first_person")
			camera_rig.set_pitch(float(camera_data.get("pitch", GameConstants.DEFAULT_PITCH)))
	return true


func collect_save_state() -> Dictionary:
	return {
		"position": global_position,
		"yaw": camera_rig.get_yaw() if camera_rig else 0.0,
		"pitch": camera_rig.get_pitch() if camera_rig else GameConstants.DEFAULT_PITCH,
		"first_person": camera_rig.is_first_person() if camera_rig else false,
	}


func teleport(pos: Vector3) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	if has_method("reset_physics_interpolation"):
		reset_physics_interpolation()


func get_eye_position() -> Vector3:
	return global_position + Vector3(0.0, EYE_HEIGHT, 0.0)


func get_camera_pivot() -> Vector3:
	return global_position + Vector3(0.0, CAMERA_PIVOT_HEIGHT, 0.0)


func _build_collision() -> void:
	var shape_node := CollisionShape3D.new()
	shape_node.name = "CollisionShape3D"
	var shape := CapsuleShape3D.new()
	shape.radius = BODY_RADIUS
	shape.height = BODY_HEIGHT
	shape_node.shape = shape
	shape_node.position = Vector3(0.0, BODY_HEIGHT * 0.5, 0.0)
	add_child(shape_node)


func _build_avatar() -> void:
	avatar = Node3D.new()
	avatar.name = "Avatar"
	add_child(avatar)
	var skin := _mat(Color(0.86, 0.67, 0.52), 0.62)
	var shirt := _mat(Color(0.90, 0.91, 0.88), 0.78)
	var accent := _mat(Color(0.12, 0.48, 0.4), 0.7)
	var pants := _mat(Color(0.16, 0.22, 0.32), 0.86)
	var hair := _mat(Color(0.14, 0.1, 0.09), 0.55)
	var shoes := _mat(Color(0.08, 0.08, 0.08), 0.5)
	_capsule(avatar, "LegLeft", Vector3(-0.12, 0.42, 0.0), 0.8, 0.09, pants)
	_capsule(avatar, "LegRight", Vector3(0.12, 0.42, 0.0), 0.8, 0.09, pants)
	_box(avatar, "ShoeLeft", Vector3(-0.12, 0.05, -0.04), Vector3(0.14, 0.08, 0.24), shoes)
	_box(avatar, "ShoeRight", Vector3(0.12, 0.05, -0.04), Vector3(0.14, 0.08, 0.24), shoes)
	_capsule(avatar, "Torso", Vector3(0.0, 1.08, 0.0), 0.66, 0.2, shirt)
	_box(avatar, "Collar", Vector3(0.0, 1.32, 0.0), Vector3(0.3, 0.08, 0.16), accent)
	_capsule(avatar, "ArmLeft", Vector3(-0.32, 1.1, 0.0), 0.52, 0.07, shirt, Vector3(0, 0, 10))
	_capsule(avatar, "ArmRight", Vector3(0.32, 1.1, 0.0), 0.52, 0.07, shirt, Vector3(0, 0, -10))
	_sphere(avatar, "Head", Vector3(0.0, 1.5, 0.0), 0.155, skin)
	_sphere(avatar, "Hair", Vector3(0.0, 1.6, 0.02), 0.155, hair, Vector3(1.05, 0.62, 1.05))


func _build_camera() -> void:
	camera_rig = CameraRig.new()
	camera_rig.name = "CameraRig"
	camera_rig.mode_changed.connect(_on_camera_mode)
	add_child(camera_rig)


func _on_camera_mode(first_person: bool) -> void:
	if avatar:
		avatar.visible = not first_person


func _update_locomotion(moving: bool, running: bool) -> void:
	if not is_on_floor():
		locomotion = Locomotion.JUMP if velocity.y > 0.15 else Locomotion.FALL
	elif running:
		locomotion = Locomotion.RUN
	elif moving:
		locomotion = Locomotion.WALK
	else:
		locomotion = Locomotion.STAND


func _capsule(parent: Node3D, node_name: String, pos: Vector3, height: float, radius: float, material: Material, rotation_degrees := Vector3.ZERO) -> void:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = node_name
	var mesh := CapsuleMesh.new()
	mesh.height = height
	mesh.radius = radius
	mesh.radial_segments = 12
	mesh.rings = 4
	mesh_node.mesh = mesh
	mesh_node.material_override = material
	mesh_node.position = pos
	mesh_node.rotation_degrees = rotation_degrees
	parent.add_child(mesh_node)


func _sphere(parent: Node3D, node_name: String, pos: Vector3, radius: float, material: Material, scale := Vector3.ONE) -> void:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = node_name
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 16
	mesh.rings = 8
	mesh_node.mesh = mesh
	mesh_node.material_override = material
	mesh_node.position = pos
	mesh_node.scale = scale
	parent.add_child(mesh_node)


func _box(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, material: Material) -> void:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_node.mesh = mesh
	mesh_node.material_override = material
	mesh_node.position = pos
	parent.add_child(mesh_node)


func _mat(color: Color, rough: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = rough
	return material
