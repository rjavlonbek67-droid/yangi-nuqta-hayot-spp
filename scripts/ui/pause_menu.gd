class_name PauseMenu
extends Control

signal resume_pressed
signal save_pressed
signal settings_pressed
signal menu_pressed


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiTheme.build()
	visible = false
	_build()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.panel_style())
	panel.custom_minimum_size = Vector2(360, 0)
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var title := Label.new()
	title.text = UiText.PAUSE_TITLE
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(0.96, 0.86, 0.55))
	box.add_child(title)

	var resume := UiTheme.make_button(UiText.RESUME)
	resume.name = "ResumeButton"
	resume.pressed.connect(func() -> void: resume_pressed.emit())
	box.add_child(resume)

	var save := UiTheme.make_button(UiText.SAVE)
	save.name = "SaveButton"
	save.pressed.connect(func() -> void: save_pressed.emit())
	box.add_child(save)

	var settings := UiTheme.make_button(UiText.SETTINGS)
	settings.name = "PauseSettingsButton"
	settings.pressed.connect(func() -> void: settings_pressed.emit())
	box.add_child(settings)

	var menu := UiTheme.make_button(UiText.MAIN_MENU)
	menu.name = "MenuButton"
	menu.pressed.connect(func() -> void: menu_pressed.emit())
	box.add_child(menu)
