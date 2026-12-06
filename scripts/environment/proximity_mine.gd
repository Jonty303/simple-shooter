class_name ProximityMine
extends Node3D

enum State { ARMING, ARMED, FUSED, SPENT }
const EXPLOSION := preload("res://scenes/effects/mine_explosion.tscn")
@onready var arena = get_parent().get_parent()
var state := State.ARMING
var timer := 0.0

func reset(tune: HazardConfig) -> void:
	state = State.ARMING
	timer = tune.arming_delay
	$Indicator.scale = Vector3.ONE
	$Indicator.hide()
	refresh(tune)

func refresh(tune: HazardConfig) -> void:
	visible = state != State.SPENT and tune.hazards_enabled and tune.mines_enabled

func _physics_process(delta: float) -> void:
	if not visible or arena.state != arena.State.RUNNING or not arena.player.health.alive:
		return
	var tune: HazardConfig = arena.settings.hazards
	timer -= delta
	match state:
		State.ARMING:
			if timer <= 0:
				state = State.ARMED
				$Indicator.show()
		State.ARMED:
			if nearby(arena.player, tune.trigger_radius):
				trigger(tune)
			elif tune.enemy_triggers_mines:
				for enemy in arena.enemies.get_children():
					if enemy.health.alive and nearby(enemy, tune.trigger_radius):
						trigger(tune)
						break
		State.FUSED:
			if timer <= 0:
				detonate(tune)

func nearby(actor: Node3D, radius: float) -> bool:
	return global_position.distance_squared_to(actor.global_position) <= radius * radius

func trigger(tune: HazardConfig) -> void:
	if visible and state == State.ARMED:
		state = State.FUSED
		timer = tune.fuse_time
		$Indicator.scale = Vector3.ONE * 1.4

func detonate(tune: HazardConfig) -> void:
	if state != State.FUSED:
		return
	state = State.SPENT
	hide()
	var fx := EXPLOSION.instantiate()
	arena.effects.add_child(fx)
	fx.global_position = global_position
	fx.play(tune.blast_radius)
	if tune.damage_player and nearby(arena.player, tune.blast_radius):
		hurt(arena.player, tune.mine_damage)
	if tune.damage_enemies:
		for enemy in arena.enemies.get_children():
			if nearby(enemy, tune.blast_radius):
				hurt(enemy, tune.mine_damage)
	if tune.chain_reactions:
		for other in get_parent().get_children():
			if other is ProximityMine and nearby(other, tune.chain_radius):
				other.trigger(tune)

func hurt(actor, damage: int) -> void:
	actor.health.hit(damage, &"hazard", self, actor.global_position)
