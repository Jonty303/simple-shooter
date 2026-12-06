class_name PlayerConfig
extends Resource

@export_range(1, 1000) var max_health: int = 100
@export_range(0.1, 30.0, 0.1, "suffix:m/s") var move_speed: float = 8.0
@export_range(1.0, 1440.0, 1.0, "suffix:deg/s") var hull_turn_speed: float = 360.0
@export_range(1.0, 1440.0, 1.0, "suffix:deg/s") var turret_turn_speed: float = 720.0
