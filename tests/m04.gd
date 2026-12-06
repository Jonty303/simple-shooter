extends SceneTree
## Deterministic scenarios on the production scene, plus a default physics-driven wave.
var arena: Node
var cfg: RuntimeSettings
var player: HoverVehicle
var shark: FlyingShark
var failures := 0
var checks := 0
var capture := false
var camera: Camera3D

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("PASS " if ok else "FAIL ", message)

func photo(label: String) -> void:
	if capture:
		arena.get_node("DevView").refresh_in = 0
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("res://docs/m04/views/"+label+".jpg", 0.91)

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	change_scene_to_file("res://scenes/arena/arena.tscn")
	await scene_changed
	arena = current_scene
	cfg = arena.settings
	player = arena.player
	camera = arena.get_node("Camera")
	seed(4004)
	await ticks(134)
	check(arena.enemies.get_child_count() in [4,5], "T02 default scheduled wave of four or five")
	for enemy in arena.enemies.get_children():
		check(enemy is FlyingShark and enemy.state == EnemyActor.State.ENTERING, "Shark uses a safe entry lane before pursuing")
	await photo("entry-wave")
	await ticks(145)
	await photo("arena")
	cfg.debug.pause_spawning = true
	arena.restart()
	player.set_physics_process(false)
	player.position = Vector3(0,0,-6)
	shark = spawn_shark()
	camera.set_view(58,8)
	camera.position += Vector3(0,0,-0.6)
	step(1)
	check(shark.state == EnemyActor.State.PURSUING and shark.velocity.length() > 0, "T03 distant shark pursues")
	check(shark.get_node("HullPivot/HullModel/FlyingSharkModel").is_visible_in_tree() and not shark.has_node("HullPivot/Weapon"), "T01 imported hull and forward emitter, no primitive cannon")
	await photo("pursuit")
	player.position.z = -3.85
	step(10)
	check(shark.state == EnemyActor.State.CHARGING and shark.velocity.length()>0 and shark.visuals.fan.visible, "T04 charge warning while moving")
	await photo("charging")
	player.position.z = -8
	step(30)
	check(shark.state == EnemyActor.State.CHARGED and shark.velocity.length()>0 and arena.stats.fields_started == 0, "T05/06 charge held outside range")
	await photo("charged")
	player.position = shark.position + Vector3.FORWARD * 2.3
	step(1)
	var locked := shark.hull.rotation
	var anchored := shark.position
	check(shark.state == EnemyActor.State.DISCHARGING and shark.velocity.is_zero_approx(), "T07 valid sector commits to stationary discharge")
	await photo("discharge")
	var initial := player.health.current
	player.position = shark.position + Vector3(3,0,0)
	step(9)
	check(not shark.target_exposed() and shark.hull.rotation == locked and shark.position == anchored and player.health.current == initial, "T08 dodge sideways and escape locked heading")
	await photo("evasion")
	player.position = shark.position + Vector3.BACK*2
	step(4)
	check(not shark.target_exposed() and player.health.current == initial, "T09 rear is outside field")
	player.position = shark.position + Vector3.FORWARD*2
	step(22)
	check(shark.state == EnemyActor.State.RECOVERING and player.health.current < initial and arena.stats.fields_completed == 1, "T12 re-entry resumes damage until completion")
	step(1)
	check(shark.velocity.length()>0 and shark.state==EnemyActor.State.RECOVERING and not shark.visuals.fan.visible, "T13 recovery pursuit starts on next physics tick")
	await photo("player-hit")
	exposure_cases()
	lifecycle_cases()
	await obstruction_case()
	await overlap_case()
	settings_cases()
	await extreme_cases()
	await endings()
	await playable_encounter()
	print("M04: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)

func spawn_shark() -> FlyingShark:
	arena.spawner._spawn(0,true)
	var actor: FlyingShark = arena.enemies.get_child(-1)
	actor.set_physics_process(false)
	actor.position = Vector3.ZERO
	actor.state = EnemyActor.State.PURSUING
	actor.hull.rotation.y = 0
	return actor

func step(count: int, dt := 1.0/60) -> void:
	for i in count:
		shark._physics_process(dt)

func prepare_discharge() -> void:
	shark.cancel_attack()
	shark.state = EnemyActor.State.CHARGED
	shark.position = Vector3.ZERO
	shark.velocity = Vector3.ZERO
	shark.hull.rotation.y = 0
	player.position = Vector3(0,0,-2)
	player.health.reset(100)

func playable_encounter() -> void:
	cfg.reset()
	arena.restart()
	seed(404)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	var fired := false
	for tick in 12000:
		await physics_frame
		if arena.state != arena.State.RUNNING:
			break
		var nearest: EnemyActor
		for drone: EnemyActor in arena.enemies.get_children():
			if drone.health.alive and (not nearest or drone.position.length_squared() < nearest.position.length_squared()):
				nearest = drone
		if nearest:
			var mouse := InputEventMouseMotion.new()
			mouse.position = camera.unproject_position(nearest.global_position+Vector3.UP*.85)
			mouse.relative = Vector2(3,0)
			root.push_input(mouse,true)
			if not fired:
				click.position = mouse.position
				click.pressed = true
				root.push_input(click,true)
				fired = true
	click.pressed = false
	root.push_input(click,true)
	check(arena.state == arena.State.VICTORY and arena.stats.scheduled_kills == 30 and not arena.stats.assisted,
		"Default 30-shark encounter won through player aim and pulse fire")

func exposure_cases() -> void:
	for hz: int in [30,60,120]:
		prepare_discharge()
		step(roundi(0.6*hz),1.0/hz)
		check(player.health.current==88 and shark.state==EnemyActor.State.RECOVERING, "T10 full exposure = 12 HP at %d physics steps/s" % hz)
	prepare_discharge()
	step(18)
	player.position.x = 4
	step(18)
	check(player.health.current == 94, "T11 half exposure = 6 HP")
	prepare_discharge()
	cfg.field.tick_interval = 1
	cfg.field.discharge_duration = 0.35
	step(21)
	check(player.health.current == 93, "Partial final tick even when interval exceeds discharge")
	cfg.field.tick_interval = 0.1
	cfg.field.discharge_duration = 0.6
	prepare_discharge()
	cfg.debug.god_mode = true
	arena.apply_settings()
	step(36)
	check(player.health.current==100 and shark.state==EnemyActor.State.RECOVERING, "T17 immune player completes attack with zero loss")
	cfg.debug.god_mode = false
	arena.apply_settings()
	prepare_discharge()
	cfg.field.show_effects = false
	cfg.debug.show_field_sector = true
	arena.apply_settings()
	step(1)
	check(shark.visuals.fan.visible and shark.visuals.material.get_shader_parameter("overlay"),"Debug sector is visible with cosmetic effects disabled")
	cfg.debug.show_field_sector = false
	arena.apply_settings()
	step(35)
	check(player.health.current==88 and not shark.visuals.fan.visible, "T28 cosmetic controls leave damage unchanged")
	cfg.field.show_effects = true

func lifecycle_cases() -> void:
	prepare_discharge()
	step(4)
	var before := shark.phase_time
	var hp := player.health.current
	cfg.debug.freeze_enemies = true
	arena.apply_settings()
	step(30)
	check(shark.phase_time == before and player.health.current==hp, "T18 freeze suspends timer and damage")
	cfg.debug.disable_attacks = true
	arena.apply_settings()
	check(shark.state == EnemyActor.State.PURSUING and not shark.visuals.fan.visible and arena.stats.active_fields==0, "T19 disable cancels even while frozen")
	cfg.debug.freeze_enemies = false
	cfg.debug.disable_attacks = false
	cfg.field.charging_speed = 0
	arena.apply_settings()
	step(1)
	check(shark.state==EnemyActor.State.CHARGING and shark.position.is_zero_approx(), "T23 resumed attack charges from zero while stationary")
	cfg.field.charging_speed = 1
	prepare_discharge()
	cfg.field.discharge_speed = 0.5
	cfg.field.track_discharge = true
	step(1)
	player.position.x = 1
	step(5)
	check(shark.position.length()>0.01 and absf(shark.hull.rotation.y)>0.05, "T24/25 moving discharge tracks only when selected")
	cfg.field.track_discharge = false
	cfg.field.discharge_speed = 0
	prepare_discharge()
	cfg.field.field_angle = 20
	player.position = Vector3(1.35,0,-2)
	check(not shark.target_exposed(),"T21 narrow sector excludes off-axis target")
	cfg.field.field_angle=100
	check(shark.target_exposed(),"T21 wider sector includes footprint")
	player.position = Vector3(0,0,-3.1)
	check(shark.target_exposed(),"T22 disc intersects outer arc although centre is out of range")
	cfg.field.field_range=1
	check(not shark.target_exposed(),"T22 range is measured from emitter")
	cfg.field.field_range=2
	prepare_discharge()
	step(36)
	step(61)
	step(32)
	check(shark.state==EnemyActor.State.DISCHARGING, "T14 next cycle follows recovery and fresh charge")
	shark.cancel_attack()
	shark.state=EnemyActor.State.CHARGING
	shark.health.hit(1000,&"player",player,shark.position)
	check(shark.state==EnemyActor.State.DEAD and not shark.is_visible_in_tree(),"T15 destruction cancels charging")
	shark = spawn_shark()

func obstruction_case() -> void:
	prepare_discharge()
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2,2,.15)
	shape.shape = box
	wall.add_child(shape)
	arena.add_child(wall)
	wall.position.z=-1.2
	await ticks(2)
	check(not shark.target_exposed(),"T27 solid cover blocks emitter line of sight")
	wall.queue_free()
	await ticks(2)
	check(shark.target_exposed(),"Removing cover restores exposure")

