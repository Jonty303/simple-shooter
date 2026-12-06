extends SceneTree
## Standalone visual check. Run from the project root with --script.
const MOUNT := Vector3(-0.0126, 0.5742, 0.1692306)
const OUT := "res://docs/m03b/views/godot-"
var failed := false
var stage := Node3D.new()
var camera := Camera3D.new()
var viewport := SubViewport.new()

func _initialize() -> void:
	call_deferred("inspect")

func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label)
	failed = failed or not ok

func imported(part: String) -> Node3D:
	var packed := load("res://assets/player_tank/player_tank_%s_v01.glb" % part) as PackedScene
	return packed.instantiate() as Node3D

func capture(label: String, crop := Rect2i()) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var frame := viewport.get_texture().get_image()
	if crop.has_area():
		frame = frame.get_region(crop)
	check(frame.save_png(ProjectSettings.globalize_path(OUT + label + ".png")) == OK, label)

func inspect() -> void:
	print("Renderer ", RenderingServer.get_current_rendering_method(), " / ", RenderingServer.get_video_adapter_name())
	viewport.size = Vector2i(880, 640)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	viewport.add_child(stage)
	var hull := imported("hull")
	var turret := imported("turret")
	stage.add_child(hull)
	stage.add_child(turret)
	turret.position = MOUNT

	var document := GLTFDocument.new()
	var state := GLTFState.new()
	state.handle_binary_image = GLTFState.HANDLE_BINARY_EMBED_AS_UNCOMPRESSED
	var err := document.append_from_file("res://source_art/player_tank/player_tank_assembled_v01.glb", state)
	check(err == OK, "Read assembled reference with Godot GLTFDocument")
	if err != OK:
		quit(1)
		return
	var reference := document.generate_scene(state) as Node3D
	stage.add_child(reference)
	reference.hide()
	var source_meshes := reference.find_children("*","MeshInstance3D",true,false)
	var pieces := hull.find_children("*","MeshInstance3D",true,false) + turret.find_children("*","MeshInstance3D",true,false)
	check(pieces.size() == 17 and source_meshes.size() == 17, "17 meshes in split and reference")
	var worst := 0.0
	var textures_ok := true
	for m: MeshInstance3D in pieces:
		var match_mesh := reference.find_child(m.name,true,false) as MeshInstance3D
		if not match_mesh:
			check(false,"Reference lookup " + str(m.name))
			continue
		var a := m.global_transform * m.get_aabb()
		var b := match_mesh.global_transform * match_mesh.get_aabb()
		worst = maxf(worst,maxf(a.position.distance_to(b.position),a.end.distance_to(b.end)))
		var material := m.get_active_material(0) as BaseMaterial3D
		textures_ok = textures_ok and material != null and material.albedo_texture != null
		if m.name.begins_with("Missile_") or m.name in ["Chassis_and_Hover_Pods","Turret_and_Main_Cannon"]:
			textures_ok = textures_ok and material.emission_enabled and material.emission_texture != null
	check(worst < 0.002,"Split/reference mesh bounds, max corner delta %.7f m" % worst)
	check(textures_ok,"Base colour and selective emission resources")
	var cannon := turret.find_child("Turret_and_Main_Cannon",true,false) as MeshInstance3D
	var barrel_bounds := cannon.global_transform * cannon.get_aabb()
	check(barrel_bounds.position.z < -0.85 and barrel_bounds.end.z < 0.75, "Neutral muzzle points toward -Z")
	var static_origin := hull.global_transform
	var origin := turret.global_position
	for angle in range(0,360,45):
		turret.rotation.y = deg_to_rad(angle)
		check(turret.global_position.is_equal_approx(origin) and hull.global_transform.is_equal_approx(static_origin)
			and turret.find_children("Missile_*","MeshInstance3D",true,false).size()==12, "Bearing and salvo at %d degrees" % angle)
	turret.rotation.y = 0

	# Exercise the M03C visual-only offsets with M02's independent actor pivots.
	var hull_pivot := Node3D.new()
	var aim_pivot := Node3D.new()
	stage.add_child(hull_pivot)
	stage.add_child(aim_pivot)
	hull_pivot.position.y = .25
	aim_pivot.position.y = .85
	hull.reparent(hull_pivot,false)
	turret.reparent(aim_pivot,false)
	hull.position = Vector3(-MOUNT.x,0,-MOUNT.z)
	turret.position = Vector3(0,.25+MOUNT.y-.85,0)
	var aligned := true
	for heading in [0,45,135,270]:
		hull_pivot.rotation.y = deg_to_rad(heading)
		aim_pivot.rotation.y = deg_to_rad(heading+75)
		aligned = aligned and hull.to_global(MOUNT).distance_to(turret.global_position) < .00001
	check(aligned,"M02 independent pivots maintain bearing alignment with visual offsets")
	hull.reparent(stage,false)
	turret.reparent(stage,false)
	hull.position = Vector3.ZERO
	turret.position = MOUNT

	var arena_state := preload("res://scenes/arena/arena.tscn").get_state()
	for index in arena_state.get_node_count():
		if arena_state.get_node_name(index) not in ["Environment","KeyLight"]:
			continue
		var lighting := ClassDB.instantiate(arena_state.get_node_type(index)) as Node
		for prop in arena_state.get_node_property_count(index):
			lighting.set(arena_state.get_node_property_name(index,prop),arena_state.get_node_property_value(index,prop))
		stage.add_child(lighting)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(90,90)
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.15,0.19,0.23)
	plane.material = floor_material
	floor_mesh.mesh = plane
	floor_mesh.position.y = -0.25
	stage.add_child(floor_mesh)
	stage.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.25
	camera.position = Vector3(-3,2.7,-4)
	camera.look_at(Vector3(0,.48,0))
	await capture("neutral")
	turret.rotation.y = PI/2
	await capture("yaw-090")
	viewport.size = Vector2i(1920,1080)
	camera.size = 40.0
	camera.position = Vector3(0,sin(deg_to_rad(65)),cos(deg_to_rad(65)))*32
	camera.look_at(Vector3.ZERO)
	await capture("gameplay-1to1", Rect2i(800,445,320,190))
	turret.rotation.y = 0
	viewport.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)
