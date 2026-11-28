class_name Hud
extends Control

signal camera_switch_pressed
signal pause_pressed

var camera_button: Button
var pause_button: Button
var crosshair: ColorRect
var hint: Label
var toast: Label
var _toast_tween: Tween


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiTheme.build()
	_build()


func set_first_person(first_person: bool) -> void:
	if camera_button:
		camera_button.text = UiText.CAMERA_FIRST if first_person else UiText.CAMERA_THIRD
	if crosshair:
		crosshair.visible = first_person


func set_camera_button_visible(show: bool) -> void:
	if camera_button:
		camera_button.visible = show


func set_hint_visible(show: bool) -> void:
	if hint:
		hint.visible = show


func show_toast(message: String) -> void:
	toast.text = message
	toast.visible = true
	toast.modulate.a = 1.0
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_toast_tween.tween_interval(1.15)
	_toast_tween.tween_property(toast, "modulate:a", 0.0, 0.35)


func _pin(control: Control, left: float, top: float, right: float, bottom: float, offset_left: float, offset_top: float, offset_right: float, offset_bottom: float) -> void:
	control.anchor_left = left
	control.anchor_top = top
	control.anchor_right = right
	control.anchor_bottom = bottom
	control.offset_left = offset_left
	control.offset_top = offset_top
	control.offset_right = offset_right
	control.offset_bottom = offset_bottom
	control.grow_horizontal = Control.GROW_DIRECTION_BOTH
	control.grow_vertical = Control.GROW_DIRECTION_BOTH


func _build() -> void:
	pause_button = UiTheme.make_button(UiText.PAUSE, Vector2(130, 48))
	pause_button.name = "PauseButton"
	_pin(pause_button, 0.0, 0.0, 0.0, 0.0, 20, 18, 150, 66)
	pause_button.pressed.connect(func() -> void: pause_pressed.emit())
	add_child(pause_button)

	camera_button = UiTheme.make_button(UiText.CAMERA_THIRD, Vector2(210, 48))
	camera_button.name = "HudCameraButton"
	_pin(camera_button, 1.0, 0.0, 1.0, 0.0, -230, 18, -20, 66)
	camera_button.pressed.connect(func() -> void: camera_switch_pressed.emit())
	add_child(camera_button)

	crosshair = ColorRect.new()
	crosshair.name = "Crosshair"
	crosshair.color = Color(1, 1, 1, 0.9)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin(crosshair, 0.5, 0.5, 0.5, 0.5, -3, -3, 3, 3)
	crosshair.visible = false
	add_child(crosshair)

	hint = Label.new()
	hint.name = "HintLabel"
	hint.text = UiText.HINT
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin(hint, 0.0, 1.0, 1.0, 1.0, 24, -72, -24, -20)
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.82))
	add_child(hint)

	toast = Label.new()
	toast.name = "ToastLabel"
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin(toast, 0.5, 1.0, 0.5, 1.0, -180, -120, 180, -78)
	toast.add_theme_font_size_override("font_size", 20)
	toast.add_theme_color_override("font_color", Color(0.96, 0.9, 0.7))
	toast.visible = false
	add_child(toast)
