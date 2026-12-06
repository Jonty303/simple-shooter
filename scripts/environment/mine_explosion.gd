extends Node3D

func play(radius: float) -> void:
	CombatFlash.sparks(self, global_position + Vector3.UP * 0.12)
	CombatFlash.burst(self, global_position + Vector3.UP * 0.22, Color("#ffbe60"), radius * 0.55)
	var ring: MeshInstance3D = $Shockwave
	ring.scale = Vector3(0.12, 1, 0.12)
	var material: StandardMaterial3D = ring.mesh.material.duplicate()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = material
	var tween := create_tween()
	tween.tween_property(ring, "scale", Vector3(radius, 1, radius), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.18)
	tween.tween_interval(0.08)
	tween.tween_callback(queue_free)
