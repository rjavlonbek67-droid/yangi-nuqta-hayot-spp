class_name GameUI
extends CanvasLayer

signal camera_switch_requested
signal cancel_requested

var hud: Hud
var mobile: MobileControls
var pause_menu: PauseMenu
var settings_panel: SettingsPanel


func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	set_process(true)
	layer = 10
	hud = Hud.new()
	hud.name = "Hud"
	add_child(hud)
	mobile = MobileControls.new()
	mobile.name = "MobileControls"
	add_child(mobile)
	pause_menu = PauseMenu.new()
	pause_menu.name = "PauseMenu"
	add_child(pause_menu)
	settings_panel = SettingsPanel.new()
	add_child(settings_panel)
	hud.camera_switch_pressed.connect(func() -> void: camera_switch_requested.emit())
	mobile.camera_switch_pressed.connect(func() -> void: camera_switch_requested.emit())
	hud.pause_pressed.connect(func() -> void: cancel_requested.emit())


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("ui_cancel"):
		cancel_requested.emit()
	if not get_tree().paused and Input.is_action_just_pressed("camera_switch"):
		camera_switch_requested.emit()
