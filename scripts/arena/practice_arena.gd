extends Node3D

signal outcome_changed
enum State { READY, RUNNING, VICTORY, DEFEAT }
@onready var settings: RuntimeSettings = $Settings
@onready var player: HoverVehicle = $Player
@onready var projectiles: Node3D = $Projectiles
@onready var targets: Node3D = $Targets
@onready var effects: Node3D = $Effects
@onready var enemies: Node3D = $Enemies
@onready var spawner: DroneSpawner = $Spawner
var collision_overlays: Array[MeshInstance3D] = []
var state := State.READY
var stats := CombatStatistics.new()
var next_field_feedback := 0.0
var generation := 0
var active_count := 0
var final_summary := ""

func _ready() -> void:
	player.configure(settings, projectiles)
	player.weapon.effects = effects
	player.weapon.fired.connect(func(): stats.player_shots += 1)
	player.health.damaged.connect(_damage)
	player.health.died.connect(_player_died)
	spawner.spawned.connect(_spawned)
	settings.refreshed.connect(apply_settings)
	$DevView.setup(self)
	restart()
	apply_settings()

func _physics_process(delta: float) -> void:
	if state == State.RUNNING:
		stats.elapsed += delta

func apply_settings() -> void:
	var sun: DirectionalLight3D = $KeyLight
	sun.rotation_degrees = Vector3(-settings.lighting.sun_elevation, settings.lighting.sun_azimuth, 0)
	sun.light_energy = settings.lighting.sun_energy
	sun.light_color = settings.lighting.sun_colour
	sun.shadow_enabled = settings.lighting.shadows_enabled
	sun.shadow_opacity = settings.lighting.shadow_opacity
	$Environment.environment.ambient_light_energy = settings.lighting.ambient_energy
	$Camera.set_view(settings.camera.elevation_degrees, settings.camera.orthographic_size)
	get_window().scaling_3d_scale = settings.debug.render_scale / 100.0
	player.health.immune = settings.debug.god_mode
	if settings.debug.god_mode or settings.debug.freeze_enemies or settings.debug.disable_attacks or settings.debug.pause_spawning or settings.debug.practice_targets:
		mark_assisted()
	targets.visible = settings.debug.practice_targets
	for target: PracticeTarget in targets.get_children():
		target.collision_layer = 4 if targets.visible else 0
		target.collision_mask = 0
	if settings.debug.show_collisions and collision_overlays.is_empty():
		for collider: CollisionShape3D in find_children("*", "CollisionShape3D", true, false):
			if not enemies.is_ancestor_of(collider):
				var overlay := MeshInstance3D.new()
				overlay.mesh = collider.shape.get_debug_mesh()
				collider.add_child(overlay)
				collision_overlays.append(overlay)
	for overlay in collision_overlays:
		overlay.visible = settings.debug.show_collisions
	for drone: EnemyActor in enemies.get_children():
		drone.apply_debug()
	for pulse: EnergyPulse in projectiles.get_children():
		pulse.apply_light_settings(settings.weapon if pulse.faction == &"player" else settings.enemy_weapon)
		pulse.show_collision(settings.debug.show_collisions)

func mark_assisted() -> void:
	if state == State.RUNNING:
		stats.assisted = true

func reset_player() -> void:
	player.reset_pose($PlayerSpawn.global_transform)

func reset_targets() -> void:
	for target: PracticeTarget in targets.get_children():
		target.reset_stats()

func clear_projectiles() -> void:
	_empty(projectiles)

