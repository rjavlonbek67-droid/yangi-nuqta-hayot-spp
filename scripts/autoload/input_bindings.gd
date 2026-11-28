extends Node

## One input map for keyboard and the Android controls.
## Virtual buttons inject these same actions, so the player has a single movement path.

func _enter_tree() -> void:
	_bind_key("move_forward", KEY_W)
	_bind_key("move_back", KEY_S)
	_bind_key("move_left", KEY_A)
	_bind_key("move_right", KEY_D)
	_bind_key("jump", KEY_SPACE)
	_bind_key("run", KEY_SHIFT)
	_bind_key("camera_switch", KEY_V)


func _bind_key(action: StringName, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.15)
	else:
		InputMap.action_erase_events(action)
	InputMap.action_set_deadzone(action, 0.15)
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	InputMap.action_add_event(action, event)
