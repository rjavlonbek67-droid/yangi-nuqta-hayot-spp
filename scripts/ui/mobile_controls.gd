class_name MobileControls
extends Control

signal camera_switch_pressed
signal look_delta(relative: Vector2)

const DEADZONE := 0.18

var joystick: Control
var look_pad: Control
var jump_button: Button
var run_button: Button
var camera_button: Button
var knob: Panel
var analog := Vector2.ZERO

var _stick_index := -99
var _look_index := -99
var _run_held := false


func _ready() -> void:
	set_process_input(true)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UiTheme.build()
	resized.connect(_on_resized)
	_build()
	call_deferred("_on_resized")


func _input(event: InputEvent) -> void:
	if not visible or get_tree().paused:
		return
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		_pointer_button(mouse.pressed, -1, mouse.position, mouse.button_index)
	elif event is InputEventMouseMotion and (_stick_index == -1 or _look_index == -1):
		var motion := event as InputEventMouseMotion
		if _stick_index == -1:
			_move_stick(motion.position)
			_mark_handled()
		elif _look_index == -1:
			apply_look_drag(motion.relative)
			_mark_handled()
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		_pointer_button(touch.pressed, touch.index, touch.position, MOUSE_BUTTON_LEFT)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _stick_index:
			_move_stick(drag.position)
			_mark_handled()
		elif drag.index == _look_index:
			apply_look_drag(drag.relative)
			_mark_handled()


func apply_layout(screen: Vector2) -> void:
	if screen.x < 32.0 or screen.y < 32.0:
		return
	var margin := clampf(screen.y * 0.04, 12.0, 28.0)
	var insets := _insets(screen)
	var left := clampf(maxf(margin, insets.x), 8.0, screen.x * 0.08)
	var top := clampf(maxf(margin, insets.y), 8.0, screen.y * 0.08)
	var right := clampf(maxf(margin, insets.z), 8.0, screen.x * 0.08)
	var bottom := clampf(maxf(margin, insets.w), 8.0, screen.y * 0.1)
	var joy := clampf(screen.y * 0.34, 120.0, 220.0)
	var btn := clampf(screen.y * 0.18, 72.0, 120.0)
	joystick.position = Vector2(left, screen.y - bottom - joy)
	joystick.size = Vector2(joy, joy)
	_style_circle(joystick.get_node("Base") as Panel, Color(1, 1, 1, 0.16), joy * 0.5)
	look_pad.position = Vector2(screen.x * 0.36, 0)
	look_pad.size = Vector2(screen.x * 0.64, screen.y)
	var font := 14 if screen.y < 500.0 else 18
	for button in [jump_button, run_button, camera_button]:
		button.add_theme_font_size_override("font_size", font)
		button.clip_text = true
	_place_button(jump_button, btn, btn)
	jump_button.position = Vector2(screen.x - right - jump_button.size.x, screen.y - bottom - jump_button.size.y)
	var gap := clampf(screen.y * 0.02, 8.0, 14.0)
	_place_button(run_button, btn, btn)
	run_button.position = Vector2(screen.x - right - run_button.size.x, jump_button.position.y - gap - run_button.size.y)
	var cam_w := clampf(screen.x * 0.22, 120.0, 170.0)
	var cam_h := clampf(screen.y * 0.09, 48.0, 64.0)
	_place_button(camera_button, cam_w, cam_h)
	camera_button.position = Vector2(screen.x - right - camera_button.size.x, top)
	_update_knob()


func _place_button(button: Button, width: float, height: float) -> void:
	button.custom_minimum_size = Vector2(width, height)
	button.size = Vector2(width, height)


func controls_inside(screen: Vector2) -> bool:
	var jump_rect := Rect2(jump_button.position, jump_button.size)
	var run_rect := Rect2(run_button.position, run_button.size)
	var joy_rect := Rect2(joystick.position, joystick.size)
	var cam_rect := Rect2(camera_button.position, camera_button.size)
	var look_rect := Rect2(look_pad.position, look_pad.size)
	for rect in [jump_rect, run_rect, joy_rect, cam_rect, look_rect]:
		if rect.position.x < -1.0 or rect.position.y < -1.0 or rect.end.x > screen.x + 1.0 or rect.end.y > screen.y + 1.0 or rect.size.x < 48.0 or rect.size.y < 48.0:
			return false
	if jump_rect.intersects(run_rect) or joy_rect.intersects(jump_rect) or joy_rect.intersects(run_rect):
		return false
	return true


func set_analog(value: Vector2) -> void:
	analog = value.limit_length(1.0)
	if analog.length() < DEADZONE:
		analog = Vector2.ZERO
	_apply_actions(analog)
	_update_knob()


func release_all() -> void:
	_stick_index = -99
	_look_index = -99
	_run_held = false
	set_analog(Vector2.ZERO)
	Input.action_release("run")
	Input.action_release("jump")
	_style_run_button()


