class_name HazardConfig
extends Resource

@export var hazards_enabled := true
@export var turrets_enabled := true
@export var mines_enabled := true
@export var chain_reactions := true
@export_range(1, 500, 1) var static_health: int = 40
@export_range(1, 32, 0.1) var static_detection: float = 10
@export_range(1, 32, 0.1) var static_range: float = 10
@export_range(0.1, 20, 0.1) var static_turn_speed: float = 4
@export_range(0.1, 10, 0.1) var static_interval: float = 1.2
@export_range(1, 80, 0.5) var static_pulse_speed: float = 10
@export_range(1, 100, 1) var static_damage: int = 8
@export_range(1, 6, 1) var static_burst: int = 1
@export_range(1, 500, 1) var popup_health: int = 30
@export_range(1, 32, 0.1) var popup_activation: float = 8
@export_range(1, 32, 0.1) var popup_range: float = 9
@export_range(0.1, 20, 0.1) var popup_turn_speed: float = 5
@export_range(0.1, 10, 0.1) var popup_interval: float = 1
@export_range(1, 80, 0.5) var popup_pulse_speed: float = 10
@export_range(1, 100, 1) var popup_damage: int = 6
@export_range(0.1, 5, 0.05) var rise_time: float = 0.5
@export_range(0.1, 5, 0.05) var lower_time: float = 0.5
@export_range(0, 10, 0.1) var retract_delay: float = 2
@export_range(0, 5, 0.05) var arming_delay: float = 0.5
@export_range(0.25, 5, 0.05) var trigger_radius: float = 1
@export_range(0, 3, 0.05) var fuse_time: float = 0.1
@export_range(0.25, 8, 0.1) var blast_radius: float = 2
@export_range(1, 200, 1) var mine_damage: int = 20
@export_range(0.25, 8, 0.1) var chain_radius: float = 2.5
@export var turret_friendly_fire := false
@export var enemy_triggers_mines := true
@export var damage_enemies := true
@export var damage_player := true
