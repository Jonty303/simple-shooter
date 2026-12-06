class_name CombatStatistics
extends RefCounted

var elapsed := 0.0
var sample_started := 0.0
var player_shots := 0
var hits := 0
var dealt := 0
var received := 0
var enemy_shots := 0
var fields_started := 0
var fields_completed := 0
var fields_interrupted := 0
var field_hits := 0
var field_damage := 0
var active_fields := 0
var scheduled_kills := 0
var manual_spawns := 0
var debug_kills := 0
var kills := 0
var assisted := false

func reset_sample() -> void:
	sample_started = elapsed
	player_shots = 0
	hits = 0
	dealt = 0
	received = 0
	enemy_shots = 0
	fields_started = 0
	fields_completed = 0
	fields_interrupted = 0
	field_hits = 0
	field_damage = 0

func record_field(kind: StringName) -> void:
	match kind:
		&"started":
			fields_started += 1
			active_fields += 1
		&"completed":
			fields_completed += 1
			active_fields -= 1
		&"interrupted":
			fields_interrupted += 1
			active_fields -= 1

func accuracy() -> float:
	return 100.0 * hits / player_shots if player_shots else 0.0

func effective_dps() -> float:
	return dealt / (elapsed - sample_started) if elapsed > sample_started else 0.0

func record_damage(event: Dictionary) -> void:
	match event.faction:
		&"hazard":
			if event.target is HoverVehicle:
				received += event.lost
		&"player":
			if not event.before_sample:
				hits += 1
			dealt += event.lost
		&"enemy":
			received += event.lost
			if event.source is FlyingShark:
				field_hits += 1
				field_damage += event.lost
