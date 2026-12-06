class_name DroneSpawner
extends Node3D

signal spawned(drone: EnemyActor)
const DRONE := preload("res://scenes/enemies/assault_drone.tscn")
const SHARK := preload("res://scenes/enemies/flying_shark.tscn")
var archetype: PackedScene = SHARK
const LANES := 5
const SPACING := 1.6
var arena: Node
var scheduled := 0
var quota := 0
var debug_pending := 0
var batch_left := 0
var delay := 0.0
@onready var entrance: Marker3D = $"../EnemySpawn"
@onready var waypoint: Marker3D = $"../EntryWaypoint"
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
	archetype = SHARK if config.flying_sharks else DRONE
	scheduled = 0
	quota = config.enemy_count
	delay = config.initial_delay
	batch_left = 0
	debug_pending = 0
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
	if debug_pending > 0:
		for i in LANES:
			if debug_pending == 0 or active >= EncounterConfig.ACTIVE_LIMIT:
				break
			var offset := _offset(i, LANES)
			if _lane_clear(offset):
				_spawn(offset, true)
				debug_pending -= 1
				active += 1
		return
	if arena.settings.debug.pause_spawning or scheduled >= quota:
		return
	delay = maxf(0, delay - delta)
	if delay > 0:
		return
	if batch_left == 0:
		batch_left = _wave_size(config, quota - scheduled)
	var rank_size := mini(mini(batch_left, LANES), config.max_active)
	if active + rank_size > config.max_active:
		return
	for i in rank_size:
		if not _lane_clear(_offset(i, rank_size)):
			return
	for i in rank_size:
		_spawn(_offset(i, rank_size), false)
	batch_left -= rank_size
	if batch_left == 0:
		delay = config.spawn_interval

func _wave_size(config: EncounterConfig, remaining: int) -> int:
	var low := mini(config.batch_size, config.max_active)
	var high := mini(config.batch_size + config.wave_extra, config.max_active)
	if remaining <= high:
		return remaining
	# Choose a size that leaves enough drones for complete later waves where possible.
	var candidates: Array[int] = []
	for size in range(low, high + 1):
		var rest := remaining - size
		if ceili(float(rest) / high) <= floori(float(rest) / low):
			candidates.append(size)
	return randi_range(low, high) if candidates.is_empty() else candidates.pick_random()

func _offset(index: int, count: int) -> float:
	return (index - (count - 1) * 0.5) * SPACING

func _lane_clear(offset: float) -> bool:
	clearance.transform.origin = entrance.global_position + Vector3(offset, 0.53, 0)
	return get_viewport().world_3d.direct_space_state.intersect_shape(clearance, 1).is_empty()

func _spawn(offset: float, manual: bool) -> void:
	var drone: EnemyActor = archetype.instantiate()
	drone.position = arena.enemies.to_local(entrance.global_position + Vector3.RIGHT * offset)
	drone.debug_spawn = manual
	arena.enemies.add_child(drone)
	drone.configure(arena.settings, arena.player, waypoint.global_position + Vector3.RIGHT * offset,
		arena.projectiles, arena.effects)
	if not manual:
		scheduled += 1
	spawned.emit(drone)
