class_name EncounterConfig
extends Resource

@export_range(1, 200) var enemy_count: int = 8
@export_range(0.1, 30.0, 0.1, "suffix:s") var spawn_interval: float = 1.0
@export_range(0.1, 30.0, 0.1, "suffix:m/s") var entry_speed: float = 4.0
