extends Node

var errors: PackedStringArray = PackedStringArray()
var _done := false
var _checks := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	call_deferred("_begin")


func _begin() -> void:
	var tree := get_tree()
	var parent := get_parent()
	if parent:
		parent.remove_child(self)
	tree.root.add_child(self)
	var watchdog := tree.create_timer(90.0, true)
	watchdog.timeout.connect(func() -> void:
		if not _done:
			_fail("timeout")
			_finish()
	)
	await _suite()
	_finish()


func _suite() -> void:
	print("Godot ", Engine.get_version_info().get("string", ""))
	SaveManager.delete_save()
	Settings.reset_to_defaults()
	_expect(InputMap.has_action("move_forward"), "W action")
	_expect(InputMap.has_action("move_back"), "S action")
	_expect(InputMap.has_action("move_left"), "A action")
	_expect(InputMap.has_action("move_right"), "D action")
	_expect(InputMap.has_action("jump"), "Space action")
	_expect(InputMap.has_action("run"), "Shift action")
	_expect(InputMap.has_action("camera_switch"), "V action")

	get_tree().change_scene_to_file(GameConstants.MENU_SCENE)
	await _frames(4)
	var menu := get_tree().current_scene as MainMenu
	_expect(menu != null, "main menu loads")
	if menu == null:
		return
	var title := _find(menu, "TitleLabel")
	_expect(title is Label and (title as Label).text == UiText.TITLE, "title text")
	_expect(_button_text(menu, "NewGameButton") == UiText.NEW_GAME, "new game label")
	_expect(_button_text(menu, "ContinueButton") == UiText.CONTINUE, "continue label")
	_expect(_button_text(menu, "SettingsButton") == UiText.SETTINGS, "settings label")
	_expect(_button_text(menu, "ExitButton") == UiText.EXIT, "exit label")
	var exit_button := _find(menu, "ExitButton") as Button
	_expect(exit_button != null and exit_button.pressed.get_connections().size() > 0, "exit is wired")

	menu.apply_screen_metrics(Vector2(1920, 1080))
	var wide_button := _find(menu, "NewGameButton") as Button
	_expect(wide_button.custom_minimum_size.y >= 50.0, "menu desktop button size")
	menu.apply_screen_metrics(Vector2(640, 360))
	_expect(wide_button.custom_minimum_size.y >= 44.0 and wide_button.custom_minimum_size.y <= 48.0, "menu compact button size")

	(_find(menu, "ContinueButton") as Button).pressed.emit()
	await _frames(2)
	var no_save := _find(menu, "NoSaveLabel") as Label
	_expect(no_save.visible and no_save.text == UiText.NO_SAVE, "continue without save")

	(_find(menu, "SettingsButton") as Button).pressed.emit()
	await _frames(1)
	var settings := _find(menu, "SettingsPanel") as SettingsPanel
	_expect(settings != null and settings.visible, "settings opens")
	var mouse_slider := _find(settings, "MouseSlider") as HSlider
	mouse_slider.value = 0.004
	_expect(absf(Settings.mouse_sensitivity - 0.004) < 0.00001, "mouse slider saves")
	(_find(settings, "BackButton") as Button).pressed.emit()
	await _frames(1)
	_expect(not settings.visible, "settings closes")
	Settings.reset_to_defaults()

	(_find(menu, "NewGameButton") as Button).pressed.emit()
	var player := await _wait_player()
	_expect(player != null, "player spawns")
	if player == null:
		return
	var game := get_tree().current_scene as GameRoot
	_expect(game != null, "game scene")
	var world := game.get_node_or_null("World")
	_expect(world != null and world.get_node_or_null("Ground") != null, "ground")
	_expect(world.get_node_or_null("Road") != null, "road")
	_expect(world.get_node_or_null("Building_white") != null, "building")
	_expect(world.get_node_or_null("Tree_0") != null, "tree")
	_expect(world.get_node_or_null("Grass") != null, "grass")
	_expect(game.find_child("Sun", true, false) != null, "sun")
	_expect(game.find_child("WorldEnvironment", true, false) != null, "sky")
	var tree_count := 0
	for child in world.get_children():
		if str(child.name).begins_with("Tree_"):
			tree_count += 1
	_expect(tree_count >= 8, "several trees (%d)" % tree_count)

	Settings.set_mobile_controls("off")
	await _frames(2)
	player.camera_rig.set_yaw(0.0)
	player.teleport(Vector3(0, 8, 14))
	await _seconds(0.3)
	_expect(player.velocity.y < -1.0, "gravity %.2f" % player.velocity.y)
	await _seconds(1.1)
	_expect(player.is_on_floor(), "ground collision")
	_expect(player.global_position.y < 1.2 and player.global_position.y > -0.2, "standing height %.2f" % player.global_position.y)

	player.camera_rig.set_yaw(0.0)
	player.teleport(Vector3(0, 0.3, 30))
	await _seconds(0.35)
	_release_inputs()
	var z_start := player.global_position.z
	Input.action_press("move_forward")
	await _seconds(0.12)
	var early_speed := Vector2(player.velocity.x, player.velocity.z).length()
	_expect(early_speed > 0.35, "movement starts %.2f" % early_speed)
	_expect(early_speed < PlayerController.WALK_SPEED - 0.4, "smooth acceleration %.2f" % early_speed)
	await _seconds(0.35)
	_expect(player.locomotion == PlayerController.Locomotion.WALK, "walking state")
	await _seconds(0.55)
	var walk_distance := z_start - player.global_position.z
	_release_inputs()
	_expect(walk_distance > 2.2, "walk distance %.2f" % walk_distance)

	await _seconds(0.55)
	_expect(player.locomotion == PlayerController.Locomotion.STAND, "standing state")
	_expect(Vector2(player.velocity.x, player.velocity.z).length() < 0.3, "standing speed")

	player.camera_rig.set_yaw(0.0)
	player.teleport(Vector3(0, 0.3, 30))
	await _seconds(0.3)
	z_start = player.global_position.z
	Input.action_press("move_forward")
	Input.action_press("run")
	await _seconds(0.4)
	_expect(player.locomotion == PlayerController.Locomotion.RUN, "running state")
	await _seconds(0.7)
	var run_distance := z_start - player.global_position.z
	_release_inputs()
	_expect(run_distance > walk_distance * 1.3, "run %.2f faster than walk %.2f" % [run_distance, walk_distance])
	await _seconds(0.45)

	var y_before := player.global_position.y
	Input.action_press("jump")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("jump")
	await _seconds(0.22)
	_expect(player.global_position.y > y_before + 0.35, "jump height %.2f" % (player.global_position.y - y_before))
	_expect(player.locomotion == PlayerController.Locomotion.JUMP or player.locomotion == PlayerController.Locomotion.FALL, "air state")
	await _seconds(1.05)
	_expect(player.is_on_floor(), "landed")

	var building := TestEnvironment.find_building("white")
	var south := TestEnvironment.south_face_z(building)
	var building_x := float((building["pos"] as Vector3).x)
	var contact := south + PlayerController.BODY_RADIUS
	player.camera_rig.set_yaw(0.0)
	player.camera_rig.set_pitch(0.0)
	player.teleport(Vector3(building_x, 0.3, contact + 0.75))
	await _seconds(0.3)
	Input.action_press("move_forward")
	Input.action_press("run")
	await _seconds(1.0)
	_release_inputs()
	_expect(player.global_position.z > contact - 0.2, "building blocks player %.2f" % player.global_position.z)
	_expect(player.global_position.z < contact + 0.45, "player reached the wall %.2f" % player.global_position.z)

	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.camera_rig.set_first_person(false)
	player.camera_rig.set_yaw(0.0)
	player.camera_rig.add_mouse_look(Vector2(200, 0))
	var lag := absf(angle_difference(player.camera_rig.get_render_yaw(), player.camera_rig.get_yaw()))
	_expect(lag > 0.05, "third-person camera smoothing")
	await _seconds(0.16)
	var lag_after := absf(angle_difference(player.camera_rig.get_render_yaw(), player.camera_rig.get_yaw()))
	_expect(lag_after < lag * 0.75, "third-person camera eases")

	player.camera_rig.set_first_person(true)
	player.camera_rig.set_yaw(0.2)
	player.camera_rig.add_mouse_look(Vector2(40, 0))
	_expect(absf(angle_difference(player.camera_rig.get_render_yaw(), player.camera_rig.get_yaw())) < 0.001, "first-person look is direct")
	var pitch_before := player.camera_rig.get_pitch()
	player.camera_rig.add_mouse_look(Vector2(0, 35))
	_expect(not is_equal_approx(player.camera_rig.get_pitch(), pitch_before), "mouse pitch")
	await _frames(1)
	var eye := player.camera_rig.get_active_camera().global_position.y - player.global_position.y
	_expect(absf(eye - PlayerController.EYE_HEIGHT) < 0.08, "eye level %.2f" % eye)
	_expect(player.camera_rig.get_active_camera().name == "FirstPersonCamera", "first-person camera active")
	_expect(not player.avatar.visible, "body hidden in first person")

	var mode_before := player.camera_rig.is_first_person()
	Input.action_press("camera_switch")
	await _frames(1)
	Input.action_release("camera_switch")
	await _frames(1)
	_expect(player.camera_rig.is_first_person() != mode_before, "V switches camera")
	var button_before := player.camera_rig.is_first_person()
	(_find(game, "HudCameraButton") as Button).pressed.emit()
	_expect(player.camera_rig.is_first_person() != button_before, "camera button switches")
	_expect(player.avatar.visible == (not player.camera_rig.is_first_person()), "avatar matches camera")

	player.camera_rig.set_first_person(false)
	player.camera_rig.set_yaw(0.0)
	player.camera_rig.set_pitch(0.0)
	player.teleport(Vector3(0, 0.3, 30))
	Settings.set_camera_distance(3.3)
	await _seconds(0.4)
	_expect(absf(player.camera_rig.get_target_distance() - 3.3) < 0.05, "camera distance setting")
	var followed := player.camera_rig.get_active_camera().global_position
	var follow_distance := Vector2(followed.x - player.global_position.x, followed.z - player.global_position.z).length()
	_expect(follow_distance > 1.2 and follow_distance < 6.0, "camera follows %.2f" % follow_distance)

	Settings.set_camera_distance(6.0)
	player.camera_rig.set_first_person(false)
	player.camera_rig.set_yaw(PI)
	player.camera_rig.set_pitch(0.0)
	player.teleport(Vector3(building_x, 0.3, contact + 1.6))
	await _seconds(0.45)
	var blocked := player.camera_rig.get_active_camera().global_position
	var blocked_distance := Vector2(blocked.x - player.global_position.x, blocked.z - player.global_position.z).length()
	_expect(blocked_distance < 3.2, "camera collision %.2f" % blocked_distance)
	_expect(blocked.z > south - 0.3, "camera stays outside the building %.2f" % blocked.z)

	Settings.set_mobile_controls("on")
	await _frames(2)
	var mobile := _find(game, "MobileControls") as MobileControls
	_expect(mobile != null and mobile.visible, "mobile controls shown")
	mobile.apply_layout(Vector2(1920, 1080))
	_expect(mobile.controls_inside(Vector2(1920, 1080)), "layout 1920x1080")
	mobile.apply_layout(Vector2(640, 360))
	_expect(mobile.controls_inside(Vector2(640, 360)), "layout 640x360")
	_expect(_find(mobile, "JumpButton") != null, "jump button")
	_expect(_find(mobile, "RunButton") != null, "run button")
	_expect(_find(mobile, "MobileCameraButton") != null, "mobile camera button")
	_expect(_find(mobile, "Joystick") != null, "joystick")
	_expect(_find(mobile, "LookPad") != null, "touch look pad")

	player.camera_rig.set_first_person(false)
	player.camera_rig.set_yaw(0.0)
	player.teleport(Vector3(0, 0.3, 24))
	await _seconds(0.3)
	_release_inputs()
	z_start = player.global_position.z
	mobile.set_analog(Vector2(0, -1))
	await _seconds(0.7)
	_expect(player.global_position.z < z_start - 1.0, "joystick moves forward")
	mobile.release_all()
	await _seconds(0.2)

	y_before = player.global_position.y
	mobile.press_jump()
	await get_tree().physics_frame
	await get_tree().physics_frame
	mobile.release_jump()
	await _seconds(0.22)
	_expect(player.global_position.y > y_before + 0.3, "jump button")
	await _seconds(0.9)

	mobile.toggle_run()
	_expect(Input.is_action_pressed("run"), "run button on")
	mobile.toggle_run()
	_expect(not Input.is_action_pressed("run"), "run button off")
	var yaw_before := player.camera_rig.get_yaw()
	mobile.apply_look_drag(Vector2(36, 0))
	_expect(absf(angle_difference(player.camera_rig.get_yaw(), yaw_before)) > 0.02, "touch look")
	var mobile_mode := player.camera_rig.is_first_person()
	(_find(mobile, "MobileCameraButton") as Button).pressed.emit()
	_expect(player.camera_rig.is_first_person() != mobile_mode, "mobile camera button")
	mobile.release_all()

	Settings.set_mobile_controls("off")
	await _frames(1)
	_expect(not mobile.visible, "mobile controls can be hidden")

	Input.action_press("ui_cancel")
	await _frames(1)
	Input.action_release("ui_cancel")
	await _frames(1)
	_expect(get_tree().paused, "pause opens")
	(_find(game, "ResumeButton") as Button).pressed.emit()
	await _frames(1)
	_expect(not get_tree().paused, "resume closes pause")

	player.camera_rig.set_first_person(true)
	player.camera_rig.set_yaw(0.35)
	player.camera_rig.set_pitch(-0.1)
	player.teleport(Vector3(4, 0.25, 8))
	Settings.set_mouse_sensitivity(0.0055)
	Input.action_press("ui_cancel")
	await _frames(1)
	Input.action_release("ui_cancel")
	await _frames(1)
	(_find(game, "SaveButton") as Button).pressed.emit()
	await _frames(1)
	_expect(SaveManager.has_save(), "save button writes a file")
	var toast := _find(game, "ToastLabel") as Label
	_expect(toast.text == UiText.SAVED, "save toast")
	var saved := SaveManager.load_game()
	_expect(int(saved.get("version", 0)) == 1, "save version")
	_expect(saved.has("player") and saved.has("camera") and saved.has("settings"), "save sections")
	_expect(str(saved.get("camera", {}).get("mode", "")) == "first_person", "saved camera mode")
	_expect(absf(float(saved.get("player", {}).get("x", 0.0)) - 4.0) < 0.05, "saved x")
	_expect(absf(float(saved.get("player", {}).get("z", 0.0)) - 8.0) < 0.05, "saved z")
	_expect(absf(float(saved.get("settings", {}).get("mouse_sensitivity", 0.0)) - 0.0055) < 0.0001, "saved settings")

	(_find(game, "MenuButton") as Button).pressed.emit()
	await _frames(6)
	menu = get_tree().current_scene as MainMenu
	_expect(menu != null, "returned to menu")
	(_find(menu, "ContinueButton") as Button).pressed.emit()
	player = await _wait_player()
	_expect(player != null, "continue loads the game")
	if player == null:
		return
	await _frames(3)
	_expect(absf(player.global_position.x - 4.0) < 0.35, "loaded x %.2f" % player.global_position.x)
	_expect(absf(player.global_position.z - 8.0) < 0.35, "loaded z %.2f" % player.global_position.z)
	_expect(player.camera_rig.is_first_person(), "loaded first-person mode")
	_expect(absf(angle_difference(player.camera_rig.get_yaw(), 0.35)) < 0.08, "loaded yaw")
	_expect(absf(Settings.mouse_sensitivity - 0.0055) < 0.0001, "loaded sensitivity")

	var corrupt := FileAccess.open("user://saves/slot_1.json", FileAccess.WRITE)
	if corrupt:
		corrupt.store_string("{not-json")
		corrupt.close()
	_expect(SaveManager.load_game().is_empty(), "corrupt save is ignored")


