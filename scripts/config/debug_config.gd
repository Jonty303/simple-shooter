class_name DebugConfig
extends Resource

@export var disable_attacks := false
@export var pause_spawning := false
@export var practice_targets := false
@export var god_mode: bool = false
@export var freeze_enemies: bool = false
@export var show_fps: bool = false
@export var show_stats: bool = false
@export var show_collisions: bool = false
@export_range(50, 100, 5, "suffix:%") var render_scale: float = 100.0
@export var show_field_sector := false
