extends Node3D

@onready var settings: RuntimeSettings = $Settings
@onready var player: HoverVehicle = $Player
@onready var projectiles: Node3D = $Projectiles
@onready var targets: Node3D = $Targets
@onready var effects: Node3D = $Effects
var collision_overlays: Array[MeshInstance3D] = []


func _ready() -> void:
	player.configure(settings, projectiles)
	player.weapon.effects = effects
	reset_player()
	$DevView.setup(self)
	settings.refreshed.connect(apply_settings)
	apply_settings()


func apply_settings() -> void:
	$Camera.set_view(settings.camera.elevation_degrees, settings.camera.orthographic_size)
	get_window().scaling_3d_scale = settings.debug.render_scale / 100.0
	if settings.debug.show_collisions and collision_overlays.is_empty():
		for collider: CollisionShape3D in find_children("*", "CollisionShape3D", true, false):
			var overlay := MeshInstance3D.new()
			overlay.mesh = collider.shape.get_debug_mesh()
			collider.add_child(overlay)
			collision_overlays.append(overlay)
	for overlay in collision_overlays:
		overlay.visible = settings.debug.show_collisions
	for pulse: EnergyPulse in projectiles.get_children():
		pulse.show_collision(settings.debug.show_collisions)


func reset_player() -> void:
	player.reset_pose($PlayerSpawn.global_transform)


func reset_targets() -> void:
	for target: PracticeTarget in targets.get_children():
		target.reset_stats()


func clear_projectiles() -> void:
	for container: Node3D in [projectiles, effects]:
		for child in container.get_children():
			container.remove_child(child)
			child.queue_free()


func restart() -> void:
	clear_projectiles()
	reset_player()
	reset_targets()
	player.weapon.shots = 0
	player.weapon.elapsed = INF
	player.weapon.flash_time = 0.0
	player.weapon.flash.hide()
	player.controls.suspend()


func hits() -> int:
	var count := 0
	for target: PracticeTarget in targets.get_children():
		count += target.hits
	return count
