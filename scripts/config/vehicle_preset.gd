class_name VehiclePreset
extends Resource

@export var title: String
@export var movement: PlayerConfig
@export var cannon: WeaponConfig

const MOVEMENT := ["move_speed", "acceleration", "deceleration", "hull_turn_speed", "turret_turn_speed"]
const WEAPON := ["damage", "shots_per_second", "projectile_speed"]

func apply(player: PlayerConfig, weapon: WeaponConfig) -> void:
	for key in MOVEMENT:
		player.set(key, movement.get(key))
	for key in WEAPON:
		weapon.set(key, cannon.get(key))

func matches(player: PlayerConfig, weapon: WeaponConfig) -> bool:
	for key in MOVEMENT:
		if not is_equal_approx(movement.get(key), player.get(key)):
			return false
	for key in WEAPON:
		if not is_equal_approx(cannon.get(key), weapon.get(key)):
			return false
	return true
