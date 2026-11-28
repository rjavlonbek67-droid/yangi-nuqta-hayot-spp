class_name SettingsPanel
extends Control

signal closed

var mouse_slider: HSlider
var touch_slider: HSlider
var distance_slider: HSlider
var volume_slider: HSlider
var invert_check: CheckBox
var mobile_option: OptionButton
var mouse_value: Label
var touch_value: Label
var distance_value: Label
var volume_value: Label
var scroll: ScrollContainer


func _ready() -> void:
	name = "SettingsPanel"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiTheme.build()
	visible = false
	_build()
	resized.connect(_fit)


func open() -> void:
	_sync_from_settings()
	visible = true
	_fit()


func close() -> void:
	visible = false
	closed.emit()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.04, 0.05, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.panel_style())
	panel.custom_minimum_size = Vector2(480, 0)
	center.add_child(panel)

	scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(460, 420)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)

	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	scroll.add_child(box)

	var title := Label.new()
	title.text = UiText.SETTINGS
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", Color(0.96, 0.86, 0.55))
	box.add_child(title)

	mouse_slider = _add_slider(box, UiText.MOUSE_SENS, 0.0008, 0.01, 0.0001)
	mouse_slider.name = "MouseSlider"
	mouse_value = _value_label(box)
	mouse_slider.value_changed.connect(func(v: float) -> void:
		mouse_value.text = "%.4f" % v
		Settings.set_mouse_sensitivity(v)
	)

	touch_slider = _add_slider(box, UiText.TOUCH_SENS, 0.001, 0.015, 0.0001)
	touch_slider.name = "TouchSlider"
	touch_value = _value_label(box)
	touch_slider.value_changed.connect(func(v: float) -> void:
		touch_value.text = "%.4f" % v
		Settings.set_touch_sensitivity(v)
	)

	distance_slider = _add_slider(box, UiText.CAM_DIST, GameConstants.CAMERA_DISTANCE_MIN, GameConstants.CAMERA_DISTANCE_MAX, 0.1)
	distance_slider.name = "DistanceSlider"
	distance_value = _value_label(box)
	distance_slider.value_changed.connect(func(v: float) -> void:
		distance_value.text = "%.1f m" % v
		Settings.set_camera_distance(v)
	)

	volume_slider = _add_slider(box, UiText.VOLUME, 0.0, 1.0, 0.01)
	volume_slider.name = "VolumeSlider"
	volume_value = _value_label(box)
	volume_slider.value_changed.connect(func(v: float) -> void:
		volume_value.text = "%d%%" % int(round(v * 100.0))
		Settings.set_master_volume(v)
	)

	invert_check = CheckBox.new()
	invert_check.name = "InvertCheck"
	invert_check.text = UiText.INVERT_Y
	invert_check.focus_mode = Control.FOCUS_NONE
	invert_check.toggled.connect(func(v: bool) -> void: Settings.set_invert_y(v))
	box.add_child(invert_check)

	var mobile_label := Label.new()
	mobile_label.text = UiText.MOBILE
	box.add_child(mobile_label)
	mobile_option = OptionButton.new()
	mobile_option.name = "MobileOption"
	mobile_option.focus_mode = Control.FOCUS_NONE
	mobile_option.add_item(UiText.MOBILE_AUTO, 0)
	mobile_option.add_item(UiText.MOBILE_ON, 1)
	mobile_option.add_item(UiText.MOBILE_OFF, 2)
	mobile_option.item_selected.connect(_on_mobile_selected)
	box.add_child(mobile_option)

	var back := UiTheme.make_button(UiText.BACK)
	back.name = "BackButton"
	back.pressed.connect(close)
	box.add_child(back)


func _add_slider(parent: VBoxContainer, caption: String, min_value: float, max_value: float, step: float) -> HSlider:
	var label := Label.new()
	label.text = caption
	parent.add_child(label)
	var slider := HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(420, 28)
	slider.focus_mode = Control.FOCUS_NONE
	parent.add_child(slider)
	return slider


func _value_label(parent: VBoxContainer) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", 14)
	label.add_theme_color_override("font_color", Color(0.78, 0.84, 0.82))
	parent.add_child(label)
	return label


func _sync_from_settings() -> void:
	_set_slider(mouse_slider, Settings.mouse_sensitivity)
	_set_slider(touch_slider, Settings.touch_sensitivity)
	_set_slider(distance_slider, Settings.camera_distance)
	_set_slider(volume_slider, Settings.master_volume)
	mouse_value.text = "%.4f" % Settings.mouse_sensitivity
	touch_value.text = "%.4f" % Settings.touch_sensitivity
	distance_value.text = "%.1f m" % Settings.camera_distance
	volume_value.text = "%d%%" % int(round(Settings.master_volume * 100.0))
	invert_check.set_pressed_no_signal(Settings.invert_y)
	var index := 0
	match Settings.mobile_controls:
		"on":
			index = 1
		"off":
			index = 2
		_:
			index = 0
	mobile_option.set_block_signals(true)
	mobile_option.select(index)
	mobile_option.set_block_signals(false)


func _set_slider(slider: HSlider, value: float) -> void:
	slider.set_value_no_signal(value)


func _on_mobile_selected(index: int) -> void:
	var mode := "auto"
	if index == 1:
		mode = "on"
	elif index == 2:
		mode = "off"
	Settings.set_mobile_controls(mode)


func _fit() -> void:
	if scroll == null:
		return
	var height := get_viewport_rect().size.y
	scroll.custom_minimum_size = Vector2(460, clampf(height - 96.0, 220.0, 560.0))
