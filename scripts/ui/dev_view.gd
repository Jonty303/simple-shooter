extends CanvasLayer

const WINDOW_SIZES: Array[Vector2i] = [
	Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080)
]
const SECTIONS := ["presets", "player", "weapon", "input", "enemy", "enemy_weapon", "encounter", "camera", "statistics", "debug", "lighting", "field", "hazards"]
const LABELS := {"field_angle": "Total field angle", "tick_interval": "Damage tick interval", "sun_energy": "Sun brightness", "sun_colour": "Sun colour", "sun_azimuth": "Sun direction (azimuth)",
	"ambient_energy": "Ambient fill", "shadows_enabled": "Cast arena shadows", "shadow_opacity": "Shadow strength",
	"projectile_light_energy": "Projectile light brightness", "projectile_colour": "Projectile and light colour",
	"batch_size": "Base wave size", "wave_extra": "Maximum extra drones per wave",
	"spawn_interval": "Time between waves", "charge_time": "Attack wind-up", "attack_cooldown": "Minimum shot interval",
	"enemy_count": "Scheduled enemies (next encounter)", "initial_delay": "Initial delay (next encounter)","move_speed": "Maximum speed", "shots_per_second": "Fire rate",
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
var vehicle_menu := OptionButton.new()
var scroll := ScrollContainer.new()
var page_stack := VBoxContainer.new()
var results := PanelContainer.new()
var result_heading := Label.new()
var result_text := Label.new()
var result_restart := Button.new()
var selector := OptionButton.new()
var pages: Array[VBoxContainer] = []
var inputs := {}
var labels := {}
var status := Label.new()
var telemetry := Label.new()
var hud := Label.new()
var refresh_in := 0.0
var window_menu := MenuButton.new()


func setup(world: Node) -> void:
	arena = world
	config = arena.settings
	toggle.toggled.connect(_toggle_panel)
	rows.add_child(selector)
	selector.custom_minimum_size.y = 44
	rows.add_child(scroll)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(page_stack)
	page_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var titles := {"field": "Flying Shark field", "lighting": "Arena lighting", "presets": "Vehicle presets", "weapon": "Player weapon", "encounter": "Spawning", "statistics": "Combat statistics"}
	for section: String in SECTIONS:
		if section == "hazards" and not arena.has_node("Hazards"):
			continue
		selector.add_item(titles.get(section, section.capitalize()))
		var page := VBoxContainer.new()
		pages.append(page)
		page_stack.add_child(page)
		page.visible = pages.size() == 1
		if section == "presets":
			page.add_child(vehicle_menu)
			for preset in RuntimeSettings.PRESETS:
				vehicle_menu.add_item(preset.title)
			vehicle_menu.add_item("Custom")
			vehicle_menu.item_selected.connect(_select_vehicle)
			continue
		if section == "statistics":
			page.add_child(telemetry)
			_button(page, "Reset combat statistics", arena.debug_action.bind("statistics"))
			continue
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
		if section == "encounter":
			var current := Label.new()
			current.name = "ActiveArchetype"
			page.add_child(current)
		if section == "debug":
			var reference := CheckButton.new()
			reference.text = "Show primitive reference vehicle"
			reference.toggled.connect(arena.player.get_node("Visuals").show_reference)
			page.add_child(reference)
			_button(page, "Spawn one enemy", arena.debug_action.bind("spawn", 1))
			_button(page, "Spawn ten enemies", arena.debug_action.bind("spawn", 10))
			_button(page, "Eliminate active enemies", arena.debug_action.bind("eliminate"))
			_button(page, "Restore player health", arena.debug_action.bind("restore"))
			_button(page, "Reset target statistics", arena.reset_targets)
			_button(page, "Clear active projectiles", arena.debug_action.bind("clear"))
			_button(page, "Reset player position", arena.debug_action.bind("position"))
			_button(page, "Restart arena", arena.restart)
	selector.item_selected.connect(_show_page)
	rows.add_child(HSeparator.new())
	var actions := HBoxContainer.new()
	rows.add_child(actions)
	_button(actions, "Save", func(): status.text = config.save_local())
	_button(actions, "Load", _load_settings)
	_button(actions, "Defaults", _defaults)
	rows.add_child(status)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	$Controls.add_child(hud)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_results()
	arena.outcome_changed.connect(_on_outcome_changed)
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
	if key == "max_health":
		title += " (next encounter)" if section == "player" else " (new enemies)"
	var id := section + "." + key
	var widget: Control
	match field.type:
		TYPE_BOOL:
			if key == "flying_sharks":
				var label := Label.new()
				label.text = "Enemy on next encounter restart"
				page.add_child(label)
				var menu := OptionButton.new()
				menu.add_item("Flying Shark — energy field")
				menu.add_item("Assault Drone — projectiles")
				menu.item_selected.connect(func(i: int): _set_value(i == 0, section, key))
				page.add_child(menu)
				inputs[id] = menu
				return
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
			labels[id] = [label, title, unit]
			var line := HBoxContainer.new()
			page.add_child(line)
			var slider := HSlider.new()
			line.add_child(slider)
			slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			slider.min_value = parts[0].to_float()
			slider.max_value = parts[1].to_float()
			slider.step = parts[2].to_float() if parts.size() > 2 else 1.0
			slider.custom_minimum_size.y = 32
			var number := SpinBox.new()
			line.add_child(number)
			number.custom_minimum_size.x = 135
			slider.share(number)
			slider.value_changed.connect(_set_value.bind(section, key))
			widget = slider
	if widget.get_parent() == null:
		page.add_child(widget)
	inputs[id] = widget


func _set_value(value: Variant, section: String, key: String) -> void:
	if (section == "player" and key in VehiclePreset.MOVEMENT) or (section == "weapon" and key in VehiclePreset.WEAPON):
		config.preset_index = -1
		vehicle_menu.select(RuntimeSettings.PRESETS.size())
	var gameplay_setting := section in ["player", "weapon", "enemy", "enemy_weapon", "encounter", "input", "hazards"] and not key.begins_with("projectile_light_")
	if section == "field" and key in ["charge_distance", "charge_duration", "hold_charge", "charging_speed", "track_charging", "field_range", "field_angle", "discharge_duration", "discharge_speed", "track_discharge", "damage_per_second", "tick_interval", "recovery_duration", "recovery_speed"]:
		gameplay_setting = true
	if gameplay_setting or key in RuntimeSettings.SESSION_FLAGS:
		arena.mark_assisted()
	config.active[section].set(key, value)
	_update_label(section + "." + key, value)
	arena.apply_settings()


func _update_label(key: String, _value: Variant) -> void:
	if labels.has(key):
		var entry: Array = labels[key]
		entry[0].text = entry[1] if entry[2].is_empty() else "%s  (%s)" % [entry[1], entry[2]]


func _refresh_fields() -> void:
	vehicle_menu.select(config.preset_index if config.preset_index >= 0 else RuntimeSettings.PRESETS.size())
	for section: String in RuntimeSettings.DEFAULTS:
		for field in config.fields(section):
			var key: String = field.name
			var value: Variant = config.active[section].get(key)
			var id := section + "." + key
			if not inputs.has(id):
				continue
			var control: Control = inputs[id]
			if control is OptionButton:
				control.select(0 if value else 1)
			elif control is Range:
				control.set_value_no_signal(value)
			elif control is CheckButton:
				control.set_pressed_no_signal(value)
			elif control is ColorPickerButton:
				control.color = value
			_update_label(id, value)


func _reset_camera() -> void:
	config.active.camera = RuntimeSettings.DEFAULTS.camera.duplicate()
	config.refreshed.emit()


func _select_vehicle(index: int) -> void:
	arena.mark_assisted()
	config.select_preset(index if index < RuntimeSettings.PRESETS.size() else -1)

func _load_settings() -> void:
	arena.mark_assisted()
	status.text = config.load_local()

func _defaults() -> void:
	arena.mark_assisted()
	config.reset()
	status.text = "Defaults restored."

func _build_results() -> void:
	add_child(results)
	results.theme = $Controls.theme
	results.add_theme_stylebox_override("panel", panel.get_theme_stylebox("panel"))
	results.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	results.grow_horizontal = Control.GROW_DIRECTION_BOTH
	results.grow_vertical = Control.GROW_DIRECTION_BOTH
	var box := VBoxContainer.new()
	results.add_child(box)
	result_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_heading.add_theme_font_size_override("font_size", 40)
	box.add_child(result_heading)
	result_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_text.add_theme_font_size_override("font_size", 24)
	box.add_child(result_text)
	box.add_child(result_restart)
	result_restart.text = "Restart encounter"
	result_restart.pressed.connect(arena.restart)
	_button(box, "Developer settings", func(): toggle.button_pressed = true)
	results.hide()

func _on_outcome_changed() -> void:
	if arena.state == arena.State.RUNNING:
		paused_by_menu = false
		_sync_pause()
	_show_outcome()

func _show_outcome() -> void:
	results.visible = not arena.final_summary.is_empty() and not panel.visible
	result_heading.text = arena.final_summary.get_slice("\n", 0)
	result_text.text = arena.final_summary.trim_prefix(result_heading.text + "\n")
	if results.visible:
		result_restart.grab_focus()

func _show_page(index: int) -> void:
	scroll.scroll_vertical = 0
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
	_show_outcome()
	_sync_pause()
	if open:
		_refresh_window()
		selector.grab_focus()
	else:
		toggle.release_focus()


func _sync_pause() -> void:
	get_tree().paused = panel.visible or paused_by_menu
	arena.player.controls.suspend()


func _process(delta: float) -> void:
	refresh_in -= delta
	if arena == null or refresh_in > 0:
		return
	refresh_in = 0.1
	var active_label := pages[SECTIONS.find("encounter")].get_node("ActiveArchetype") as Label
	active_label.text = "Current encounter: " + ("Flying Shark" if arena.spawner.archetype == DroneSpawner.SHARK else "Assault Drone")
	var debug := config.debug
	var count := "Velocity %s m/s\nAim input %s\nProjectiles %d   Shots %d   Hits %d" % [
		arena.player.velocity.snapped(Vector3.ONE * 0.1), arena.player.controls.aim_source,
		arena.projectiles.get_child_count(), arena.player.weapon.shots, arena.hits()]
	var shots_needed := ceili(float(config.enemy.max_health) / config.weapon.damage)
	telemetry.text = "HP  %d / %d   ·   %.1f s\n%s\n%s\nTheoretical DPS  %.1f\nShots to destroy drone  %d\nTime to kill  %.2f s" % [
		arena.player.health.current, arena.player.health.maximum, arena.stats.elapsed,
		arena.combat_summary(), count, config.weapon.damage * config.weapon.shots_per_second,
		shots_needed, (shots_needed - 1) / config.weapon.shots_per_second]
	var lines := PackedStringArray()
	if not panel.visible and not results.visible:
		lines.append("HP  %d / %d  (%d%%)     Remaining  %d     Active  %d     %.1f s" % [
			arena.player.health.current, arena.player.health.maximum, roundi(arena.player.health.fraction * 100),
			arena.remaining(), arena.active_count, arena.stats.elapsed])
	if paused_by_menu and not panel.visible:
		lines.append("Paused · Esc / Start to resume")
	if debug.show_fps:
		lines.append("%d FPS" % Engine.get_frames_per_second())
	if debug.show_stats and not panel.visible:
		lines.append(count)
	hud.text = "\n".join(lines)
	hud.visible = not lines.is_empty()


func _refresh_window() -> void:
	scroll.custom_minimum_size.y = clampf(get_viewport().get_visible_rect().size.y - 300, 120, 675)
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
