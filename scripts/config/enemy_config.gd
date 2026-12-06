class_name EnemyConfig
extends Resource

@export_range(1, 1000) var max_health: int = 20
@export_range(0.1, 30.0, 0.1, "suffix:m/s") var move_speed: float = 3.0
@export_range(0.1, 30.0, 0.1, "suffix:m") var attack_range: float = 4.0
@export_range(1, 100) var attack_damage: int = 10
@export_range(0.0, 10.0, 0.05, "suffix:s") var charge_time: float = 0.5
@export_range(0.1, 10.0, 0.1, "suffix:s") var attack_cooldown: float = 1.5
