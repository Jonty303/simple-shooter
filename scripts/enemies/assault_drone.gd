class_name AssaultDrone
extends EnemyActor

var cooldown := 0.0
var windup := 0.0
var committed := Vector3.FORWARD
@onready var weapon: PulseCannon = $HullPivot/Weapon

func _setup_attack(pulses: Node3D, effects: Node3D) -> void:
	weapon.projectiles = pulses
	weapon.effects = effects
	weapon.fired.connect(projectile_fired.emit)

func cancel_attack() -> void:
	$AttackTelegraph.hide()
	weapon.flash.hide()
	if state in [State.CHARGING, State.FIRING]:
		state = State.PURSUING

func _step_attack(delta: float, heading: Vector3, distance: float) -> void:
	var tune := settings.enemy
	weapon.flash_time = maxf(0, weapon.flash_time - delta)
	weapon.flash.visible = weapon.flash_time > 0
	cooldown = maxf(0, cooldown - delta)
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
	var in_range := distance <= tune.attack_range
	if in_range:
		_move(_separation(tune).limit_length(0.35) * tune.move_speed, tune.deceleration, delta)
	else:
		pursue(heading, 1.0, delta)
	if in_range and not settings.debug.disable_attacks and cooldown <= tune.charge_time:
		windup = maxf(tune.charge_time, cooldown)
		state = State.CHARGING
		$AttackTelegraph.show()
	else:
		state = State.COOLDOWN if cooldown > 0 else State.PURSUING
