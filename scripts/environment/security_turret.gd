class_name SecurityTurret
extends StaticBody3D

enum State { HIDDEN, RISING, ACTIVE, LOWERING, DESTROYED }
const PULSE := preload("res://scenes/combat/pulse.tscn")
@export var popup := false
@onready var head: Node3D = $Head
@onready var health: HealthComponent = $Health
@onready var arena = get_parent().get_parent()
var state := State.ACTIVE
var lift := 1.0
var idle := 0.0
var cooldown := 0.0
var burst_left := 0
var shots := 0

func _ready() -> void:
	health.died.connect(_destroyed)

func reset(tune: HazardConfig) -> void:
	state = State.HIDDEN if popup else State.ACTIVE
	lift = 0.0 if popup else 1.0
	head.rotation.y = 0
	idle = 0.0
	cooldown = 0.25
	burst_left = 0
	shots = 0
	health.reset(tune.popup_health if popup else tune.static_health)
	refresh(tune)

func refresh(tune: HazardConfig) -> void:
	visible = tune.hazards_enabled and tune.turrets_enabled and state != State.DESTROYED
	collision_layer = 1 if visible and lift > 0.5 else 0
	head.visible = lift > 0.02
	head.position.y = lerpf(-0.62, 0.6, lift)
	if popup:
		$Housing/LeftDoor.position.x = -0.425 - lift * 0.63
		$Housing/RightDoor.position.x = 0.425 + lift * 0.63
	if not visible:
		burst_left = 0

func _destroyed(_event: Dictionary) -> void:
	state = State.DESTROYED
	refresh(arena.settings.hazards)
	CombatFlash.sparks(arena.effects, global_position + Vector3.UP * 0.5)

func _physics_process(delta: float) -> void:
	if not visible or arena.state != arena.State.RUNNING or not arena.player.health.alive:
		return
	var tune: HazardConfig = arena.settings.hazards
	var offset: Vector3 = arena.player.global_position - global_position
	var distance := offset.length()
	if popup:
		update_lift(delta, distance, tune)
		refresh(tune)
	if state != State.ACTIVE:
		return
	cooldown = maxf(0, cooldown - delta)
	var tracking_range := maxf(tune.popup_activation, tune.popup_range) if popup else tune.static_detection
	if distance > tracking_range or arena.settings.debug.disable_attacks:
		burst_left = 0
		return
	var breech := global_position + Vector3.UP * 0.64
	var target: Vector3 = arena.player.global_position + Vector3.UP * 0.64
	var query := PhysicsRayQueryParameters3D.create(breech, target, 1, [get_rid()])
	if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		burst_left = 0
		return
	var angle := atan2(-offset.x, -offset.z)
	head.global_rotation.y = rotate_toward(head.global_rotation.y, angle, delta * (tune.popup_turn_speed if popup else tune.static_turn_speed))
	if distance <= (tune.popup_range if popup else tune.static_range) and absf(angle_difference(head.global_rotation.y, angle)) < 0.09 and cooldown <= 0:
		fire(breech, tune)

func update_lift(delta: float, distance: float, tune: HazardConfig) -> void:
	var wake := distance <= tune.popup_activation
	if wake:
		idle = 0
		if state in [State.HIDDEN, State.LOWERING]:
			state = State.RISING
	elif distance > tune.popup_range:
		idle += delta
		if idle >= tune.retract_delay and state in [State.RISING, State.ACTIVE]:
			state = State.LOWERING
	else:
		idle = 0
	if state == State.RISING:
		lift = minf(1, lift + delta / tune.rise_time)
		if lift == 1:
			state = State.ACTIVE
	elif state == State.LOWERING:
		lift = maxf(0, lift - delta / tune.lower_time)
		if lift == 0:
			state = State.HIDDEN

func fire(breech: Vector3, tune: HazardConfig) -> void:
	var pulse: EnergyPulse = PULSE.instantiate()
	var weapon: WeaponConfig = arena.settings.enemy_weapon.duplicate()
	weapon.damage = tune.popup_damage if popup else tune.static_damage
	weapon.projectile_speed = tune.popup_pulse_speed if popup else tune.static_pulse_speed
	weapon.projectile_lifetime = (tune.popup_range if popup else tune.static_range) / weapon.projectile_speed + 0.2
	weapon.projectile_colour = Color("#ffac39")
	pulse.faction = &"hazard"
	pulse.effects = arena.effects
	arena.projectiles.add_child(pulse)
	var aim := -head.global_basis.z
	pulse.launch(breech, breech + aim * 1.15, aim, weapon, self, 0, tune.turret_friendly_fire)
	pulse.show_collision(arena.settings.debug.show_collisions)
	shots += 1
	if burst_left == 0:
		burst_left = 1 if popup else tune.static_burst
	burst_left -= 1
	cooldown = (tune.popup_interval if popup else tune.static_interval) if burst_left == 0 else 0.12
