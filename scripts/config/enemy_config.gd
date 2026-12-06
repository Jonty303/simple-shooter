class_name EnemyConfig
extends Resource

@export_range(1, 10000) var max_health: int = 30
@export_range(0.1, 100, 0.1, "suffix:m/s") var move_speed: float = 3.5
@export_range(0.1, 1000, 0.1) var acceleration: float = 20.0
@export_range(0.1, 1000, 0.1) var deceleration: float = 25.0
@export_range(1, 18000, 1, "suffix:°/s") var rotation_speed: float = 540.0
@export_range(0.1, 100, 0.1, "suffix:m") var attack_range: float = 4.0
@export_range(0, 10, 0.01, "suffix:s") var charge_time: float = 0.35
@export_range(0.05, 30, 0.01, "suffix:s") var attack_cooldown: float = 1.5
@export_range(0, 6, 0.1, "suffix:m") var separation_radius: float = 1.5
@export_range(0, 20, 0.1) var separation_strength: float = 2.0