func overlap_case() -> void:
	prepare_discharge()
	camera.set_view(58,8)
	camera.position += Vector3(0,0,-0.6)
	await ticks(20) # Let the previous destruction burst finish before staging this encounter.
	var other := spawn_shark()
	other.position = Vector3(1.4,0,-2)
	other.hull.rotation.y = PI/2
	other.state = EnemyActor.State.CHARGED
	for i in 7:
		step(1)
		other._physics_process(1.0/60)
	check(arena.stats.active_fields == 2 and player.health.current==96 and arena.stats.enemy_shots==0,"T20 concurrent fields deal independent damage")
	await photo("overlap")
	shark.health.hit(1000,&"player",player,shark.position)
	var hp := player.health.current
	step(4)
	check(shark.state==EnemyActor.State.DEAD and player.health.current==hp and arena.stats.active_fields==1, "T16 death cancels active field immediately and once")
	await photo("destruction")
	arena.restart()
	check(arena.stats.active_fields==0 and arena.enemies.get_child_count()==0 and arena.effects.get_child_count()==0, "T29 restart clears fields and effects")

func settings_cases() -> void:
	var ui := arena.get_node("DevView")
	var path := "user://m04-test-%d.json" % Time.get_ticks_usec()
	ui.inputs["field.field_angle"].value=72
	ui.inputs["encounter.flying_sharks"].select(1)
	ui.inputs["encounter.flying_sharks"].item_selected.emit(1)
	cfg.enemy_weapon.damage=17
	cfg.weapon.damage=19
	cfg.save_local(path)
	cfg.reset()
	check(cfg.load_local(path)=="Settings loaded." and cfg.field.field_angle==72 and cfg.enemy_weapon.damage==17 and cfg.weapon.damage==19 and not cfg.encounter.flying_sharks,"T34 independent settings round-trip")
	check(arena.spawner.archetype==DroneSpawner.SHARK,"Selection deferred until restart")
	arena.restart()
	check(arena.spawner.archetype==DroneSpawner.DRONE,"T32 legacy projectile archetype selected")
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
	data.version=4
	data.erase("field")
	data.debug.erase("show_field_sector")
	data.encounter.erase("flying_sharks")
	var file:=FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	check(cfg.load_local(path)=="Settings loaded." and cfg.field.field_angle==100 and cfg.weapon.damage==19 and cfg.enemy_weapon.damage==17 and cfg.encounter.flying_sharks,"T33 genuine M03 format retains custom player and enemy settings")
	DirAccess.remove_absolute(path)
	cfg.reset()

