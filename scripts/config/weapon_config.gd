class_name WeaponConfig
extends Resource

@export_range(1, 100) var damage: int = 5
@export_range(0.1, 40.0, 0.1) var shots_per_second: float = 4.0
@export_range(0.1, 100.0, 0.1, "suffix:m/s") var projectile_speed: float = 14.0
@export_range(0.1, 10.0, 0.1, "suffix:s") var projectile_lifetime: float = 2.0
