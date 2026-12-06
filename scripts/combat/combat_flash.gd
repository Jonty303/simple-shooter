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
