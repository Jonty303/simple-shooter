class_name PracticeTarget
extends StaticBody3D

var hits := 0
var nominal_damage := 0
var flash_remaining := 0.0
@onready var material: StandardMaterial3D = $Face.get_active_material(0)
@onready var idle_colour := material.albedo_color


func record_hit(amount: int) -> void:
	hits += 1
	nominal_damage += amount
	$Counter.text = str(hits)
	flash_remaining = 0.13
	material.albedo_color = Color.WHITE


func _physics_process(delta: float) -> void:
	if flash_remaining > 0:
		flash_remaining -= delta
		if flash_remaining <= 0:
			material.albedo_color = idle_colour


func reset_stats() -> void:
	hits = 0
	nominal_damage = 0
	flash_remaining = 0
	material.albedo_color = idle_colour
	$Counter.text = "0"
