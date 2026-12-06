class_name FlyingShark
extends EnemyActor

@onready var emitter: Marker3D = $HullPivot/FieldEmitter
@onready var hull: Node3D = $HullPivot
var phase_time := 0.0
var committed := Vector3.FORWARD
var exposure_time := 0.0
var damage_credit := 0.0
var player_radius := 0.0
@onready var visuals: FieldVisuals = $HullPivot/FieldEmitter/AttackVisuals
var visual_clock := 0.0
var obstruction := PhysicsRayQueryParameters3D.new()

func _setup_attack(_pulses: Node3D, _effects: Node3D) -> void:
	var collider: CollisionShape3D = player.get_node("CollisionShape3D")
	player_radius = (collider.shape as CylinderShape3D).radius
	obstruction.collision_mask = 1
	update_visuals()

func apply_debug() -> void:
	visuals.dirty = true
	super()
	update_visuals()

func update_visuals() -> void:
	if settings and visuals:
		visuals.update_field(settings.field, state, phase_time, visual_clock, settings.debug.show_field_sector)

func cancel_attack() -> void:
	if state == State.DISCHARGING:
		field_event.emit(&"interrupted")
	if state not in [State.DEAD, State.ENTERING]:
		state = State.PURSUING
	phase_time = 0
	damage_credit = 0
	exposure_time = 0
	update_visuals()

func _step_attack(delta: float, heading: Vector3, distance: float) -> void:
	visual_clock += delta
	advance_attack(delta, heading, distance)
	update_visuals()

func advance_attack(delta: float, heading: Vector3, distance: float) -> void:
	var tune := settings.field
	if settings.debug.disable_attacks:
		cancel_attack()
		_face(heading, delta)
		pursue(heading, 1.0, delta)
		return
	if state == State.RECOVERING:
		_face(heading, delta)
		pursue(heading, tune.recovery_speed, delta)
		phase_time -= delta
		if phase_time <= 0:
			state = State.PURSUING
		return
	if state == State.PURSUING and distance <= tune.charge_distance:
		state = State.CHARGING
		phase_time = 0
	if state == State.DISCHARGING:
		if tune.track_discharge:
			_face(heading, delta)
			committed = -hull.global_basis.z
		velocity = committed * settings.enemy.move_speed * tune.discharge_speed
		if not velocity.is_zero_approx():
			move_and_slide()
		_discharge(delta)
		return
	if state == State.PURSUING or tune.track_charging:
		_face(heading, delta)
	if state == State.CHARGING:
		phase_time += delta
		if phase_time >= tune.charge_duration:
			state = State.CHARGED
	if state == State.CHARGED:
		if target_exposed():
			committed = -hull.global_basis.z
			state = State.DISCHARGING
			phase_time = tune.discharge_duration
			# Fractional HP from a completed cycle carries to the next exposure.
			exposure_time = 0
			velocity = committed * settings.enemy.move_speed * tune.discharge_speed
			field_event.emit(&"started")
			_discharge(delta)
			return
		if not tune.hold_charge:
			state = State.PURSUING
	pursue(heading, 1.0 if state == State.PURSUING else tune.charging_speed, delta)

# Find the closest point of the finite fan to the centre of the player's collision disc.
# In emitter coordinates forward is -Z. The symmetric sector is convex for angles <= 180.
static func closest_in_sector(point: Vector2, radius: float, half_angle: float) -> Vector2:
	var angle := clampf(atan2(point.x, point.y), -half_angle, half_angle)
	var ray := Vector2(sin(angle), cos(angle))
	return ray * clampf(point.dot(ray), 0.0, radius)

func target_exposed() -> bool:
	var local := emitter.to_local(player.global_position)
	var centre := Vector2(local.x, -local.z)
	var closest := closest_in_sector(centre, settings.field.field_range, deg_to_rad(settings.field.field_angle * 0.5))
	if closest.distance_squared_to(centre) > player_radius * player_radius:
		return false
	var origin := emitter.global_position
	var sample := emitter.to_global(Vector3(closest.x, 0, -closest.y))
	# Trace from the body to the emitter too: the tip may protrude through thin cover.
	obstruction.from = Vector3(global_position.x, origin.y, global_position.z)
	obstruction.to = origin
	if not get_world_3d().direct_space_state.intersect_ray(obstruction).is_empty():
		return false
	obstruction.from = origin
	obstruction.to = sample
	return get_world_3d().direct_space_state.intersect_ray(obstruction).is_empty()

func _discharge(delta: float) -> void:
	var slice := minf(delta, phase_time)
	phase_time -= slice
	var exposed := target_exposed()
	if player.health.immune:
		damage_credit = 0
	if exposed:
		exposure_time += slice
		if not player.health.immune:
			damage_credit += settings.field.damage_per_second * slice
	if exposure_time + 0.000001 >= settings.field.tick_interval or not exposed or phase_time <= 0.000001:
		var amount := floori(damage_credit + 0.000001)
		damage_credit -= amount
		exposure_time = maxf(0.0, exposure_time - settings.field.tick_interval) if exposed else 0.0
		if amount > 0:
			player.health.hit(amount, &"enemy", self, player.global_position + Vector3.UP * 0.55)
	if phase_time <= 0.000001:
		field_event.emit(&"completed")
		state = State.RECOVERING
		phase_time = settings.field.recovery_duration