func _empty(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()

func restart() -> void:
	state = State.READY
	generation += 1
	next_field_feedback = 0.0
	_empty(enemies)
	clear_projectiles()
	_empty(effects)
	active_count = 0
	stats = CombatStatistics.new()
	stats.assisted = settings.debug.god_mode or settings.debug.freeze_enemies or settings.debug.disable_attacks or settings.debug.pause_spawning or settings.debug.practice_targets
	final_summary = ""
	reset_targets()
	player.show()
	player.set_physics_process(true)
	player.health.reset(settings.player.max_health)
	player.health.immune = settings.debug.god_mode
	reset_player()
	player.weapon.shots = 0
	player.weapon.elapsed = INF
	player.weapon.flash_time = 0.0
	player.weapon.flash.hide()
	player.controls.suspend()
	spawner.start(settings.encounter)
	state = State.RUNNING
	outcome_changed.emit()

func _spawned(drone: EnemyActor) -> void:
	active_count += 1
	if drone.debug_spawn:
		stats.manual_spawns += 1
	drone.apply_debug()
	drone.health.damaged.connect(_damage)
	drone.health.died.connect(_enemy_died.bind(drone))
	drone.field_event.connect(stats.record_field)
	drone.projectile_fired.connect(func(): stats.enemy_shots += 1)

func _damage(event: Dictionary) -> void:
	if state != State.RUNNING:
		return
	stats.record_damage(event)
	if event.source is FlyingShark:
		if stats.elapsed < next_field_feedback:
			return
		next_field_feedback = stats.elapsed + 0.15
		if event.target.health.alive:
			CombatFlash.burst(effects, event.impact, Color(1.0, 0.64, 0.23), 0.32)
		return
	if event.target.health.alive:
		CombatFlash.burst(effects, event.impact, Color.WHITE, 0.8)

func _enemy_died(event: Dictionary, drone: EnemyActor) -> void:
	active_count -= 1
	stats.kills += 1
	if not drone.debug_spawn:
		stats.scheduled_kills += 1
	if event.faction == &"debug":
		stats.debug_kills += 1
	if drone is FlyingShark:
		CombatFlash.sparks(effects, drone.global_position + Vector3.UP * 0.5)
	CombatFlash.burst(effects, drone.global_position + Vector3.UP * 0.55, Color.CORAL, 1.65)
	if active_count == 0 and spawner.scheduled == spawner.quota:
		_resolve.call_deferred(generation)

func _player_died(_event: Dictionary) -> void:
	player.set_physics_process(false)
	player.hide()
	player.velocity = Vector3.ZERO
	CombatFlash.burst(effects, player.global_position + Vector3.UP * 0.7, Color.AQUA, 2.4)
	_resolve.call_deferred(generation)

func _resolve(round_id: int) -> void:
	if round_id != generation or state != State.RUNNING:
		return
	if not player.health.alive:
		state = State.DEFEAT
	elif active_count == 0 and spawner.scheduled == spawner.quota:
		state = State.VICTORY
	else:
		return
	spawner.stop()
	player.set_physics_process(false)
	player.velocity = Vector3.ZERO
	player.weapon.flash.hide()
	for drone: EnemyActor in enemies.get_children():
		drone.set_physics_process(false)
		drone.cancel_attack()
	clear_projectiles()
	final_summary = "%s\n%.1f s   ·   %s\n%s\nPlayer HP  %d / %d\n%s" % [
		"Victory" if state == State.VICTORY else "Defeat", stats.elapsed, settings.preset_title(),
		combat_summary(), player.health.current, player.health.maximum,
		"Developer-assisted" if stats.assisted else "Unassisted"]
	outcome_changed.emit()

func remaining() -> int:
	return spawner.quota - spawner.scheduled + active_count

func combat_summary() -> String:
	return "Eliminated  %d   (%d scheduled)\nScheduled spawns  %d / %d   ·   Active  %d   ·   Remaining  %d\nDebug spawns  %d   ·   Debug eliminations  %d\nPlayer shots  %d   ·   Hits  %d   ·   Accuracy  %.1f%%\nDamage dealt  %d   ·   Received  %d\nEffective DPS  %.1f   ·   Enemy shots  %d" % [
		stats.kills, stats.scheduled_kills, spawner.scheduled, spawner.quota, active_count, remaining(),
		stats.manual_spawns, stats.debug_kills, stats.player_shots, stats.hits, stats.accuracy(),
		stats.dealt, stats.received, stats.effective_dps(), stats.enemy_shots] + "\nFields  %d started · %d completed · %d interrupted · %d active\nField damage  %d HP in %d hits" % [stats.fields_started, stats.fields_completed, stats.fields_interrupted, stats.active_fields, stats.field_damage, stats.field_hits]

func debug_action(action: String, amount := 0) -> void:
	if state != State.RUNNING:
		return
	mark_assisted()
	match action:
		"spawn": spawner.request_debug(amount)
		"eliminate":
			for drone: EnemyActor in enemies.get_children():
				drone.health.hit(drone.health.current, &"debug", null, drone.global_position)
		"restore": player.health.heal(player.health.maximum)
		"clear": clear_projectiles()
		"position": reset_player()
		"statistics":
			stats.reset_sample()
			for pulse: EnergyPulse in projectiles.get_children():
				pulse.before_sample = true

func hits() -> int:
	var count := 0
	for target: PracticeTarget in targets.get_children():
		count += target.hits
	return count