func _wait_player() -> PlayerController:
	for _i in 180:
		var node := get_tree().get_first_node_in_group("player")
		if node is PlayerController:
			return node
		await get_tree().process_frame
	return null


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame


func _seconds(amount: float) -> void:
	await get_tree().create_timer(amount, true).timeout


func _release_inputs() -> void:
	for action in ["move_forward", "move_back", "move_left", "move_right", "jump", "run", "camera_switch"]:
		Input.action_release(action)


func _find(root: Node, node_name: String) -> Node:
	if root == null:
		return null
	return root.find_child(node_name, true, false)


func _button_text(root: Node, node_name: String) -> String:
	var button := _find(root, node_name) as Button
	if button == null:
		return ""
	return button.text


func _expect(condition: bool, message: String) -> void:
	_checks += 1
	if condition:
		print("OK: ", message)
	else:
		errors.append(message)
		print("FAIL: ", message)


func _fail(message: String) -> void:
	_expect(false, message)


func _finish() -> void:
	if _done:
		return
	_done = true
	_release_inputs()
	GameSession.saving_enabled = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	SaveManager.delete_save()
	Settings.reset_to_defaults()
	var ok := errors.is_empty()
	print("PHASE1_RESULT ", "PASS" if ok else "FAIL", " checks=", _checks, " failures=", errors.size())
	for message in errors:
		print(" - ", message)
	get_tree().quit(0 if ok else 1)
