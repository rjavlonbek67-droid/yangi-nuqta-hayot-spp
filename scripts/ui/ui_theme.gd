class_name UiTheme
extends Object

static var _theme: Theme


static func build() -> Theme:
	if _theme != null:
		return _theme
	var theme := Theme.new()
	var normal := _button_box(Color(0.122, 0.416, 0.345, 1.0))
	var hover := _button_box(Color(0.165, 0.522, 0.435, 1.0))
	var pressed := _button_box(Color(0.086, 0.306, 0.255, 1.0))
	var disabled := _button_box(Color(0.16, 0.2, 0.2, 0.7))
	var font := Color(0.96, 0.97, 0.95)
	for kind in ["Button", "OptionButton"]:
		theme.set_stylebox("normal", kind, normal)
		theme.set_stylebox("hover", kind, hover)
		theme.set_stylebox("pressed", kind, pressed)
		theme.set_stylebox("disabled", kind, disabled)
		theme.set_stylebox("focus", kind, hover)
		theme.set_color("font_color", kind, font)
		theme.set_color("font_hover_color", kind, font)
		theme.set_color("font_pressed_color", kind, font)
		theme.set_color("font_disabled_color", kind, Color(1, 1, 1, 0.4))
		theme.set_font_size("font_size", kind, 20)
	theme.set_color("font_color", "Label", Color(0.93, 0.95, 0.94))
	theme.set_font_size("font_size", "Label", 18)
	theme.set_color("font_color", "CheckBox", font)
	theme.set_color("font_hover_color", "CheckBox", Color.WHITE)
	theme.set_font_size("font_size", "CheckBox", 18)
	var slider := StyleBoxFlat.new()
	slider.bg_color = Color(1, 1, 1, 0.14)
	slider.set_corner_radius_all(6)
	slider.content_margin_top = 8
	slider.content_margin_bottom = 8
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.91, 0.76, 0.4, 0.95)
	fill.set_corner_radius_all(6)
	theme.set_stylebox("slider", "HSlider", slider)
	theme.set_stylebox("grabber_area", "HSlider", fill)
	theme.set_stylebox("grabber_area_highlight", "HSlider", fill)
	_theme = theme
	return theme


static func panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.09, 0.1, 0.94)
	style.border_color = Color(0.83, 0.68, 0.36, 0.85)
	style.set_border_width_all(1)
	style.set_corner_radius_all(18)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 26
	style.content_margin_bottom = 26
	return style


static func make_button(text: String, min_size: Vector2 = Vector2(300, 52)) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = min_size
	button.focus_mode = Control.FOCUS_NONE
	return button


static func _button_box(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(10)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style
