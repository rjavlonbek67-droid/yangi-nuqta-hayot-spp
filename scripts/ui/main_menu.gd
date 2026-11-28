class_name MainMenu
extends Control

var title: Label
var panel: PanelContainer
var settings_panel: SettingsPanel
var no_save_label: Label
var emblem: MenuEmblem
var _buttons: Array[Button] = []


func _ready() -> void:
	set_process(true)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.build()
	_build()
	get_viewport().size_changed.connect(_on_viewport_resized)
	_on_viewport_resized()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("ui_cancel") and settings_panel.visible:
		settings_panel.close()


func apply_screen_metrics(screen: Vector2) -> void:
	var compact := screen.y < 640.0 or screen.x < 760.0
	var width := 300.0 if compact else 420.0
	title.add_theme_font_size_override("font_size", 24 if compact else 34)
	panel.custom_minimum_size = Vector2(width + 56.0, 0)
	for button in _buttons:
		button.custom_minimum_size = Vector2(width, 46.0 if compact else 52.0)
	if emblem:
		var emblem_size := 72.0 if compact else 96.0
		emblem.custom_minimum_size = Vector2(emblem_size, emblem_size)


func _build() -> void:
	var background := ColorRect.new()
	background.color = Color(0.063, 0.11, 0.125)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var ground := ColorRect.new()
	ground.color = Color(0.09, 0.2, 0.18)
	ground.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	ground.offset_top = -220
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ground)

	var sun := Panel.new()
	sun.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sun.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	sun.offset_left = -340
	sun.offset_top = 36
	sun.offset_right = -60
	sun.offset_bottom = 316
	var sun_style := StyleBoxFlat.new()
	sun_style.bg_color = Color(0.91, 0.76, 0.42, 0.18)
	sun_style.set_corner_radius_all(160)
	sun.add_theme_stylebox_override("panel", sun_style)
	add_child(sun)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.panel_style())
	panel.custom_minimum_size = Vector2(476, 0)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)

	emblem = MenuEmblem.new()
	emblem.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(emblem)

	title = Label.new()
	title.name = "TitleLabel"
	title.text = UiText.TITLE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(0.96, 0.86, 0.55))
	box.add_child(title)

	var line := ColorRect.new()
	line.color = Color(0.83, 0.68, 0.36, 0.9)
	line.custom_minimum_size = Vector2(160, 2)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(line)

	var tagline := Label.new()
	tagline.text = UiText.TAGLINE
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.add_theme_font_size_override("font_size", 16)
	tagline.add_theme_color_override("font_color", Color(0.78, 0.86, 0.84))
	box.add_child(tagline)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	box.add_child(gap)

	_add_button(box, "NewGameButton", UiText.NEW_GAME, _on_new_game)
	_add_button(box, "ContinueButton", UiText.CONTINUE, _on_continue)
	_add_button(box, "SettingsButton", UiText.SETTINGS, _on_settings)
	_add_button(box, "ExitButton", UiText.EXIT, _on_exit)

	no_save_label = Label.new()
	no_save_label.name = "NoSaveLabel"
	no_save_label.text = ""
	no_save_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	no_save_label.add_theme_color_override("font_color", Color(0.93, 0.66, 0.45))
	no_save_label.visible = false
	box.add_child(no_save_label)

	settings_panel = SettingsPanel.new()
	add_child(settings_panel)


func _add_button(parent: VBoxContainer, node_name: String, text: String, handler: Callable) -> void:
	var button := UiTheme.make_button(text)
	button.name = node_name
	button.pressed.connect(handler)
	parent.add_child(button)
	_buttons.append(button)


func _on_new_game() -> void:
	GameSession.new_game()


func _on_continue() -> void:
	if not GameSession.continue_game():
		no_save_label.text = UiText.NO_SAVE
		no_save_label.visible = true


func _on_settings() -> void:
	settings_panel.open()


func _on_exit() -> void:
	get_tree().quit()


func _on_viewport_resized() -> void:
	apply_screen_metrics(get_viewport().get_visible_rect().size)
