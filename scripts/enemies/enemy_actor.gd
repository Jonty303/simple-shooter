class_name EnemyActor
extends CharacterBody3D

enum State { ENTERING, PURSUING, CHARGING, FIRING, COOLDOWN, DEAD, CHARGED, DISCHARGING, RECOVERING }
var state := State.ENTERING
var debug_spawn := false
var routes: IndustrialRoutes
var route_point := Vector3.ZERO
var route_refresh := 0.0
var player: HoverVehicle
var settings: RuntimeSettings
var waypoint: Vector3
var neighbours := PhysicsShapeQueryParameters3D.new()
var search_sphere := SphereShape3D.new()
@onready var health: HealthComponent = $Health
signal projectile_fired
signal field_event(kind: StringName)

func configure(runtime: RuntimeSettings, target: HoverVehicle, inside: Vector3, pulses: Node3D, effects: Node3D) -> void:
	settings = runtime
	player = target
	waypoint = inside
	_setup_attack(pulses, effects)
	health.reset(settings.enemy.max_health)
	neighbours.shape = search_sphere
	neighbours.collision_mask = 4
	neighbours.exclude = [get_rid()]
	health.died.connect(_die)

func apply_debug() -> void:
	var collider: CollisionShape3D = $CollisionShape3D
	var overlay := collider.get_node_or_null("Outline") as MeshInstance3D
	if settings.debug.show_collisions and not overlay:
		overlay = MeshInstance3D.new()
		overlay.name = "Outline"
		overlay.mesh = collider.shape.get_debug_mesh()
		collider.add_child(overlay)
	if overlay:
		overlay.visible = settings.debug.show_collisions
	if settings.debug.disable_attacks:
		cancel_attack()

func _die(_event: Dictionary) -> void:
	cancel_attack()
	state = State.DEAD
	velocity = Vector3.ZERO
	collision_layer = 0
	collision_mask = 0
	hide()
	set_physics_process(false)
	queue_free()

func _setup_attack(_pulses: Node3D, _effects: Node3D) -> void:
	pass

func cancel_attack() -> void:
	pass

func _physics_process(delta: float) -> void:
	if settings == null or state == State.DEAD or not player.health.alive or settings.debug.freeze_enemies:
		return
	var tune := settings.enemy
	if state == State.ENTERING:
		var offset := waypoint - global_position
		if offset.z > 0.08:
			var speed := minf(settings.encounter.entry_speed, offset.length() / delta)
			_move(offset.normalized() * speed, tune.acceleration, delta)
			_face(offset, delta)
			return
		state = State.PURSUING
	var offset := player.global_position - global_position
	offset.y = 0
	_step_attack(delta, offset.normalized(), offset.length())

func _step_attack(delta: float, heading: Vector3, _distance: float) -> void:
	_face(heading, delta)
	pursue(heading, 1.0, delta)

func pursue(heading: Vector3, speed_factor: float, delta: float) -> void:
	if speed_factor <= 0:
		velocity = Vector3.ZERO
		return
	var tune := settings.enemy
	if routes:
		route_refresh -= delta
		if route_refresh <= 0 or global_position.distance_squared_to(route_point) < 0.16:
			route_point = routes.next_point(global_position, player.global_position)
			route_refresh = 0.2
		heading = global_position.direction_to(route_point)
	var desired := (heading + _separation(tune)).limit_length()
	if get_slide_collision_count() > 0:
		var obstacle := get_slide_collision(0)
		if obstacle.get_collider() is EnemyActor and heading.dot(obstacle.get_normal()) < -0.45:
			var tangent := heading.cross(Vector3.UP)
			if tangent.dot(obstacle.get_normal()) < -0.05:
				tangent = -tangent
			desired = (desired + tangent).limit_length()
	var target_velocity := desired * tune.move_speed * speed_factor
	_move(target_velocity, tune.deceleration if target_velocity.length_squared() < velocity.length_squared() else tune.acceleration, delta)

func _move(desired: Vector3, rate: float, delta: float) -> void:
	velocity = velocity.move_toward(desired, rate * delta)
	move_and_slide()

func _face(heading: Vector3, delta: float) -> void:
	if not heading.is_zero_approx():
		$HullPivot.rotation.y = rotate_toward($HullPivot.rotation.y,
			atan2(-heading.x, -heading.z), deg_to_rad(settings.enemy.rotation_speed) * delta)

func _separation(tune: EnemyConfig) -> Vector3:
	if tune.separation_radius <= 0 or tune.separation_strength <= 0:
		return Vector3.ZERO
	search_sphere.radius = tune.separation_radius
	neighbours.transform.origin = global_position + Vector3.UP * 0.53
	var steering := Vector3.ZERO
	for hit in get_world_3d().direct_space_state.intersect_shape(neighbours, 12):
		if hit.collider is EnemyActor:
			var away: Vector3 = global_position - hit.collider.global_position
			var weight := maxf(0, 1.0 - away.length() / tune.separation_radius)
			steering += away.normalized() * weight
	return steering.limit_length() * tune.separation_strength
