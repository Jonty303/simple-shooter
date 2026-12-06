class_name EncounterConfig
extends Resource

const ACTIVE_LIMIT := 128
@export_range(1, 10000) var enemy_count: int = 30
@export_range(0, 60, 0.1, "suffix:s") var initial_delay: float = 2.0
@export_range(0.05, 30, 0.05, "suffix:s") var spawn_interval: float = 3.5
@export_range(1, 128) var batch_size: int = 4
@export_range(0, 127) var wave_extra: int = 1
@export_range(1, 128) var max_active: int = 15
@export_range(0.1, 100, 0.1, "suffix:m/s") var entry_speed: float = 3.5
@export var flying_sharks := true
