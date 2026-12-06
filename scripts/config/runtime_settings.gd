class_name RuntimeSettings
extends Node

signal refreshed

const SAVE_PATH := "user://m01-settings.json"
const DEFAULTS := {
	"player": preload("res://resources/defaults/player.tres"),
	"input": preload("res://resources/defaults/input.tres"),
	"weapon": preload("res://resources/defaults/weapon.tres"),
	"camera": preload("res://resources/defaults/camera.tres"),
	"debug": preload("res://resources/defaults/debug.tres"),
}

var active: Dictionary
var player: PlayerConfig:
	get: return active.player
var controls: InputConfig:
	get: return active.input
var weapon: WeaponConfig:
	get: return active.weapon
var camera: CameraConfig:
	get: return active.camera
var debug: DebugConfig:
	get: return active.debug


func _init() -> void:
	reset()


func reset() -> void:
	for section: String in DEFAULTS:
		active[section] = DEFAULTS[section].duplicate()
	refreshed.emit()


# Inspector range hints are shared by the UI and the local JSON validator.
func fields(section: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for field in active[section].get_property_list():
		if field.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and field.usage & PROPERTY_USAGE_EDITOR:
			if field.name not in ["max_health", "god_mode", "freeze_enemies"]:
				result.append(field)
	return result


func save_local(path: String = SAVE_PATH) -> String:
	var data := {"version": 1}
	for section: String in DEFAULTS:
		data[section] = {}
		for field in fields(section):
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
	if not data is Dictionary or data.get("version") != 1:
		return _invalid()
	var loaded := {}
	for section: String in DEFAULTS:
		if not data.get(section) is Dictionary:
			return _invalid()
		loaded[section] = DEFAULTS[section].duplicate()
		for field in fields(section):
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
	refreshed.emit()
	return "Settings loaded."


func _invalid() -> String:
	reset()
	return "Missing or incompatible settings. Defaults restored."
