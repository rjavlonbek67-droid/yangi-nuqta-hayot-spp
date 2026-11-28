class_name CameraRig
extends Node3D

signal mode_changed(first_person: bool)

const PIVOT_CLEARANCE := 0.5

var _first_person := false
var _yaw := 0.0
var _pitch := GameConstants.DEFAULT_PITCH
var _target_yaw := 0.0
var _target_pitch := GameConstants.DEFAULT_PITCH
var _distance := GameConstants.CAMERA_DISTANCE_DEFAULT
var _shown_distance := GameConstants.CAMERA_DISTANCE_DEFAULT
var _fp: Camera3D
var _tp: Camera3D
var _probe: SphereShape3D
var _player: Node3D


func _ready() -> void:
	set_process(true)
	set_process_unhandled_input(true)
	_player = get_parent() as Node3D
	_probe = SphereShape3D.new()
	_probe.radius = 0.2
	_fp = Camera3D.new()
	_fp.name = "FirstPersonCamera"
	_configure_camera(_fp)
	add_child(_fp)
	_tp = Camera3D.new()
	_tp.name = "ThirdPersonCamera"
	_configure_camera(_tp)
	add_child(_tp)
	_distance = Settings.camera_distance
	_shown_distance = _distance
	_update_current_cameras()
	if not Settings.changed.is_connected(_on_settings_changed):
		Settings.changed.connect(_on_settings_changed)


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		add_mouse_look((event as InputEventMouseMotion).relative)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var button := event as InputEventMouseButton
		var step := 0.0
		if button.button_index == MOUSE_BUTTON_WHEEL_UP:
			step = -0.4
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			step = 0.4
		if step != 0.0:
			Settings.set_camera_distance(Settings.camera_distance + step)
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _first_person:
		_yaw = _target_yaw
		_pitch = _target_pitch
	else:
		var blend := 1.0 - exp(-12.0 * delta)
		_yaw = lerp_angle(_yaw, _target_yaw, blend)
		_pitch = lerpf(_pitch, _target_pitch, blend)
	_place_cameras(delta)


func is_first_person() -> bool:
	return _first_person


func set_first_person(enabled: bool) -> void:
	var changed := enabled != _first_person
	_first_person = enabled
	_target_pitch = clampf(_target_pitch, _pitch_min(), _pitch_max())
	if _first_person:
		_yaw = _target_yaw
		_pitch = _target_pitch
	_update_current_cameras()
	_place_cameras(0.0)
	if changed:
		mode_changed.emit(_first_person)


func toggle_mode() -> void:
	set_first_person(not _first_person)


func get_yaw() -> float:
	return _target_yaw


func get_render_yaw() -> float:
	return _yaw


func set_yaw(value: float) -> void:
	_target_yaw = value
	_yaw = value


func get_pitch() -> float:
	return _target_pitch


func set_pitch(value: float) -> void:
	_target_pitch = clampf(value, _pitch_min(), _pitch_max())
	_pitch = _target_pitch


func get_target_distance() -> float:
	return _distance


func get_active_camera() -> Camera3D:
	return _fp if _first_person else _tp


func add_mouse_look(relative_px: Vector2) -> void:
	_add_look(relative_px * Settings.mouse_sensitivity)


func add_touch_look(relative_px: Vector2) -> void:
	_add_look(relative_px * Settings.touch_sensitivity)


func get_flat_basis() -> Basis:
	return Basis(Vector3.UP, _target_yaw)


func _add_look(delta: Vector2) -> void:
	_target_yaw -= delta.x
	var y_sign := -1.0 if Settings.invert_y else 1.0
	_target_pitch = clampf(_target_pitch - delta.y * y_sign, _pitch_min(), _pitch_max())
	if _first_person:
		_yaw = _target_yaw
		_pitch = _target_pitch


func _on_settings_changed() -> void:
	_distance = Settings.camera_distance


func _configure_camera(camera: Camera3D) -> void:
	camera.fov = 75.0
	camera.near = 0.05
	camera.far = 800.0
	camera.current = false


func _update_current_cameras() -> void:
	if _fp == null or _tp == null:
		return
	_fp.current = _first_person
	_tp.current = not _first_person


func _pitch_min() -> float:
	return deg_to_rad(-82.0) if _first_person else deg_to_rad(-50.0)


func _pitch_max() -> float:
	return deg_to_rad(82.0) if _first_person else deg_to_rad(32.0)


func _head_position(height: float) -> Vector3:
	if _player and _player.has_method("get_eye_position") and is_equal_approx(height, PlayerController.EYE_HEIGHT):
		return _player.get_eye_position()
	if _player and _player.has_method("get_camera_pivot") and not _first_person:
		return _player.get_camera_pivot()
	var origin := global_position if _player == null else _player.global_position
	return origin + Vector3(0.0, height, 0.0)


func _place_cameras(delta: float) -> void:
	var basis := _view_basis(_yaw, _pitch)
	if _first_person:
		_fp.global_transform = Transform3D(basis, _head_position(PlayerController.EYE_HEIGHT))
		return
	var backward := basis.z
	var desired := _collide_distance(_head_position(PlayerController.CAMERA_PIVOT_HEIGHT), backward)
	if desired < _shown_distance:
		_shown_distance = desired
	else:
		_shown_distance = lerpf(_shown_distance, desired, 1.0 - exp(-10.0 * delta))
	var pivot := _head_position(PlayerController.CAMERA_PIVOT_HEIGHT)
	_tp.global_transform = Transform3D(basis, pivot + backward * _shown_distance)


func _view_basis(yaw: float, pitch: float) -> Basis:
	return Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)


func _collide_distance(pivot: Vector3, backward: Vector3) -> float:
	var world := get_world_3d()
	if world == null:
		return _distance
	var space := world.direct_space_state
	if space == null:
		return _distance
	var travel := maxf(_distance - PIVOT_CLEARANCE, 0.2)
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = _probe
	params.transform = Transform3D(Basis(), pivot + backward * PIVOT_CLEARANCE)
	params.motion = backward * travel
	params.collision_mask = GameConstants.WORLD_LAYER
	params.collide_with_areas = false
	params.collide_with_bodies = true
	if _player is CollisionObject3D:
		params.exclude = [(_player as CollisionObject3D).get_rid()]
	var hit: Array = space.cast_motion(params)
	if hit.is_empty():
		return _distance
	var safe := float(hit[0])
	if safe >= 0.999:
		return _distance
	return clampf(PIVOT_CLEARANCE + travel * safe - 0.12, PIVOT_CLEARANCE, _distance)
