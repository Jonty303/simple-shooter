extends CanvasLayer

const WINDOW_SIZES: Array[Vector2i] = [
	Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)
]
const SECTIONS := ["player", "input", "weapon", "camera", "debug"]
const LABELS := {"move_speed": "Maximum speed", "shots_per_second": "Fire rate",
	"spread": "Maximum spread", "orthographic_size": "View height", "elevation_degrees": "Elevation",
	"automatic_stick_fire": "Automatic right-stick fire", "visual_scale": "Projectile visual scale",
	"show_stats": "Show telemetry in arena", "render_scale": "3D render scale"}

@onready var panel: PanelContainer = %Panel
@onready var toggle: Button = %Toggle
@onready var rows: VBoxContainer = $Controls/Panel/Rows
@onready var window := get_window()
var arena: Node
var config: RuntimeSettings
var paused_by_menu := false
var selector := OptionButton.new()
var pages: Array[VBoxContainer] = []
var inputs := {}
var labels := {}
var status := Label.new()
var telemetry := Label.new()
var hud := Label.new()
var window_menu := MenuButton.new()


func setup(world: Node) -> void:
	arena = world
	config = arena.settings
	toggle.toggled.connect(_toggle_panel)
	rows.add_child(selector)
	selector.custom_minimum_size.y = 44
	for section: String in SECTIONS:
		selector.add_item(section.capitalize())
		var page := VBoxContainer.new()
		pages.append(page)
		rows.add_child(page)
		page.visible = pages.size() == 1
		for field in config.fields(section):
			if field.name == "render_scale":
				continue
			_add_field(page, section, field)
		if section == "camera":
			_button(page, "Reset camera", _reset_camera)
			for field in config.fields("debug"):
				if field.name == "render_scale":
					_add_field(page, "debug", field)
			page.add_child(window_menu)
			for dimensions in WINDOW_SIZES:
				window_menu.get_popup().add_item("%d × %d" % [dimensions.x, dimensions.y])
			window_menu.get_popup().id_pressed.connect(_resize_window)
		if section == "debug":
			page.add_child(telemetry)
			_button(page, "Reset target statistics", arena.reset_targets)
			_button(page, "Clear active projectiles", arena.clear_projectiles)
			_button(page, "Reset player position", arena.reset_player)
			_button(page, "Restart arena", arena.restart)
	selector.item_selected.connect(_show_page)
	rows.add_child(HSeparator.new())
	var actions := HBoxContainer.new()
	rows.add_child(actions)
	_button(actions, "Save", func(): status.text = config.save_local())
	_button(actions, "Load", func(): status.text = config.load_local())
	_button(actions, "Defaults", func(): config.reset(); status.text = "Defaults restored.")
	rows.add_child(status)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	$Controls.add_child(hud)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.size_changed.connect(_refresh_window)
	config.refreshed.connect(_refresh_fields)
	_refresh_fields()
	_refresh_window()


func _button(parent: Control, title: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 38
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(button)
	button.pressed.connect(callback)


func _add_field(page: VBoxContainer, section: String, field: Dictionary) -> void:
	var key: String = field.name
	var title: String = LABELS.get(key, key.capitalize())
	var widget: Control
	match field.type:
		TYPE_BOOL:
			var checkbox := CheckButton.new()
			checkbox.text = title
			checkbox.toggled.connect(_set_value.bind(section, key))
			widget = checkbox
		TYPE_COLOR:
			var picker := ColorPickerButton.new()
			picker.edit_alpha = false
			var label := Label.new()
			label.text = title
			page.add_child(label)
			picker.custom_minimum_size.y = 40
			picker.color_changed.connect(_set_value.bind(section, key))
			widget = picker
		_:
			var parts: PackedStringArray = field.hint_string.split(",")
			var unit := ""
			for part in parts:
				if part.strip_edges().begins_with("suffix:"):
					unit = part.strip_edges().trim_prefix("suffix:")
			if key == "elevation_degrees":
				unit = "°"
			var label := Label.new()
			page.add_child(label)
			labels[key] = [label, title, unit]
			var slider := HSlider.new()
			slider.min_value = parts[0].to_float()
			slider.max_value = parts[1].to_float()
			slider.step = parts[2].to_float() if parts.size() > 2 else 1.0
			slider.custom_minimum_size.y = 32
			slider.value_changed.connect(_set_value.bind(section, key))
			widget = slider
	page.add_child(widget)
	inputs[key] = widget


func _set_value(value: Variant, section: String, key: String) -> void:
	config.active[section].set(key, value)
	_update_label(key, value)
	arena.apply_settings()


func _update_label(key: String, value: Variant) -> void:
	if labels.has(key):
		var entry: Array = labels[key]
		entry[0].text = "%s    %s %s" % [entry[1], str(snappedf(value, 0.01)), entry[2]]


func _refresh_fields() -> void:
	for section: String in SECTIONS:
		for field in config.fields(section):
			var key: String = field.name
			var value: Variant = config.active[section].get(key)
			var control: Control = inputs[key]
			if control is Range:
				control.set_value_no_signal(value)
			elif control is CheckButton:
				control.set_pressed_no_signal(value)
			elif control is ColorPickerButton:
				control.color = value
			_update_label(key, value)


func _reset_camera() -> void:
	config.active.camera = RuntimeSettings.DEFAULTS.camera.duplicate()
	config.refreshed.emit()


func _show_page(index: int) -> void:
	for i in pages.size():
		pages[i].visible = i == index


func _input(event: InputEvent) -> void:
	if arena == null:
		return
	if event.is_action_pressed("toggle_dev_panel"):
		toggle.button_pressed = not toggle.button_pressed
	elif event.is_action_pressed("pause"):
		if panel.visible:
			toggle.button_pressed = false
		else:
			paused_by_menu = not paused_by_menu
			_sync_pause()
	elif event.is_action_pressed("restart") and not panel.visible:
		arena.restart()
	else:
		return
	get_viewport().set_input_as_handled()


func _toggle_panel(open: bool) -> void:
	panel.visible = open
	_sync_pause()
	if open:
		_refresh_window()
		selector.grab_focus()
	else:
		toggle.release_focus()


func _sync_pause() -> void:
	get_tree().paused = panel.visible or paused_by_menu
	arena.player.controls.suspend()


func _process(_delta: float) -> void:
	if arena == null:
		return
	var debug := config.debug
	var count := "Velocity %s m/s\nAim input %s\nProjectiles %d   Shots %d   Hits %d" % [
		arena.player.velocity.snapped(Vector3.ONE * 0.1), arena.player.controls.aim_source,
		arena.projectiles.get_child_count(), arena.player.weapon.shots, arena.hits()]
	telemetry.text = count
	var lines := PackedStringArray()
	if paused_by_menu and not panel.visible:
		lines.append("Paused · Esc / Start to resume")
	if debug.show_fps:
		lines.append("%d FPS" % Engine.get_frames_per_second())
	if debug.show_stats and not panel.visible:
		lines.append(count)
	hud.text = "\n".join(lines)
	hud.visible = not lines.is_empty()


func _refresh_window() -> void:
	window_menu.text = "Window   %d × %d" % [window.size.x, window.size.y]
	window_menu.disabled = not (OS.has_feature("windows") or OS.has_feature("linux")) or Engine.is_embedded_in_editor() or window.mode != Window.MODE_WINDOWED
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
