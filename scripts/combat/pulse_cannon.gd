class_name PulseCannon
extends Node3D

## A raised visual muzzle can retain the actor's established gameplay firing plane.
@export var sweep_at_breech_height := false

signal fired
const MAX_PULSES := 1024
const PULSE := preload("res://scenes/combat/pulse.tscn")
@onready var muzzle: Marker3D = $Muzzle
@onready var flash: MeshInstance3D = $Muzzle/Flash
@onready var flash_light: OmniLight3D = $Muzzle/Flash/Light
@onready var base_flash_energy := flash_light.light_energy
var projectiles: Node3D
var effects: Node3D
var shots := 0
var elapsed := INF
var flash_time := 0.0


func tick(delta: float, requested: bool, config: WeaponConfig, source: CollisionObject3D, debug_shapes: bool) -> void:
	flash_time = maxf(0.0, flash_time - delta)
	flash.visible = flash_time > 0.0
	var period := 1.0 / config.shots_per_second
	var was_ready := elapsed >= period
	elapsed += delta
	if not requested:
		elapsed = minf(elapsed, period)
		return
	if elapsed + 0.000001 < period:
		return
	# Preserve the sub-tick remainder at sustained rates, discard idle time.
	elapsed = 0.0 if was_ready else maxf(0.0, elapsed - period)
	fire(config, source, -muzzle.global_basis.z, &"player", debug_shapes)


func fire(config: WeaponConfig, source: CollisionObject3D, heading: Vector3, faction: StringName, debug_shapes: bool) -> void:
	if projectiles.get_child_count() >= MAX_PULSES:
		return
	var angle := deg_to_rad(randf_range(-config.spread, config.spread))
	var direction := heading.rotated(Vector3.UP, angle)
	var pulse: EnergyPulse = PULSE.instantiate()
	projectiles.add_child(pulse)
	pulse.effects = effects
	pulse.faction = faction
	var sweep_offset := global_position.y - muzzle.global_position.y if sweep_at_breech_height else 0.0
	pulse.launch(global_position, muzzle.global_position, direction, config, source, sweep_offset)
	pulse.show_collision(debug_shapes)
	shots += 1
	fired.emit()
	flash_time = 0.055 if config.muzzle_flash_intensity > 0 else 0.0
	flash.visible = flash_time > 0
	flash.scale = Vector3.ONE * config.muzzle_flash_intensity
	flash_light.light_color = config.projectile_colour
	flash_light.light_energy = base_flash_energy * config.muzzle_flash_intensity
