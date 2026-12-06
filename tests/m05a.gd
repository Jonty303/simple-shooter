extends SceneTree
## Run headless for integration checks or with a Compatibility window and -- --capture.
const LAB := preload("res://scenes/environment/asset_showroom.tscn")
const OUT := "res://docs/m05a/godot/"
var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL ",message)

func run() -> void:
	var lab = LAB.instantiate()
	root.add_child(lab)
	await physics_frame
	await physics_frame
	check(lab.camera.size==40 and lab.elevation==65,"Gameplay default")
	for a in lab.CATALOG:
		var prop: Node3D = lab.items[a.key]
		var visual := prop.get_node("VisualModel")
		var meshes := visual.find_children("*","MeshInstance3D",true,false)
		if visual is MeshInstance3D:
			meshes.append(visual)
		check(meshes.size()==1,a.key+" imported mesh")
		var mesh: MeshInstance3D = meshes[0]
		check(mesh.mesh.get_surface_count()==int(a.materials),a.key+" material surfaces")
		var emitted := false
		for i in mesh.mesh.get_surface_count():
			var m: BaseMaterial3D = mesh.mesh.surface_get_material(i)
			check(m!=null and m.albedo_texture!=null and m.albedo_texture.get_width()==1024,a.key+" albedo")
			check(m is ORMMaterial3D or m.roughness_texture!=null,a.key+" packed data texture")
			emitted = emitted or m.emission_enabled
			if a.id=="ENV-010":
				check(m.normal_enabled and m.normal_texture!=null,a.key+" tangent normal")
		if a.key=="cistern":
			check(emitted,"Tank status lamp emission")
		if prop.has_node("Body"):
			var body: StaticBody3D = prop.get_node("Body")
			check(body.collision_layer==1 and body.get_node("Collision").shape!=null,a.key+" solid")
		lab.inspect(lab.CATALOG.find(a)+1)
		check(lab.camera.size<40,a.key+" focus")
	var assembly: Node3D = lab.items.manifold
	var ports: Array[Vector3] = []
	for component in assembly.get_children():
		for child in component.get_children():
			if child is Marker3D:
				ports.append(child.global_position)
	for pt in ports:
		var matches := 0
		for other in ports:
			if pt.distance_to(other)<.0001:
				matches+=1
		check(matches==2,"Coincident connector faces at "+str(pt))
	var space := lab.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D
	for key in ["cargo","cistern","bulkhead","bulkhead_vent","bulkhead_access","fuel"]:
		var pos: Vector3 = lab.items[key].position
		var ray := PhysicsRayQueryParameters3D.create(pos+Vector3.UP*4,pos-Vector3.UP,1)
		check(space.intersect_ray(ray).get("collider")==lab.items[key].get_node("Body"),key+" ray hit")
	var deck_shape: BoxShape3D = lab.items.deck.get_node("Body/Collision").shape
	for key in ["bulkhead","bulkhead_vent","bulkhead_access"]:
		var shape: BoxShape3D = lab.items[key].get_node("Body/Collision").shape
		check(shape.size.is_equal_approx(Vector3(4,2.5,.4)),key+" 4 m wall pitch")
	check(deck_shape.size.is_equal_approx(Vector3(4,.08,4)),"4 m deck pitch")
	if "--capture" in OS.get_cmdline_user_args():
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
		lab.tray.visible=false
		lab.game_view()
		await capture("gameplay-distance")
		lab.overview()
		await capture("showroom-neutral")
		lab.set_lighting(true)
		await capture("showroom-industrial")
		lab.set_lighting(false)
		lab.frame(Vector3(-4.3,.45,-.45),6.5,43,.12)
		await capture("gravtank-logistics")
		lab.frame(Vector3(4.5,.5,-1.4),4.8,37,.27)
		await capture("shark-storage")
		lab.inspect(lab.CATALOG.size()+1)
		await capture("transfer-manifold")
		lab.frame(Vector3(.0,.48,-3.38),8.8,40,.24)
		await capture("wall-deck-repeat")
		lab.frame(Vector3(0,1.25,-4.55),5.5,20,.12)
		await capture("wall-variants")
		lab.labels.visible=false
		lab.frame(Vector3(.0,.01,.1),3.45,52,.26)
		await capture("riveted-steel-deck")
	print("M05A ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)

func capture(key: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_png(OUT+key+".png")
	check(result==OK,"PNG "+key)
