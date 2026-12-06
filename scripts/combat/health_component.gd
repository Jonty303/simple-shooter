class_name HealthComponent
extends Node

signal changed(current: int, maximum: int)
signal damaged(event: Dictionary)
signal died(event: Dictionary)

@export_enum("Player", "Enemy") var team := 1
var maximum := 1
var current := 1
var immune := false
var alive: bool:
	get: return current > 0
var faction: StringName:
	get: return &"player" if team == 0 else &"enemy"
var fraction: float:
	get: return float(current) / maximum

func reset(amount: int) -> void:
	maximum = maxi(1, amount)
	current = maximum
	changed.emit(current, maximum)

func heal(amount: int) -> void:
	if alive and amount > 0:
		current = mini(current + amount, maximum)
		changed.emit(current, maximum)

func hit(amount: int, attacker: StringName, source: Object, impact: Vector3, before_sample := false) -> void:
	if not alive or immune or attacker == faction or amount <= 0:
		return
	var lost := mini(amount, current)
	current -= lost
	var event := {"requested": amount, "lost": lost, "source": source, "faction": attacker,
		"before_sample": before_sample, "target": get_parent(), "impact": impact}
	changed.emit(current, maximum)
	damaged.emit(event)
	if not alive:
		died.emit(event)
