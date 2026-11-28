extends Node

signal changed

const PATH := "user://settings.cfg"

var mouse_sensitivity := GameConstants.MOUSE_SENSITIVITY_DEFAULT
var touch_sensitivity := GameConstants.TOUCH_SENSITIVITY_DEFAULT
var invert_y := false
var camera_distance := GameConstants.CAMERA_DISTANCE_DEFAULT
var mobile_controls := "auto"
var master_volume := GameConstants.MASTER_VOLUME_DEFAULT


func _ready() -> void:
	_load()
	_apply_volume()


func wants_mobile_controls() -> bool:
	match mobile_controls:
		"on":
			return true
		"off":
			return false
		_:
			return OS.has_feature("android") or OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()


func to_dict() -> Dictionary:
	return {
		"mouse_sensitivity": mouse_sensitivity,
		"touch_sensitivity": touch_sensitivity,
		"invert_y": invert_y,
		"camera_distance": camera_distance,
		"mobile_controls": mobile_controls,
		"master_volume": master_volume,
	}


func apply_dict(data: Dictionary, persist := true) -> void:
	if typeof(data) != TYPE_DICTIONARY:
		return
	mouse_sensitivity = clampf(float(data.get("mouse_sensitivity", mouse_sensitivity)), 0.0008, 0.01)
	touch_sensitivity = clampf(float(data.get("touch_sensitivity", touch_sensitivity)), 0.001, 0.015)
	invert_y = bool(data.get("invert_y", invert_y))
	camera_distance = clampf(float(data.get("camera_distance", camera_distance)), GameConstants.CAMERA_DISTANCE_MIN, GameConstants.CAMERA_DISTANCE_MAX)
	var mode := str(data.get("mobile_controls", mobile_controls))
	mobile_controls = mode if mode in ["auto", "on", "off"] else "auto"
	master_volume = clampf(float(data.get("master_volume", master_volume)), 0.0, 1.0)
	_apply_volume()
	if persist:
		save()
	changed.emit()


func reset_to_defaults() -> void:
	apply_dict({
		"mouse_sensitivity": GameConstants.MOUSE_SENSITIVITY_DEFAULT,
		"touch_sensitivity": GameConstants.TOUCH_SENSITIVITY_DEFAULT,
		"invert_y": false,
		"camera_distance": GameConstants.CAMERA_DISTANCE_DEFAULT,
		"mobile_controls": "auto",
		"master_volume": GameConstants.MASTER_VOLUME_DEFAULT,
	}, true)


func set_mouse_sensitivity(value: float) -> void:
	mouse_sensitivity = clampf(value, 0.0008, 0.01)
	save()
	changed.emit()


func set_touch_sensitivity(value: float) -> void:
	touch_sensitivity = clampf(value, 0.001, 0.015)
	save()
	changed.emit()


func set_invert_y(value: bool) -> void:
	invert_y = value
	save()
	changed.emit()


func set_camera_distance(value: float) -> void:
	camera_distance = clampf(value, GameConstants.CAMERA_DISTANCE_MIN, GameConstants.CAMERA_DISTANCE_MAX)
	save()
	changed.emit()


func set_mobile_controls(mode: String) -> void:
	mobile_controls = mode if mode in ["auto", "on", "off"] else "auto"
	save()
	changed.emit()


func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	_apply_volume()
	save()
	changed.emit()


func save() -> void:
	var config := ConfigFile.new()
	config.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	config.set_value("controls", "touch_sensitivity", touch_sensitivity)
	config.set_value("controls", "invert_y", invert_y)
	config.set_value("controls", "camera_distance", camera_distance)
	config.set_value("controls", "mobile_controls", mobile_controls)
	config.set_value("audio", "master_volume", master_volume)
	config.save(PATH)


func _load() -> void:
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return
	mouse_sensitivity = clampf(float(config.get_value("controls", "mouse_sensitivity", mouse_sensitivity)), 0.0008, 0.01)
	touch_sensitivity = clampf(float(config.get_value("controls", "touch_sensitivity", touch_sensitivity)), 0.001, 0.015)
	invert_y = bool(config.get_value("controls", "invert_y", invert_y))
	camera_distance = clampf(float(config.get_value("controls", "camera_distance", camera_distance)), GameConstants.CAMERA_DISTANCE_MIN, GameConstants.CAMERA_DISTANCE_MAX)
	var mode := str(config.get_value("controls", "mobile_controls", mobile_controls))
	mobile_controls = mode if mode in ["auto", "on", "off"] else "auto"
	master_volume = clampf(float(config.get_value("audio", "master_volume", master_volume)), 0.0, 1.0)


func _apply_volume() -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus < 0:
		return
	var db := -80.0 if master_volume <= 0.001 else linear_to_db(master_volume)
	AudioServer.set_bus_volume_db(bus, db)
