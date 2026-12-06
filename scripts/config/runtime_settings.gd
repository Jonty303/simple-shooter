class_name RuntimeSettings
extends Node

signal refreshed

const SAVE_PATH := "user://m01-settings.json"
const PRESETS: Array[VehiclePreset] = [preload("res://resources/presets/arcade.tres"),
	preload("res://resources/presets/heavy.tres"), preload("res://resources/presets/agile.tres")]
const SESSION_FLAGS := ["god_mode", "freeze_enemies", "disable_attacks", "pause_spawning", "practice_targets"]
const DEFAULTS := {
	"hazards": preload("res://resources/defaults/hazards.tres"),
	"field": preload("res://resources/defaults/field.tres"),
	"enemy": preload("res://resources/defaults/enemy.tres"),
	"enemy_weapon": preload("res://resources/defaults/enemy_weapon.tres"),
	"encounter": preload("res://resources/defaults/encounter.tres"),
	"player": preload("res://resources/defaults/player.tres"),
	"input": preload("res://resources/defaults/input.tres"),
	"weapon": preload("res://resources/defaults/weapon.tres"),
	"lighting": preload("res://resources/defaults/lighting.tres"),
	"camera": preload("res://resources/defaults/camera.tres"),
	"debug": preload("res://resources/defaults/debug.tres"),
}

var hazards: HazardConfig:
	get: return active.hazards
var preset_index := 0
var field: FieldConfig:
	get: return active.field
var enemy: EnemyConfig:
	get: return active.enemy
var enemy_weapon: WeaponConfig:
	get: return active.enemy_weapon
var encounter: EncounterConfig:
	get: return active.encounter
var active: Dictionary
var player: PlayerConfig:
	get: return active.player
var controls: InputConfig:
	get: return active.input
var weapon: WeaponConfig:
	get: return active.weapon
var lighting: ArenaLightingConfig:
	get: return active.lighting
var camera: CameraConfig:
	get: return active.camera
var debug: DebugConfig:
	get: return active.debug


func _init() -> void:
	reset()


func select_preset(index: int) -> void:
	preset_index = index
	if index >= 0:
		PRESETS[index].apply(player, weapon)
	refreshed.emit()


func preset_title() -> String:
	return PRESETS[preset_index].title if preset_index >= 0 else "Custom"


func reset() -> void:
	preset_index = 0
	for section: String in DEFAULTS:
		active[section] = DEFAULTS[section].duplicate()
	refreshed.emit()


# Inspector range hints are shared by the UI and the local JSON validator.
func fields(section: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for field in active[section].get_property_list():
		if field.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and field.usage & PROPERTY_USAGE_EDITOR:
			if section != "enemy_weapon" or field.name != "shots_per_second":
				result.append(field)
	return result


func save_local(path: String = SAVE_PATH) -> String:
	var data := {"version": 6, "preset": preset_title()}
	for section: String in DEFAULTS:
		data[section] = {}
		for field in fields(section):
			if section == "debug" and field.name in SESSION_FLAGS:
				continue
			var value: Variant = active[section].get(field.name)
			data[section][field.name] = value.to_html(false) if value is Color else value
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return "Could not open the settings file for writing."
	file.store_string(JSON.stringify(data, "  "))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK or DirAccess.rename_absolute(path + ".tmp", path) != OK:
		return "Could not save settings."
	return "Settings saved."


func load_local(path: String = SAVE_PATH) -> String:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not data is Dictionary:
		return _invalid()
	var version: Variant = data.get("version")
	if not (version is int or version is float) or version < 1 or version > 6 or version != floor(version):
		return _invalid()
	var loaded := {}
	for section: String in DEFAULTS:
		var legacy: bool = data.version == 1
		if (section == "hazards" and data.version < 6) or (section == "field" and data.version < 5):
			loaded[section] = DEFAULTS[section].duplicate()
			continue
		if (legacy and section in ["enemy", "enemy_weapon", "encounter"]) or (section == "lighting" and data.version < 4):
			loaded[section] = DEFAULTS[section].duplicate()
			continue
		if not data.get(section) is Dictionary:
			return _invalid()
		loaded[section] = DEFAULTS[section].duplicate()
		for field in fields(section):
			if section == "debug" and field.name in SESSION_FLAGS:
				loaded[section].set(field.name, debug.get(field.name))
				continue
			if data.version < 5 and field.name in ["flying_sharks", "show_field_sector"]:
				continue
			if data.version == 2 and section == "encounter" and field.name == "wave_extra":
				loaded[section].wave_extra = 0
				continue
			if legacy and section == "player" and field.name == "max_health":
				continue
			if data.version < 4 and field.name.begins_with("projectile_light_"):
				continue
			var value: Variant = data[section].get(field.name)
			match field.type:
				TYPE_FLOAT, TYPE_INT:
					if not (value is float or value is int):
						return _invalid()
					var bounds: PackedStringArray = field.hint_string.split(",")
					if not is_finite(value) or value < bounds[0].to_float() or value > bounds[1].to_float():
						return _invalid()
					if field.type == TYPE_INT and value != round(value):
						return _invalid()
				TYPE_BOOL:
					if not value is bool:
						return _invalid()
				TYPE_COLOR:
					if not value is String or value.length() != 6 or not value.is_valid_html_color():
						return _invalid()
					value = Color.html(value)
			loaded[section].set(field.name, value)
	active = loaded
	preset_index = -1
	for i in PRESETS.size():
		if data.get("preset", "Custom") == PRESETS[i].title and PRESETS[i].matches(player, weapon):
			preset_index = i
	refreshed.emit()
	return "Settings loaded."


func _invalid() -> String:
	reset()
	return "Missing or incompatible settings. Defaults restored."
