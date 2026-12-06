class_name CombatFlash
extends RefCounted

static func burst(container: Node3D, at: Vector3, colour: Color, size: float) -> void:
	var flash := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 6
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = colour
	mesh.material = material
	flash.mesh = mesh
	container.add_child(flash)
	flash.global_position = at
	flash.scale = Vector3.ONE * 0.15
	var tween := flash.create_tween()
	tween.tween_property(flash, "scale", Vector3.ONE * size, 0.075)
	tween.tween_property(flash, "scale", Vector3.ONE * 0.02, 0.14)
	tween.tween_callback(flash.queue_free)

static func sparks(container: Node3D, at: Vector3) -> void:
	var burst_fx := CPUParticles3D.new()
	burst_fx.amount = 10
	burst_fx.lifetime = 0.3
	burst_fx.one_shot = true
	burst_fx.explosiveness = 1.0
	burst_fx.spread = 85
	burst_fx.direction = Vector3.UP
	burst_fx.initial_velocity_min = 1.6
	burst_fx.initial_velocity_max = 3.4
	burst_fx.gravity = Vector3.DOWN * 5.0
	burst_fx.mesh = preload("res://resources/effects/amber_spark.tres")
	container.add_child(burst_fx)
	burst_fx.global_position = at
	burst_fx.finished.connect(burst_fx.queue_free)
	burst_fx.emitting = true
