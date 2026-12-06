class_name AssaultDrone
extends CharacterBody3D

enum State { ENTERING, PURSUING, CHARGING, FIRING, COOLDOWN, DEAD }
var state := State.ENTERING
var debug_spawn := false
var player: HoverVehicle
var settings: RuntimeSettings
var waypoint: Vector3
var cooldown := 0.0
var windup := 0.0
var committed := Vector3.FORWARD
var neighbours := PhysicsShapeQueryParameters3D.new()
var search_sphere := SphereShape3D.new()
@onready var health: HealthComponent = $Health
@onready var weapon: PulseCannon = $HullPivot/Weapon

func configure(runtime: RuntimeSettings, target: HoverVehicle, inside: Vector3, pulses: Node3D, effects: Node3D) -> void:
	settings = runtime
	player = target
	waypoint = inside
	weapon.projectiles = pulses
	weapon.effects = effects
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
	if settings.debug.disable_attacks and state in [State.CHARGING, State.FIRING]:
		state = State.PURSUING
		$AttackTelegraph.hide()

func _die(_event: Dictionary) -> void:
	state = State.DEAD
	velocity = Vector3.ZERO
	collision_layer = 0
	collision_mask = 0
	hide()
	set_physics_process(false)
	queue_free()

func _physics_process(delta: float) -> void:
	if settings == null or state == State.DEAD or not player.health.alive:
		return
	if settings.debug.freeze_enemies:
		return
	var tune := settings.enemy
	var to_player := player.global_position - global_position
	to_player.y = 0
	var heading := to_player.normalized()
	weapon.flash_time = maxf(0, weapon.flash_time - delta)
	weapon.flash.visible = weapon.flash_time > 0
	cooldown = maxf(0, cooldown - delta)
	if state == State.ENTERING:
		var offset := waypoint - global_position
		if offset.z > 0.08:
			var speed := minf(settings.encounter.entry_speed, offset.length() / delta)
			_move(offset.normalized() * speed, tune.acceleration, delta)
			_face(offset, delta)
			return
		state = State.PURSUING
	_face(heading, delta)
	if settings.debug.disable_attacks and state in [State.CHARGING, State.FIRING]:
		state = State.PURSUING
		$AttackTelegraph.hide()
	if state == State.CHARGING:
		_move(Vector3.ZERO, tune.deceleration, delta)
		windup -= delta
		if windup > 0:
			return
		committed = heading if not heading.is_zero_approx() else -$HullPivot.global_basis.z
		state = State.FIRING
	if state == State.FIRING:
		$AttackTelegraph.hide()
		$HullPivot.rotation.y = atan2(-committed.x, -committed.z)
		weapon.fire(settings.enemy_weapon, self, committed, &"enemy", settings.debug.show_collisions)
		cooldown = tune.attack_cooldown
		state = State.COOLDOWN
		return
	var in_range := to_player.length() <= tune.attack_range
	var desired := _separation(tune)
	if in_range:
		# Make room for neighbours on the firing line without chasing the player.
		desired = desired.limit_length(0.35)
	else:
		desired = (heading + desired).limit_length()
		# A stationary attacker can block a straight pursuit lane. Slide around its flank.
		if get_slide_collision_count() > 0:
			var obstacle := get_slide_collision(0)
			if obstacle.get_collider() is AssaultDrone and heading.dot(obstacle.get_normal()) < -0.45:
				var tangent := heading.cross(Vector3.UP)
				if tangent.dot(obstacle.get_normal()) < -0.05:
					tangent = -tangent
				desired = (desired + tangent).limit_length()
	_move(desired * tune.move_speed, tune.deceleration if in_range else tune.acceleration, delta)
	if in_range and not settings.debug.disable_attacks and cooldown <= tune.charge_time:
		windup = maxf(tune.charge_time, cooldown)
		state = State.CHARGING
		$AttackTelegraph.show()
	else:
		state = State.COOLDOWN if cooldown > 0 else State.PURSUING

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
		if hit.collider is AssaultDrone:
			var away: Vector3 = global_position - hit.collider.global_position
			var weight := maxf(0, 1.0 - away.length() / tune.separation_radius)
			steering += away.normalized() * weight
	return steering.limit_length() * tune.separation_strength
