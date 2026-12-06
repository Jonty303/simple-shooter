class_name ArenaLightingConfig
extends Resource

@export_range(0, 4, 0.05) var sun_energy: float = 1.2
@export var sun_colour: Color = Color(1, 0.95, 0.85)
@export_range(10, 85, 1, "suffix:°") var sun_elevation: float = 42.0
@export_range(-180, 180, 1, "suffix:°") var sun_azimuth: float = -135.0
@export var shadows_enabled: bool = true
@export_range(0, 1, 0.05) var shadow_opacity: float = 1.0
@export_range(0, 2, 0.05) var ambient_energy: float = 0.4
