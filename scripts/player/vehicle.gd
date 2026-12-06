class_name HoverVehicle
extends CharacterBody3D

@onready var controls: VehicleInput = $Input
@onready var hull: Node3D = $HullPivot
@onready var turret: Node3D = $TurretPivot
@onready var weapon: PulseCannon = $TurretPivot/Weapon
@onready var health: HealthComponent = $Health
var settings: RuntimeSettings


func configure(runtime: RuntimeSettings, projectiles: Node3D) -> void:
	settings = runtime
	controls.config = runtime
	weapon.projectiles = projectiles


func _physics_process(delta: float) -> void:
	if settings == null:
		return
	controls.update_gates()
	var camera := get_viewport().get_camera_3d()
	var movement := controls.camera_direction(controls.movement_vector(), camera)
	var tune := settings.player
	var rate := tune.deceleration if movement.is_zero_approx() else tune.acceleration
	velocity = velocity.move_toward(movement * tune.move_speed, rate * delta)
	move_and_slide()
	turn(hull, movement, tune.hull_turn_speed, delta)
	turn(turret, controls.aim_direction(camera, turret.global_position), tune.turret_turn_speed, delta)
	weapon.tick(delta, controls.fire_requested(), settings.weapon, self, settings.debug.show_collisions)


func turn(pivot: Node3D, direction: Vector3, speed: float, delta: float) -> void:
	if not direction.is_zero_approx():
		pivot.rotation.y = rotate_toward(pivot.rotation.y, atan2(-direction.x, -direction.z), deg_to_rad(speed) * delta)


func reset_pose(spawn: Transform3D) -> void:
	global_transform = spawn
	velocity = Vector3.ZERO
	hull.rotation.y = 0
	turret.rotation.y = 0
	reset_physics_interpolation()
