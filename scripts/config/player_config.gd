class_name PlayerConfig
extends Resource

@export_range(1, 1000) var max_health: int = 100
@export_range(0.1, 150, 0.1, "suffix:m/s") var move_speed: float = 6.0
@export_range(0.1, 1000, 0.5, "suffix:m/s²") var acceleration: float = 25.0
@export_range(0.1, 1000, 0.5, "suffix:m/s²") var deceleration: float = 30.0
@export_range(1, 18000, 10, "suffix:°/s") var hull_turn_speed: float = 540.0
@export_range(1, 36000, 10, "suffix:°/s") var turret_turn_speed: float = 1080.0
