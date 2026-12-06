class_name FieldConfig
extends Resource

@export_range(0, 60, 0.1, "suffix:m") var charge_distance := 4.0
@export_range(0, 20, 0.01, "suffix:s") var charge_duration := 0.5
@export var hold_charge := true
@export_range(0, 4, 0.05, "suffix:×") var charging_speed := 1.0
@export var track_charging := true
@export_range(0.05, 30, 0.05, "suffix:m") var field_range := 2.0
@export_range(1, 180, 1, "suffix:°") var field_angle := 100.0
@export_range(0.01, 20, 0.01, "suffix:s") var discharge_duration := 0.6
@export_range(0, 4, 0.05, "suffix:×") var discharge_speed := 0.0
@export var track_discharge := false
@export_range(0, 2000, 0.5, "suffix:HP/s") var damage_per_second := 20.0
@export_range(0.01, 5, 0.01, "suffix:s") var tick_interval := 0.1
@export_range(0, 30, 0.05, "suffix:s") var recovery_duration := 1.0
@export_range(0, 4, 0.05, "suffix:×") var recovery_speed := 1.0
@export var charge_colour := Color(1.0, 0.46, 0.07)
@export var field_colour := Color(1.0, 0.59, 0.10)
@export_range(0, 5, 0.05) var idle_intensity := 0.25
@export_range(0, 5, 0.05) var charge_intensity := 1.4
@export_range(0, 5, 0.05) var discharge_intensity := 2.0
@export_range(0, 1, 0.01) var field_opacity := 0.32
@export_range(0, 12, 1) var arc_density := 5
@export var show_warning := true
@export var show_effects := true
