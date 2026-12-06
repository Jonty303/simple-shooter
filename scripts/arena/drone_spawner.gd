class_name DroneSpawner
extends Node3D

signal spawned(drone: AssaultDrone)
const DRONE := preload("res://scenes/enemies/assault_drone.tscn")
const LANES := [0.0, -1.22, 1.22]
var arena: Node
var scheduled := 0
var quota := 0
var debug_pending := 0
var batch_left := 0
var delay := 0.0
var lane_cursor := 0
var running := false
var clearance := PhysicsShapeQueryParameters3D.new()

func _ready() -> void:
	arena = get_parent()
	var shape := CylinderShape3D.new()
	shape.radius = 0.56
	shape.height = 0.88
	clearance.shape = shape
	clearance.collision_mask = 7

func start(config: EncounterConfig) -> void:
	scheduled = 0
	quota = config.enemy_count
	delay = config.initial_delay
	batch_left = 0
	debug_pending = 0
	lane_cursor = 0
	running = true

func stop() -> void:
	running = false
	debug_pending = 0
	batch_left = 0

func request_debug(count: int) -> void:
	if running:
		debug_pending = mini(debug_pending + count, EncounterConfig.ACTIVE_LIMIT)

func _physics_process(delta: float) -> void:
	if not running or not arena.player.health.alive:
		return
	var config: EncounterConfig = arena.settings.encounter
	var active: int = arena.enemies.get_child_count()
	var automatic: bool = not arena.settings.debug.pause_spawning
	if automatic:
		delay = maxf(0, delay - delta)
		if delay <= 0 and batch_left == 0 and active < config.max_active:
			batch_left = mini(mini(config.batch_size, quota - scheduled), config.max_active - active)
	var first_lane := lane_cursor
	for attempt in LANES.size():
		if active >= EncounterConfig.ACTIVE_LIMIT:
			break
		var manual := debug_pending > 0
		if not manual and (not automatic or batch_left == 0 or active >= config.max_active):
			break
		var lane := (first_lane + attempt) % LANES.size()
		var at: Vector3 = arena.get_node("EnemySpawn").global_position + Vector3.RIGHT * float(LANES[lane])
		clearance.transform.origin = at + Vector3.UP * 0.53
		if not get_viewport().world_3d.direct_space_state.intersect_shape(clearance, 1).is_empty():
			continue
		var drone: AssaultDrone = DRONE.instantiate()
		drone.position = arena.enemies.to_local(at)
		drone.debug_spawn = manual
		arena.enemies.add_child(drone)
		var inside: Vector3 = arena.get_node("EntryWaypoint").global_position
		inside.x += float(LANES[lane])
		drone.configure(arena.settings, arena.player, inside, arena.projectiles, arena.effects)
		if manual:
			debug_pending -= 1
		else:
			scheduled += 1
			batch_left -= 1
			if batch_left == 0:
				delay = config.spawn_interval
		active += 1
		lane_cursor = (lane + 1) % LANES.size()
		spawned.emit(drone)
