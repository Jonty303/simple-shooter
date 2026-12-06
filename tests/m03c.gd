extends SceneTree
## Production arena integration checks. Add -- --capture for Compatibility evidence.
var arena: Node
var player: HoverVehicle
var cfg: RuntimeSettings
var camera: Camera3D
var hull: Node3D
var turret: Node3D
var failures := 0
var checks := 0
var capture := false

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, msg: String) -> void:
	checks += 1
	print("PASS " if ok else "FAIL ", msg)
	if not ok:
		failures += 1

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func shot() -> EnergyPulse:
	player.weapon.fire(cfg.weapon,player,-player.turret.global_basis.z,&"player",false)
	return arena.projectiles.get_child(-1)

func photo(label: String, crop := Rect2i()) -> void:
	if capture:
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		if crop.has_area():
			image = image.get_region(crop)
		check(image.save_jpg("res://docs/m03c/"+label+".jpg",.94) == OK,"Saved "+label)

func focus_camera(at: Vector3, size: float, elevation := 55.0) -> void:
	camera.set_view(elevation,size)
	camera.position += at - Vector3(0,0,-.8)

func run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	change_scene_to_file("res://scenes/arena/arena.tscn")
	await scene_changed
	arena = current_scene
	cfg = arena.settings
	player = arena.player
	camera = arena.get_node("Camera")
	hull = player.get_node("HullPivot/HullModel/ImportedHull")
	turret = player.get_node("TurretPivot/TurretModel/ImportedTurret")
	player.controls.aim_source = "Joypad"
	await ticks(2)
	await photo("arena")
	cfg.debug.pause_spawning = true
	arena.apply_settings()
	player.set_physics_process(false)
	lighting_controls()
	await assemblies()
	await turn_rate_check()
	await collision_checks()
	await damage_checks()
	await default_encounter()
	print("M03C: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

func lighting_controls() -> void:
	var ui := arena.get_node("DevView")
	var sun: DirectionalLight3D = arena.get_node("KeyLight")
	ui.inputs["lighting.shadows_enabled"].button_pressed = false
	ui.inputs["lighting.ambient_energy"].value = 0.25
	check(not sun.shadow_enabled and is_equal_approx(arena.get_node("Environment").environment.ambient_light_energy, 0.25), "Arena lighting controls update the active environment")
	var pulse := shot()
	player.weapon.fire(cfg.enemy_weapon, player, -player.turret.global_basis.z, &"enemy", false)
	var enemy_pulse: EnergyPulse = arena.projectiles.get_child(-1)
	ui.inputs["enemy_weapon.projectile_light_enabled"].button_pressed = false
	ui.inputs["weapon.projectile_light_energy"].value = 3.5
	ui.inputs["weapon.projectile_light_falloff"].value = 0.5
	check(pulse != enemy_pulse and pulse.light.visible and is_equal_approx(pulse.light.light_energy, 3.5) and is_equal_approx(pulse.light.omni_attenuation, 0.5) and not enemy_pulse.light.visible and enemy_pulse.surface.visible, "Each weapon updates its own active projectile lights")
	var next_pulse := shot()
	check(is_equal_approx(next_pulse.light.light_energy, 3.5), "New pulses inherit light tuning")
	ui.inputs["weapon.projectile_light_energy"].value = 0
	check(not next_pulse.light.visible and next_pulse.surface.visible, "Zero brightness extinguishes illumination and preserves the pulse")
	cfg.reset()
	cfg.encounter.flying_sharks = false
	arena.restart()
	cfg.debug.pause_spawning = true
	arena.apply_settings()

func assemblies() -> void:
	var meshes := hull.find_children("*","MeshInstance3D",true,false)+turret.find_children("*","MeshInstance3D",true,false)
	var distinct := {}
	var bound := true
	for mesh: MeshInstance3D in meshes:
		var mat := mesh.get_active_material(0) as BaseMaterial3D
		bound = bound and mat != null and mat.albedo_texture != null and mat.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
		if mat:
			distinct[mat] = true
	var emissions := 0
	for mat: BaseMaterial3D in distinct:
		if mat.emission_enabled and mat.emission_texture:
			emissions += 1
	check(meshes.size()==17 and distinct.size()==6 and emissions==3 and bound,"17 imported meshes, six opaque textured materials, three emissive materials")
	check(not player.weapon.get_node("WeaponModel").is_visible_in_tree() and not player.get_node("HullPivot/HullModel/ReferenceHull").visible,"Player reference geometry suppressed")
	var missiles := turret.find_children("Missile_*","MeshInstance3D",true,false)
	var locals := {}
	for missile: Node3D in missiles:
		locals[missile] = turret.global_transform.affine_inverse()*missile.global_transform
	var aligned := true
	for angle in range(360):
		player.hull.rotation.y = deg_to_rad(angle*3)
		player.turret.rotation.y = deg_to_rad(angle)
		aligned = aligned and hull.to_global(Vector3(-.0126,.5742,.169231)).distance_to(turret.global_position)<.00001
		for missile: Node3D in missiles:
			aligned = aligned and missile.is_visible_in_tree() and missile.global_transform.is_equal_approx(turret.global_transform*locals[missile])
	check(aligned and missiles.size()==12,"360 independent hull/turret headings maintain bearing and all twelve missiles")
	player.hull.rotation.y = 0
	player.turret.rotation.y = 0
	focus_camera(Vector3(0,.60,0),4.6,46)
	await photo("forward",Rect2i(390,115,1140,845))
	player.turret.rotation.y = PI/2
	await photo("sideways",Rect2i(390,115,1140,845))
	player.hull.rotation.y = -.68
	await photo("independent",Rect2i(390,115,1140,845))
	player.hull.rotation.y = 2.63
	player.turret.rotation.y = 2.39
	focus_camera(Vector3(0,.55,0),3.7,34)
	await photo("armour",Rect2i(530,180,860,680))
	player.hull.rotation.y = -.68
	player.turret.rotation.y = PI/2
	focus_camera(Vector3(0,.60,0),4.6,46)
	var muzzle := player.weapon.muzzle.position
	var reference: CheckButton
	for button: CheckButton in arena.get_node("DevView").find_children("*","CheckButton",true,false):
		if button.text == "Show primitive reference vehicle":
			reference = button
	var snapshot := [player.health.current,arena.stats,arena.spawner.scheduled,cfg.preset_index,player.weapon.elapsed]
	reference.button_pressed = true
	check(not hull.visible and not turret.visible and player.weapon.get_node("WeaponModel").visible and player.weapon.muzzle.position==Vector3(0,0,-1.12),"Debug reference uses primitive cannon and its muzzle")
	reference.button_pressed = false
	check(hull.visible and turret.visible and player.weapon.muzzle.position==muzzle and snapshot==[player.health.current,arena.stats,arena.spawner.scheduled,cfg.preset_index,player.weapon.elapsed],"Switching art preserves simulation state")
	cfg.weapon.muzzle_flash_intensity = 0
	shot()
	check(not player.weapon.flash.visible,"Zero flash intensity")
	cfg.weapon.muzzle_flash_intensity = 1
	var pulse := shot()
	check(pulse.global_position.is_equal_approx(player.weapon.muzzle.global_position) and pulse.direction.dot(-player.turret.global_basis.z)>.99999 and absf(pulse.sweep.global_position.y-.85)<.00001 and player.weapon.flash.visible,"Visible pulse starts at tip and cast retains gameplay height")
	await ticks(2)
	await photo("firing",Rect2i(250,115,1300,845))
	camera.set_view(65,40)
	await photo("firing-gameplay",Rect2i(790,415,340,230))
	player.weapon.flash.hide()
	arena.clear_projectiles()

func turn_rate_check() -> void:
	player.controls.aim_source = "Joypad"
	cfg.controls.automatic_stick_fire = false
	var original_speed := cfg.player.turret_turn_speed
	cfg.player.turret_turn_speed = 90
	player.turret.rotation.y = 0
	Input.action_press("aim_right")
	player.set_physics_process(true)
	await ticks(15)
	check(absf(player.turret.rotation.y + PI/8)<.035,"Imported turret follows live 90 degrees/s tuning")
	player.set_physics_process(false)
	Input.action_release("aim_right")
	cfg.player.turret_turn_speed = original_speed

func collision_checks() -> void:
	# Start just inside each boundary and sweep the real character into contact.
	var max_depth := 0.0
	for c in [[Vector3(26,0,2),Vector3.RIGHT], [Vector3(-26,0,2),Vector3.LEFT], [Vector3(8,0,16),Vector3.BACK], [Vector3(8,0,-16),Vector3.FORWARD], [Vector3(0,0,-16),Vector3.FORWARD]]:
		player.position = c[0]
		var direction: Vector3 = c[1]
		var collision := player.move_and_collide(direction*4)
		var axis := 28.0 if direction.x != 0 else 18.0
		check(collision != null and absf(player.position.dot(direction)-(axis-.83))<.015,"Actor contact "+str(collision.get_collider().name if collision else direction))
		player.turret.rotation.y = atan2(-direction.x,-direction.z)
		for offset in [0.0,PI/4,PI/2]:
			player.hull.rotation.y = player.turret.rotation.y+offset
			var depth := -INF
			var chassis := hull.find_child("Chassis_and_Hover_Pods",true,false) as MeshInstance3D
			var positions: PackedVector3Array = chassis.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for v in positions:
				depth = maxf(depth,chassis.to_global(v).dot(direction)-axis)
			max_depth = maxf(max_depth,depth)
			if c[0].x==26 and is_equal_approx(offset,PI/4):
				focus_camera(player.position+Vector3.UP*.5,4.6)
				player.weapon.flash.hide()
				arena.clear_projectiles()
				await ticks(12)
				await photo("wall",Rect2i(390,115,1140,845))
			if collision and collision.get_collider().name == "EntryGate" and is_equal_approx(offset,PI/4):
				player.weapon.flash.hide()
				focus_camera(player.position+Vector3.UP*.5,5)
				await photo("entrance",Rect2i(390,115,1140,845))
			if collision and collision.get_collider().name != "EntryGate":
				check(shot().is_queued_for_deletion(),"Breech sweep stops wall shot at relative hull yaw %d" % roundi(rad_to_deg(offset)))
	print("Maximum sampled decorative wall overhang: %.3f m" % max_depth)
	player.weapon.flash.hide()
	arena.clear_projectiles()
	await ticks(14)
	for x in [-1.0,1.0]:
		for z in [-1.0,1.0]:
			player.position = Vector3(26*x,0,16*z)
			player.move_and_collide(Vector3.RIGHT*3*x)
			player.move_and_collide(Vector3.BACK*3*z)
			check(player.position.distance_to(Vector3(27.17*x,0,17.17*z))<.02,"Corner contact %d / %d" % [int(x),int(z)])
	player.hull.rotation.y = -3*PI/4
	player.turret.rotation.y = 0
	focus_camera(player.position+Vector3.UP*.5,5)
	await photo("corner",Rect2i(390,115,1140,845))
	cfg.debug.practice_targets = true
	arena.apply_settings()
	player.position = Vector3.ZERO
	player.hull.rotation.y = 0
	player.turret.rotation.y = 0
	var target: PracticeTarget = arena.targets.get_child(0)
	await ticks(2)
	var hit := player.move_and_collide(Vector3.FORWARD*4)
	check(hit != null and hit.get_collider()==target,"Player cylinder contacts practice target")
	focus_camera(player.position+Vector3.FORWARD*.5,5)
	await photo("target-contact",Rect2i(390,115,1140,845))
	cfg.weapon.collision_radius = .02
	shot()
	await ticks(6)
	check(target.hits==1,"Minimum-radius pulse hits adjacent practice target")
	cfg.debug.practice_targets = false
	arena.apply_settings()
	player.position = Vector3.ZERO
	arena.spawner._spawn(0,true)
	var drone: AssaultDrone = arena.enemies.get_child(-1)
	drone.position = Vector3(0,0,-4)
	drone.state = AssaultDrone.State.PURSUING
	check(drone.weapon.get_node("WeaponModel").is_visible_in_tree() and not drone.weapon.sweep_at_breech_height,"Drone keeps its cannon and native sweep")
	await ticks(6)
	player.weapon.flash.hide()
	var before := drone.health.current
	shot()
	await ticks(15)
	check(drone.health.current==before-cfg.weapon.damage,"Minimum-radius pulse hits active assault drone at range")
	hit = player.move_and_collide(Vector3.FORWARD*4)
	check(hit != null and hit.get_collider()==drone,"Player cylinder contacts active drone")
	player.weapon.flash.hide()
	focus_camera(player.position+Vector3.FORWARD*.6,5)
	await photo("drone-contact",Rect2i(390,115,1140,845))
	shot()
	await ticks(6)
	check(drone.health.current==before-2*cfg.weapon.damage,"Minimum-radius pulse hits point-blank drone")

func damage_checks() -> void:
	cfg.reset()
	cfg.encounter.flying_sharks = false
	cfg.debug.pause_spawning = true
	arena.restart()
	player.set_physics_process(false)
	player.turret.rotation.y = -.85
	var bar := player.get_node("HealthBarAnchor") as Node3D
	var shell := hull.find_child("Chassis_and_Hover_Pods",true,false) as MeshInstance3D
	var original := shell.get_active_material(0)
	check(not bar.visible,"Full health bar hidden")
	player.health.hit(32,&"enemy",null,player.position+Vector3(.35,.64,.35))
	check(player.health.current==68 and bar.visible and arena.effects.get_child_count()>0 and shell.material_overlay != null,"Damage triggers impact burst and health bar")
	await ticks(3)
	await photo("damage-gameplay",Rect2i(790,415,340,230))
	focus_camera(Vector3(0,.6,0),5)
	await ticks(12)
	await photo("damage",Rect2i(390,115,1140,845))
	check(bar.global_basis.is_equal_approx(camera.global_basis.orthonormalized()) and shell.get_active_material(0)==original and shell.material_overlay==null,"Camera-facing health bar and intact armour material")
	arena.debug_action("restore")
	check(not bar.visible,"Restoration hides bar")
	player.health.hit(1000,&"enemy",null,player.position)
	await ticks(2)
	check(arena.state==arena.State.DEFEAT and not hull.is_visible_in_tree() and not turret.is_visible_in_tree() and not bar.is_visible_in_tree(),"Defeat hides entire assembly")
	for i in 5:
		arena.restart()
	check(player.health.alive and hull.is_visible_in_tree() and turret.is_visible_in_tree() and turret.find_children("Missile_*","MeshInstance3D",true,false).size()==12,"Restart restores one complete vehicle")

func default_encounter() -> void:
	cfg.reset()
	cfg.encounter.flying_sharks = false
	arena.restart()
	seed(303)
	var click := InputEventMouseButton.new()
	click.position = Vector2(920,520)
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	var populated := false
	for tick in 10000:
		await physics_frame
		if arena.state != arena.State.RUNNING:
			break
		if arena.active_count==0:
			continue
		var nearest: AssaultDrone
		for drone: AssaultDrone in arena.enemies.get_children():
			if drone.health.alive and (not nearest or drone.position.length_squared()<nearest.position.length_squared()):
				nearest = drone
		if nearest:
			var mouse := InputEventMouseMotion.new()
			mouse.position = camera.unproject_position(nearest.global_position+Vector3.UP*.85)
			mouse.relative = Vector2(3,0)
			root.push_input(mouse,true)
		if not populated and nearest and nearest.position.z > -9.0:
			click.position = player.controls.cursor
			root.push_input(click,true)
			await ticks(3)
			await photo("encounter")
			populated = true
	click.pressed = false
	root.push_input(click,true)
	check(arena.state==arena.State.VICTORY and arena.stats.scheduled_kills==30 and not arena.stats.assisted,"Default 30-drone encounter won through mouse aim and fire")
