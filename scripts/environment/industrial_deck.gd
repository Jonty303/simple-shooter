@tool
extends Node3D
## Each deck variant shares its imported geometry across the bay in one batch per mesh.
const TILES := [
	preload("res://assets/environment/deck_plate.glb"), preload("res://assets/environment/deck_hatch.glb"),
	preload("res://assets/environment/deck_clean.glb"), preload("res://assets/environment/deck_sump.glb")
]

func _ready() -> void:
	for variant in TILES.size():
		var cells: Array[Vector3] = []
		for row in 9:
			for col in 14:
				var tile := 0
				if col in [2, 3, 10, 11]:
					tile = 2
				elif (col + row * 3) % 7 == 0:
					tile = 3
				elif (col * 3 + row) % 5 == 0:
					tile = 1
				if tile == variant:
					cells.append(Vector3(-26 + col * 4, -0.078, -16 + row * 4))
		var sample: Node3D = TILES[variant].instantiate()
		add_child(sample)
		var parts := sample.find_children("*", "MeshInstance3D", true, false)
		if sample is MeshInstance3D:
			parts.append(sample)
		for part: MeshInstance3D in parts:
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = part.mesh
			batch.instance_count = cells.size()
			var local := global_transform.affine_inverse() * part.global_transform
			for i in cells.size():
				batch.set_instance_transform(i, local.translated(cells[i]))
			var surface := MultiMeshInstance3D.new()
			surface.multimesh = batch
			surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(surface)
		sample.free()
