class_name GameRoot
extends Node3D

@onready var player: PlayerController = $Player
@onready var ui: GameUI = $UI

var _autosave := 0.0


func _ready() -> void:
	set_process(true)
	ui.camera_switch_requested.connect(_on_camera_switch)
	ui.cancel_requested.connect(_on_cancel)
	ui.pause_menu.resume_pressed.connect(func() -> void: set_paused(false))
	ui.pause_menu.save_pressed.connect(func() -> void: save_game(true))
	ui.pause_menu.settings_pressed.connect(ui.settings_panel.open)
	ui.pause_menu.menu_pressed.connect(go_to_menu)
	ui.mobile.look_delta.connect(player.camera_rig.add_touch_look)
	player.camera_rig.mode_changed.connect(ui.hud.set_first_person)
	ui.hud.set_first_person(player.camera_rig.is_first_person())
	if not Settings.changed.is_connected(_refresh_presentation):
		Settings.changed.connect(_refresh_presentation)
	_refresh_presentation()


func _process(delta: float) -> void:
	if get_tree().paused or not GameSession.saving_enabled:
		return
	_autosave += delta
	if _autosave >= 45.0:
		_autosave = 0.0
		save_game(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game(false)


func save_game(show_toast := false) -> bool:
	if not GameSession.saving_enabled or player == null or not is_instance_valid(player):
		return false
	var ok := SaveManager.write_state(player.collect_save_state())
	if show_toast and ui:
		ui.hud.show_toast(UiText.SAVED if ok else UiText.SAVE_FAILED)
	return ok


func set_paused(value: bool) -> void:
	get_tree().paused = value
	if ui:
		ui.pause_menu.visible = value
		if value:
			ui.settings_panel.close()
			ui.mobile.release_all()
	_refresh_presentation()


func toggle_pause() -> void:
	set_paused(not get_tree().paused)


func go_to_menu() -> void:
	if ui:
		ui.mobile.release_all()
	if player:
		player.velocity = Vector3.ZERO
	save_game(false)
	get_tree().paused = false
	GameSession.go_to_menu()


func _on_camera_switch() -> void:
	if get_tree().paused or player == null:
		return
	player.camera_rig.toggle_mode()


func _on_cancel() -> void:
	if ui.settings_panel.visible:
		ui.settings_panel.close()
		return
	toggle_pause()


func _refresh_presentation() -> void:
	if ui == null or player == null:
		return
	var mobile_on := Settings.wants_mobile_controls()
	ui.mobile.visible = mobile_on
	if not mobile_on:
		ui.mobile.release_all()
	ui.hud.set_camera_button_visible(not mobile_on)
	ui.hud.set_hint_visible(not mobile_on and not get_tree().paused)
	_update_mouse_mode()


func _update_mouse_mode() -> void:
	if get_tree().paused or Settings.wants_mobile_controls():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