func press_jump() -> void:
	Input.action_press("jump")


func release_jump() -> void:
	Input.action_release("jump")


func toggle_run() -> void:
	_run_held = not _run_held
	if _run_held:
		Input.action_press("run")
	else:
		Input.action_release("run")
	_style_run_button()


func apply_look_drag(relative: Vector2) -> void:
	if relative.length_squared() < 0.001:
		return
	look_delta.emit(relative)


func _build() -> void:
	look_pad = Control.new()
	look_pad.name = "LookPad"
	look_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(look_pad)

	joystick = Control.new()
	joystick.name = "Joystick"
	joystick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base := Panel.new()
	base.name = "Base"
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick.add_child(base)
	knob = Panel.new()
	knob.name = "Knob"
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick.add_child(knob)
	add_child(joystick)

	jump_button = UiTheme.make_button(UiText.JUMP, Vector2(96, 96))
	jump_button.name = "JumpButton"
	jump_button.button_down.connect(press_jump)
	jump_button.button_up.connect(release_jump)
	add_child(jump_button)

	run_button = UiTheme.make_button(UiText.RUN, Vector2(96, 96))
	run_button.name = "RunButton"
	run_button.pressed.connect(toggle_run)
	add_child(run_button)

	camera_button = UiTheme.make_button(UiText.CAMERA, Vector2(140, 52))
	camera_button.name = "MobileCameraButton"
	camera_button.pressed.connect(func() -> void: camera_switch_pressed.emit())
	add_child(camera_button)


func _on_resized() -> void:
	if size.x > 32.0 and size.y > 32.0:
		apply_layout(size)


func _pointer_button(pressed: bool, index: int, point: Vector2, button: int) -> void:
	if button != MOUSE_BUTTON_LEFT:
		return
	if pressed:
		if _stick_index == -99 and _point_in(joystick, point):
			_stick_index = index
			_move_stick(point)
			_mark_handled()
		elif _look_index == -99 and _point_in(look_pad, point) and not _over_buttons(point):
			_look_index = index
			_mark_handled()
	else:
		if index == _stick_index:
			_stick_index = -99
			set_analog(Vector2.ZERO)
			_mark_handled()
		elif index == _look_index:
			_look_index = -99
			_mark_handled()


func _move_stick(point: Vector2) -> void:
	var rect := joystick.get_global_rect()
	if rect.size.x < 1.0:
		return
	var delta := point - (rect.position + rect.size * 0.5)
	var max_radius := rect.size.x * 0.42
	set_analog(delta / max_radius)


func _apply_actions(stick: Vector2) -> void:
	_axis("move_right", "move_left", stick.x)
	_axis("move_back", "move_forward", stick.y)


func _axis(positive: StringName, negative: StringName, value: float) -> void:
	if value > 0.0:
		Input.action_release(negative)
		Input.action_press(positive, value)
	elif value < 0.0:
		Input.action_release(positive)
		Input.action_press(negative, -value)
	else:
		Input.action_release(positive)
		Input.action_release(negative)


func _update_knob() -> void:
	if knob == null or joystick.size.x < 1.0:
		return
	var radius := joystick.size.x * 0.5
	var knob_size := joystick.size.x * 0.4
	knob.size = Vector2(knob_size, knob_size)
	knob.position = Vector2(radius, radius) + analog * radius * 0.58 - knob.size * 0.5
	_style_circle(knob, Color(1, 1, 1, 0.92), knob_size * 0.5)


func _style_run_button() -> void:
	if run_button:
		run_button.modulate = Color(1.0, 0.84, 0.45) if _run_held else Color.WHITE


func _over_buttons(point: Vector2) -> bool:
	for button in [jump_button, run_button, camera_button]:
		if _point_in(button, point):
			return true
	return false


func _point_in(control: Control, point: Vector2) -> bool:
	return control.get_global_rect().has_point(point)


func _insets(screen: Vector2) -> Vector4:
	var window := DisplayServer.window_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if window.x <= 0 or window.y <= 0 or safe.size.x <= 0:
		return Vector4(screen.y * 0.03, screen.y * 0.03, screen.y * 0.03, screen.y * 0.04)
	var scale_x := screen.x / float(window.x)
	var scale_y := screen.y / float(window.y)
	return Vector4(
		safe.position.x * scale_x,
		safe.position.y * scale_y,
		(window.x - safe.position.x - safe.size.x) * scale_x,
		(window.y - safe.position.y - safe.size.y) * scale_y
	)


func _style_circle(panel: Panel, color: Color, radius: float) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(int(maxf(radius, 1.0)))
	if color.a < 0.5:
		style.border_color = Color(1, 1, 1, 0.35)
		style.set_border_width_all(2)
	panel.add_theme_stylebox_override("panel", style)


func _mark_handled() -> void:
	var viewport := get_viewport()
	if viewport:
		viewport.set_input_as_handled()