func extreme_cases() -> void:
	arena.restart()
	player.set_physics_process(false)
	shark = spawn_shark()
	prepare_discharge()
	cfg.field.field_angle = 180
	cfg.field.field_range = 30
	cfg.field.charge_duration = 0
	cfg.field.recovery_duration = 0
	cfg.field.discharge_duration = .01
	cfg.field.tick_interval = 5
	cfg.field.damage_per_second = 2000
	step(1)
	check(player.health.current==80 and shark.state==EnemyActor.State.RECOVERING,"T26 short discharge, widest sector and long interval settle precisely")
	cfg.field.field_angle = 1
	cfg.field.field_range = .05
	shark.state = EnemyActor.State.CHARGED
	step(1)
	check(shark.state==EnemyActor.State.CHARGED and not shark.target_exposed(),"T26 minimum angle and range remain stable")
	cfg.reset()

func endings() -> void:
	cfg.encounter.enemy_count=1
	cfg.encounter.initial_delay=0
	arena.restart()
	await ticks(4)
	arena.debug_action("eliminate")
	await ticks(3)
	check(arena.state==arena.State.VICTORY,"T30 scheduled shark death resolves victory")
	arena.restart()
	player.health.hit(999,&"enemy",null,player.position)
	await ticks(3)
	check(arena.state==arena.State.DEFEAT and arena.stats.received==100,"T31 defeat and overkill accounting")
	for i in 6:
		arena.restart()
	check(arena.enemies.get_child_count()==0 and arena.stats.active_fields==0 and arena.effects.get_child_count()==0,"T37 repeated restarts clear transient nodes")
