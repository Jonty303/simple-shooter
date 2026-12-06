extends CanvasLayer

const FixedCamera = preload("res://scripts/arena/fixed_camera.gd")
const WINDOW_SIZES: Array[Vector2i] = [
	Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)
]

@onready var camera: FixedCamera = $"../Camera"
@onready var window := get_window()
@onready var panel: PanelContainer = %Panel
@onready var toggle: Button = %Toggle
@onready var elevation: HSlider = %Elevation
@onready var zoom: HSlider = %Zoom
@onready var scale_slider: HSlider = %RenderScale
@onready var window_menu: MenuButton = %WindowSize


func _ready() -> void:
	elevation.value = camera.config.elevation_degrees
	zoom.value = camera.config.orthographic_size
	scale_slider.value = window.scaling_3d_scale * 100.0
	elevation.value_changed.connect(_camera_changed)
	zoom.value_changed.connect(_camera_changed)
	scale_slider.value_changed.connect(_scale_changed)
	%ResetCamera.pressed.connect(_reset_camera)
	toggle.toggled.connect(_toggle_panel)
	for dimensions in WINDOW_SIZES:
		window_menu.get_popup().add_item("%d × %d" % [dimensions.x, dimensions.y])
	window_menu.get_popup().id_pressed.connect(_resize_window)
	window.size_changed.connect(_refresh_window)
	_camera_changed(0.0)
	_scale_changed(scale_slider.value)
	_refresh_window()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_dev_panel"):
		toggle.button_pressed = not toggle.button_pressed
		get_viewport().set_input_as_handled()


func _toggle_panel(open: bool) -> void:
	panel.visible = open
	if open:
		_refresh_window()
		elevation.grab_focus()
	else:
		toggle.grab_focus()


func _camera_changed(_value: float) -> void:
	camera.set_view(elevation.value, zoom.value)
	%AngleLabel.text = "Elevation   %.1f°" % elevation.value
	%ZoomLabel.text = "View height   %.1f m" % zoom.value


func _reset_camera() -> void:
	elevation.set_value_no_signal(camera.config.elevation_degrees)
	zoom.set_value_no_signal(camera.config.orthographic_size)
	_camera_changed(0.0)


func _scale_changed(percent: float) -> void:
	window.scaling_3d_scale = percent / 100.0
	%ScaleLabel.text = "3D render scale   %d%%" % roundi(percent)


func _refresh_window() -> void:
	window_menu.text = "Window   %d × %d" % [window.size.x, window.size.y]
	window_menu.disabled = not OS.has_feature("windows") or Engine.is_embedded_in_editor() or window.mode != Window.MODE_WINDOWED
	if window_menu.disabled:
		return
	var available := DisplayServer.screen_get_usable_rect(window.current_screen).size
	var decorations := window.get_size_with_decorations() - window.size
	for i in WINDOW_SIZES.size():
		var outer := WINDOW_SIZES[i] + decorations
		window_menu.get_popup().set_item_disabled(i, outer.x > available.x or outer.y > available.y)


func _resize_window(id: int) -> void:
	window.size = WINDOW_SIZES[id]
	window.move_to_center()
