extends Node

const SAVE_PATH := "user://saves/slot_1.json"
const SAVE_VERSION := 1


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func load_game() -> Dictionary:
	if not has_save():
		return {}
	var text := FileAccess.get_file_as_string(SAVE_PATH).strip_edges()
	if not text.begins_with("{") or not text.contains("\"version\""):
		return {}
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	if int(parsed.get("version", 0)) < 1:
		return {}
	if typeof(parsed.get("player", null)) != TYPE_DICTIONARY:
		return {}
	return parsed


func write_state(player_state: Dictionary) -> bool:
	if typeof(player_state) != TYPE_DICTIONARY or not player_state.has("position"):
		return false
	var position: Vector3 = player_state["position"]
	var first_person := bool(player_state.get("first_person", false))
	var payload := {
		"version": SAVE_VERSION,
		"saved_unix": int(Time.get_unix_time_from_system()),
		"player": {
			"x": position.x,
			"y": position.y,
			"z": position.z,
			"yaw": float(player_state.get("yaw", 0.0)),
		},
		"camera": {
			"mode": "first_person" if first_person else "third_person",
			"pitch": float(player_state.get("pitch", GameConstants.DEFAULT_PITCH)),
			"distance": Settings.camera_distance,
		},
		"settings": Settings.to_dict(),
	}
	if not _ensure_save_dir():
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


func _ensure_save_dir() -> bool:
	var root := DirAccess.open("user://")
	if root == null:
		return false
	if not root.dir_exists("saves"):
		return root.make_dir("saves") == OK
	return true
