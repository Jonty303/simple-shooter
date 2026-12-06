extends SceneTree
## Integration checks run against the production arena at 60 physics ticks/s.

var arena: Node
var cfg: RuntimeSettings
var player: HoverVehicle
var ui: CanvasLayer
var checks := 0
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	print("PASS " if ok else "FAIL ", label)
	if not ok:
		failures += 1

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func run() -> void:
	change_scene_to_file("res://scenes/arena/arena.tscn")
	await scene_changed
	arena = current_scene
	cfg = arena.settings
	player = arena.player
	ui = arena.get_node("DevView")
	await ticks(3)
	if "--stress-only" in OS.get_cmdline_user_args():
		await stress()
		quit(1 if failures else 0)
		return
	presets_and_files()
	await combat()
	await spawning()
	await wave_arrivals()
	await conclusions()
	await playable_rounds()
	await stress()
	print("M02: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func presets_and_files() -> void:
	var expected := [[6,25,30,540,1080,10,4,18], [4,10,12,270,360,25,2,25], [9,45,50,900,1800,5,10,15]]
	cfg.player.max_health = 222
	cfg.enemy.move_speed = 7
	cfg.weapon.projectile_lifetime = 4.5
	for i in 3:
		ui._select_vehicle(i)
		var actual := [cfg.player.move_speed, cfg.player.acceleration, cfg.player.deceleration,
			cfg.player.hull_turn_speed, cfg.player.turret_turn_speed, cfg.weapon.damage,
			cfg.weapon.shots_per_second, cfg.weapon.projectile_speed]
		check(_same_numbers(actual, expected[i]), "T02–04 " + cfg.preset_title())
	check(cfg.enemy.move_speed == 7 and cfg.player.max_health == 222 and cfg.weapon.projectile_lifetime == 4.5, "presets only replace eight fields")
	ui.inputs["weapon.damage"].value = 13
	check(cfg.preset_title() == "Custom" and cfg.PRESETS[2].cannon.damage == 5, "T05 edited preset and immutable asset")
	var path := "user://m02-test-%d.json" % Time.get_ticks_usec()
	cfg.enemy_weapon.damage = 14
	cfg.encounter.batch_size = 8
	ui.inputs["lighting.sun_elevation"].value = 31
	ui.inputs["weapon.projectile_light_range"].value = 6
	ui.inputs["enemy_weapon.projectile_light_enabled"].button_pressed = false
	cfg.save_local(path)
	cfg.reset()
	ui._select_vehicle(1)
	cfg.load_local(path)
	check(cfg.preset_index == -1 and cfg.weapon.damage == 13 and cfg.enemy_weapon.damage == 14 and cfg.encounter.batch_size == 8, "T36 saved custom survives preset switching")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(data.version == 6 and is_equal_approx(cfg.weapon.projectile_light_range, 6) and not cfg.enemy_weapon.projectile_light_enabled and is_equal_approx(arena.get_node("KeyLight").rotation_degrees.x, -31), "Lighting controls survive save and load")
	data.version = 3
	data.erase("lighting")
	for section in ["weapon", "enemy_weapon"]:
		for key: String in data[section].keys():
			if key.begins_with("projectile_light_"):
				data[section].erase(key)
	var v3 := FileAccess.open(path, FileAccess.WRITE)
	v3.store_string(JSON.stringify(data))
	v3.close()
	check(cfg.load_local(path) == "Settings loaded." and cfg.weapon.damage == 13 and cfg.weapon.projectile_light_range == 2.5 and cfg.enemy_weapon.projectile_light_enabled and cfg.lighting.sun_elevation == 42, "Version 3 keeps weapon tuning and gains lighting defaults")
	data.version = 2
	data.encounter.erase("wave_extra")
	var legacy_file := FileAccess.open(path, FileAccess.WRITE)
	legacy_file.store_string(JSON.stringify(data))
	legacy_file.close()
	check(cfg.load_local(path) == "Settings loaded." and cfg.encounter.batch_size == 8 and cfg.encounter.wave_extra == 0, "older M02 saves retain fixed batches")
	data.version = 1
	for key in ["preset", "enemy", "enemy_weapon", "encounter"]:
		data.erase(key)
	data.player.erase("max_health")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	check(cfg.load_local(path) == "Settings loaded." and cfg.weapon.damage == 13 and cfg.player.move_speed == 9 and cfg.enemy.max_health == 30 and cfg.player.max_health == 100 and cfg.preset_index == -1, "T06 M01 file migration preserves tuning")
	DirAccess.remove_absolute(path)
	cfg.reset()

func _same_numbers(actual: Array, expected: Array) -> bool:
	for i in actual.size():
		if actual[i] != expected[i]:
			return false
	return true

func setup_round(total: int) -> void:
	cfg.reset()
	cfg.encounter.flying_sharks = false
	cfg.encounter.enemy_count = total
	cfg.encounter.initial_delay = 0.1
	arena.restart()

func combat() -> void:
	setup_round(2)
	cfg.encounter.max_active = 1
	check(not arena.targets.visible and arena.targets.get_child(0).collision_layer == 0, "targets disabled by default")
	await ticks(4)
	check(arena.active_count == 0, "initial delay")
	await ticks(6)
	var drone: AssaultDrone = arena.enemies.get_child(0)
	check(drone.state == drone.State.ENTERING and drone.weapon.shots == 0, "T13 entering from apron")
	await ticks(65)
	check(drone.state == drone.State.PURSUING and drone.position.z > -16.8, "T14 crosses threshold and pursues")
	cfg.debug.freeze_enemies = true
	arena.apply_settings()
	drone.position = Vector3(0,0,-5)
	await ticks(2)
	player.turret.rotation.y = 0
	player.weapon.fire(cfg.weapon, player, Vector3.FORWARD, &"player", false)
	await ticks(24)
	check(drone.health.current == 20 and arena.stats.hits == 1 and arena.stats.dealt == 10, "T07 player pulse impact and attribution")
	check(drone.get_node("HealthBarAnchor").visible, "T11 damaged drone bar")
	drone.health.hit(10, &"enemy", drone, drone.position)
	player.health.hit(11, &"player", player, player.position)
	check(drone.health.current == 20 and player.health.current == 100, "friendly damage rejected")
	cfg.player.max_health = 250
	cfg.enemy.max_health = 70
	check(player.health.maximum == 100 and drone.health.maximum == 30, "T43 living actors retain maximum HP")
	cfg.debug.freeze_enemies = false
	drone.position = Vector3(0,0,-3)
	cfg.enemy.attack_cooldown = 1
	var intervals: Array[float] = []
	drone.weapon.fired.connect(func(): intervals.append(arena.stats.elapsed))
	await ticks(160)
	check(intervals.size() >= 2 and intervals[1] - intervals[0] >= 0.99 and intervals[1] - intervals[0] < 1.08, "T15 cooldown measured shot to shot")
	check(player.health.current < 100 and arena.stats.received == 100 - player.health.current, "T08 enemy projectile removes actual HP")
	cfg.debug.god_mode = true
	arena.apply_settings()
	var previous := player.health.current
	var count := drone.weapon.shots
	await ticks(90)
	check(drone.weapon.shots > count and player.health.current == previous, "T10 God Mode preserves collision and attacks")
	arena.debug_action("restore")
	check(player.health.current == 100 and not player.get_node("HealthBarAnchor").visible, "T12 restored player hides bar")
	cfg.debug.disable_attacks = true
	arena.apply_settings()
	count = drone.weapon.shots
	await ticks(100)
	check(drone.weapon.shots == count, "T31 disabled attacks")
	cfg.debug.disable_attacks = false
	cfg.enemy.charge_time = 1
	await ticks(3)
	check(drone.state == drone.State.CHARGING and drone.get_node("AttackTelegraph").visible, "T15 charging telegraph")
	cfg.debug.freeze_enemies = true
	var left := drone.windup
	var at := drone.position
	await ticks(30)
	check(drone.position == at and drone.windup == left, "T30 freeze suspends charge")
	cfg.debug.freeze_enemies = false
	player.position.x = 8
	await ticks(62)
	check(drone.weapon.shots == count+1 and drone.committed.x > 0.8, "T16 committed charge finishes outside range")
	player.position.x = -8
	var pulse: EnergyPulse = arena.projectiles.get_child(0)
	var heading := pulse.direction
	await ticks(3)
	check(pulse.direction == heading, "T16 fired pulse retains direction")
	drone.health.hit(999, &"player", player, drone.position)
	drone.health.hit(999, &"player", player, drone.position)
	check(arena.stats.dealt == 30 and arena.stats.kills == 1 and drone.health.current == 0, "T09 overkill clamped and one death")
	check(arena.state == arena.State.RUNNING, "T24 no victory between scheduled spawns")
	await ticks(55)
	var next: AssaultDrone = arena.enemies.get_child(0)
	check(next.health.maximum == 70, "T43 new spawn receives edited HP")
	await ticks(55)
	next.position = player.position + Vector3.FORWARD * 2
	await ticks(2)
	check(next.state == next.State.CHARGING, "new drone began a charge")
	var enemy_shots: int = arena.stats.enemy_shots
	arena.debug_action("eliminate")
	await ticks(75)
	check(arena.state == arena.State.VICTORY and arena.stats.enemy_shots == enemy_shots, "T17/T25 lethal hit cancels charge and wins")
	check(arena.projectiles.get_child_count() == 0 and not player.is_physics_processing(), "T44 combat stopped")
	check(ui.results.visible and "Developer-assisted" in arena.final_summary, "T45 assisted results visible")
	ui.toggle.button_pressed = true
	ui.toggle.button_pressed = false
	check(ui.results.visible and not player.is_physics_processing(), "terminal settings round trip")
	ui.result_restart.pressed.emit()
	check(player.health.maximum == 250 and cfg.debug.god_mode and arena.stats.kills == 0 and arena.enemies.get_child_count() == 0, "T29 results restart retains settings")

func spawning() -> void:
	setup_round(5)
	cfg.encounter.batch_size = 3
	cfg.encounter.max_active = 3
	cfg.encounter.spawn_interval = 0.25
	cfg.debug.freeze_enemies = true
	await ticks(9)
	check(arena.active_count == 3 and arena.spawner.scheduled == 3, "T20 batch of three distinct lanes")
	cfg.encounter.max_active = 8
	await ticks(80)
	check(arena.spawner.scheduled == 3, "T22 occupied entrance consumes no quota")
	cfg.encounter.max_active = 1
	cfg.debug.freeze_enemies = false
	await ticks(80)
	check(arena.active_count == 3 and arena.spawner.scheduled == 3, "T21 reducing capacity retains living actors")
	cfg.debug.pause_spawning = true
	arena.debug_action("eliminate")
	await ticks(90)
	check(arena.state == arena.State.RUNNING and arena.spawner.scheduled == 3 and arena.active_count == 0, "T23 paused scheduled spawning")
	cfg.debug.pause_spawning = false
	cfg.encounter.max_active = 5
	await ticks(25)
	check(arena.spawner.scheduled == 5 and arena.active_count == 2, "T19/T23 resumed safely at quota")
	arena.debug_action("spawn", 10)
	await ticks(320)
	check(arena.stats.manual_spawns == 10 and arena.spawner.scheduled == 5 and arena.active_count == 12, "T32 debug queue respects scheduled quota")
	for drone: AssaultDrone in arena.enemies.get_children():
		if not drone.debug_spawn:
			drone.health.hit(999, &"debug", null, drone.position)
	await ticks(2)
	check(arena.state == arena.State.RUNNING and arena.remaining() == 10, "debug survivors prevent victory")
	arena.debug_action("statistics")
	check(arena.stats.scheduled_kills == 5 and arena.spawner.scheduled == 5 and arena.stats.kills == 5, "T34 reset preserves progress")
	arena.debug_action("eliminate")
	await ticks(3)
	check(arena.stats.dealt == 0 and arena.stats.hits == 0 and arena.stats.debug_kills == 15 and arena.state == arena.State.VICTORY, "T33 debug attribution")
	arena.debug_action("spawn", 1)
	check(arena.spawner.debug_pending == 0 and not arena.spawner.running, "terminal state rejects manual spawns")

func wave_arrivals() -> void:
	setup_round(30)
	var sizes: Array[int] = []
	var previous := 0
	var previous_tick := -1000
	var cadence_ok := true
	var entered := true
	for tick in 1900:
		await ticks(1)
		var issued: int = arena.spawner.scheduled
		if issued != previous:
			sizes.append(issued - previous)
			cadence_ok = cadence_ok and tick - previous_tick >= 209
			previous_tick = tick
			previous = issued
		if tick - previous_tick == 65:
			for drone: AssaultDrone in arena.enemies.get_children():
				entered = entered and drone.state != drone.State.ENTERING and drone.position.z > -16.8
			arena.debug_action("eliminate")
		if arena.state == arena.State.VICTORY:
			break
	check(previous == 30 and sizes.min() >= 4 and sizes.max() <= 5 and arena.state == arena.State.VICTORY,
		"entire default quota arrives in groups of four or five: %s" % str(sizes))
	check(cadence_ok and entered, "waves respect the interval and every lane reaches the arena")

	setup_round(10)
	cfg.encounter.batch_size = 5
	cfg.encounter.wave_extra = 0
	cfg.encounter.spawn_interval = 0.1
	cfg.encounter.max_active = 7
	cfg.debug.freeze_enemies = true
	await ticks(12)
	var survivors: Array[Node] = arena.enemies.get_children()
	check(survivors.size() == 5, "five drones spawn abreast on one physics tick")
	# Leave one blocker in the outermost lane with enough spare population capacity.
	for i in 4:
		survivors[i].health.hit(999, &"debug", null, survivors[i].position)
	await ticks(15)
	check(arena.active_count == 1 and arena.spawner.scheduled == 5, "one occupied outer lane holds the entire next wave")
	survivors[4].position.z += 4
	cfg.encounter.max_active = 5
	await ticks(5)
	check(arena.active_count == 1 and arena.spawner.scheduled == 5, "four spare slots cannot split a five-drone wave")
	cfg.encounter.max_active = 6
	await ticks(2)
	check(arena.active_count == 6 and arena.spawner.scheduled == 10, "held wave releases together when all five slots are available")

func conclusions() -> void:
	setup_round(1)
	await ticks(12)
	var before: float = arena.stats.elapsed
	ui.toggle.button_pressed = true
	var drone: AssaultDrone = arena.enemies.get_child(0)
	var at := drone.position
	await ticks(30)
	check(arena.stats.elapsed == before and drone.position == at and paused, "T37 panel pauses clock and AI")
	ui.toggle.button_pressed = false
	cfg.debug.practice_targets = true
	arena.apply_settings()
	arena.targets.get_child(0).record_hit(10)
	check(arena.hits() == 1 and arena.stats.hits == 0 and arena.remaining() == 1, "T42 practice telemetry isolated")
	var model := drone.get_node("HullPivot/HullModel")
	model.get_child(0).free()
	var replacement := MeshInstance3D.new()
	replacement.mesh = BoxMesh.new()
	model.add_child(replacement)
	await ticks(65)
	check(drone.state == drone.State.PURSUING and drone.weapon.muzzle.is_inside_tree(), "T41 replaced model retains movement and muzzle")
	arena.debug_action("eliminate")
	player.health.hit(500, &"enemy", null, Vector3.ZERO)
	await ticks(3)
	check(arena.state == arena.State.DEFEAT and arena.stats.received == 100 and ui.results.visible, "T26/T27 simultaneous deaths favour defeat")
	for i in 12:
		arena.restart()
		await ticks(9)
		arena.debug_action("spawn", 10)
		player.weapon.fire(cfg.weapon, player, Vector3.RIGHT, &"player", false)
		arena.restart()
	check(arena.projectiles.get_child_count() == 0 and arena.effects.get_child_count() == 0 and arena.enemies.get_child_count() == 0 and arena.spawner.debug_pending == 0, "T28/T38 repeat restart clears transient state")

func playable_rounds() -> void:
	setup_round(1)
	cfg.encounter.max_active = 1
	for i in 240:
		await ticks(1)
		if arena.active_count > 0 and arena.enemies.get_child(0).state == AssaultDrone.State.PURSUING:
			break
	var target: AssaultDrone = arena.enemies.get_child(0)
	# Exercise real input -> cannon -> pulse -> health -> victory with a stationary player.
	var cursor: Vector2 = arena.get_node("Camera").unproject_position(target.position + Vector3.UP * 0.85)
	var motion := InputEventMouseMotion.new()
	motion.position = cursor
	motion.relative = Vector2(10,5)
	root.push_input(motion, true)
	var click := InputEventMouseButton.new()
	click.position = cursor
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click, true)
	await ticks(180)
	click.pressed = false
	root.push_input(click, true)
	check(arena.state == arena.State.VICTORY and arena.stats.dealt == 30 and arena.stats.hits == 3 and not arena.stats.assisted, "unassisted victory through mouse and real projectiles")
	setup_round(1)
	cfg.player.max_health = 8
	arena.restart()
	await ticks(650)
	check(arena.state == arena.State.DEFEAT and arena.stats.received == 8 and not arena.stats.assisted, "unassisted defeat by a drone projectile")
	setup_round(1)
	cfg.player.move_speed = 150
	cfg.player.acceleration = 1000
	cfg.player.hull_turn_speed = 18000
	Input.action_press("move_right")
	await ticks(60)
	Input.action_release("move_right")
	check(player.position.x <= 27.18 and player.position.x > 27, "T39 extreme movement contained by the wall")

