extends Node

enum Mode { MENU, NEW_GAME, CONTINUE }

var mode: Mode = Mode.MENU
var saving_enabled := true


func new_game() -> void:
	mode = Mode.NEW_GAME
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(GameConstants.GAME_SCENE)


func continue_game() -> bool:
	var data := SaveManager.load_game()
	if data.is_empty():
		return false
	mode = Mode.CONTINUE
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(GameConstants.GAME_SCENE)
	return true


func go_to_menu() -> void:
	mode = Mode.MENU
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(GameConstants.MENU_SCENE)
