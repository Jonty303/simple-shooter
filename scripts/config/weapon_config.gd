class_name WeaponConfig
extends Resource

@export_range(1, 10000, 1, "suffix:HP") var damage: int = 10
@export_range(0.5, 60, 0.5, "suffix:shots/s") var shots_per_second: float = 4.0
@export_range(0.5, 500, 0.5, "suffix:m/s") var projectile_speed: float = 18.0
@export_range(0.1, 10, 0.1, "suffix:s") var projectile_lifetime: float = 2.0
@export_range(0.02, 0.5, 0.01, "suffix:m") var collision_radius: float = 0.10
@export_range(0.25, 3, 0.05, "suffix:×") var visual_scale: float = 1.0
@export_range(0, 45, 0.5, "suffix:°") var spread: float = 0.0
@export_range(0, 3, 0.1) var muzzle_flash_intensity: float = 1.0
@export var projectile_colour: Color = Color(0.0, 0.95, 1.0)