func stress() -> void:
	setup_round(240)
	cfg.encounter.max_active = 96
	cfg.encounter.batch_size = 8
	cfg.encounter.spawn_interval = 0.05
	cfg.encounter.entry_speed = 12
	cfg.enemy.attack_range = 8
	cfg.enemy.move_speed = 8
	cfg.enemy.charge_time = 0.12
	cfg.enemy.attack_cooldown = 0.25
	cfg.debug.god_mode = true
	cfg.weapon.shots_per_second = 60
	cfg.weapon.projectile_speed = 2
	cfg.player.move_speed = 150
	cfg.player.hull_turn_speed = 18000
	arena.apply_settings()
	var cursor: Vector2 = arena.get_node("Camera").unproject_position(Vector3(20, 0.85, 1))
	var click := InputEventMouseButton.new()
	click.position = cursor
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click, true)
	var peak := 0
	var rendered_samples: Array[float] = []
	var start := Time.get_ticks_msec()
	for i in 1800:
		await ticks(1)
		peak = maxi(peak, arena.projectiles.get_child_count())
		if "--stress-only" in OS.get_cmdline_user_args() and i % 60 == 59 and arena.active_count >= 90:
			rendered_samples.append(Engine.get_frames_per_second())
	click.pressed = false
	root.push_input(click, true)
	var closest := INF
	for a: AssaultDrone in arena.enemies.get_children():
		for b: AssaultDrone in arena.enemies.get_children():
			if a.get_index() < b.get_index():
				closest = minf(closest, a.position.distance_to(b.position))
	check(closest >= 0.99, "T18 closest drone centres %.3f m (1.02 m collision diameter)" % closest)
	print("Stress: 30 simulated seconds, %d ms wall, %d active, %d spawned, %d player shots, %d enemy shots, peak %d projectiles" % [
		Time.get_ticks_msec()-start, arena.active_count, arena.spawner.scheduled, arena.stats.player_shots, arena.stats.enemy_shots, peak])
	if not rendered_samples.is_empty():
		print("At 90+ active, %d one-second FPS samples: mean %.1f, min %.1f, max %.1f" % [
			rendered_samples.size(), rendered_samples.reduce(func(a, b): return a + b, 0.0) / rendered_samples.size(),
			rendered_samples.min(), rendered_samples.max()])
	check(arena.active_count >= 60 and arena.active_count <= 96 and arena.stats.enemy_shots > 500 and arena.stats.player_shots >= 1750 and peak < PulseCannon.MAX_PULSES, "T39/T40 sustained high density and firing rates")
	arena.restart()
	await ticks(3)
	check(arena.effects.get_child_count() == 0 and arena.projectiles.get_child_count() == 0, "stress cleanup")
