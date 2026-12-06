extends SceneTree
## Use --fixed-fps 60. Add -- --capture with Compatibility rendering for the review frames.
var arena
var player: HoverVehicle
var turret: SecurityTurret
var popup: SecurityTurret
var camera: Camera3D
var tune: HazardConfig
var failures := 0
var checks := 0
var capture := false
const OUT := "res://docs/m05b/views/"

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
	print("PASS " if ok else "FAIL ", label)

func ticks(count: int) -> void:
	for i in count:
		await physics_frame

func photo(label: String, at: Vector3, height: float) -> void:
	if not capture:
		return
	camera.set_view(65, height)
	camera.position += at - Vector3(0, 0, -0.8)
	await RenderingServer.frame_post_draw
	var result := root.get_texture().get_image().save_jpg(OUT + label + ".jpg", 0.92)
	check(result == OK, "Saved " + label)
	camera.set_view(65, 40)

func reset_round() -> void:
	arena.restart()
	player.set_physics_process(false)

func run() -> void:
	capture = "--capture" in OS.get_cmdline_user_args()
	if capture:
		DirAccess.make_dir_recursive_absolute(OUT)
	change_scene_to_file("res://scenes/arena/industrial_arena.tscn")
	await scene_changed
	arena = current_scene
	player = arena.player
	turret = arena.get_node("Hazards/WestSentry")
	popup = arena.get_node("Hazards/EastSentry")
	camera = arena.get_node("Camera")
	tune = arena.settings.hazards
	arena.settings.debug.pause_spawning = true
	reset_round()
	await ticks(35)
	check(arena.get_node("Deck").get_child_count() >= 4 and arena.get_node("DevView").inputs.has("hazards.static_interval"), "T01 industrial floor batches and live hazard controls")
	await photo("01-arena", Vector3(0,0,-0.8), 40)
	player.position = Vector3(-10,0,-1)
	await photo("02-gravtank", player.position, 8)
	await cover_and_turrets()
	await shark_route()
	await mines()
	await settings_and_endings()
	await config_checks()
	print("M05B: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func cover_and_turrets() -> void:
	player.position = Vector3(-13,0,-1)
	await ticks(2)
	var collision := player.move_and_collide(Vector3.FORWARD * 4)
	check(collision != null and collision.get_collider() == arena.get_node("Obstacles/WestCover") and player.position.z > -3.5, "T02 tank physically stops at the barricade")
	var hp := turret.health.current
	player.weapon.fire(arena.settings.weapon, player, Vector3.FORWARD, &"player", false)
	player.weapon.tick(0.1, false, arena.settings.weapon, player, false)
	await ticks(65)
	check(turret.health.current == hp and arena.projectiles.get_child_count() == 0, "T03 player pulse is stopped by intervening cover")
	check(turret.shots == 0, "T07 sentry holds fire through cover")
	await photo("04-cover", Vector3(-13,0,-4.3), 10)
	player.position = Vector3(-9,0,-8)
	for i in 120:
		await physics_frame
		if turret.shots > 0:
			break
	check(turret.shots == 1, "T06 west sentry acquires player and fires")
	await ticks(7)
	await photo("05-static-fire", Vector3(-11,0,-8), 8)
	await ticks(35)
	check(player.health.current == player.health.maximum - tune.static_damage and arena.stats.enemy_shots == 0, "T06 hazard shot damages the player independently of enemy shots")
	player.position = Vector3(-13,0,-1)
	var count := turret.shots
	await ticks(125)
	check(count == turret.shots, "T07 moving behind cover breaks an acquired target")
	player.position = Vector3(10,0,-4)
	await ticks(12)
	check(popup.state == SecurityTurret.State.RISING and popup.shots == 0, "T08 rise telegraph precedes fire")
	await ticks(83)
	check(popup.state == SecurityTurret.State.ACTIVE and popup.shots > 0, "T08 raised gun attacks")
	await photo("06-popup",Vector3(12,0,-4), 8)
	player.position = Vector3.ZERO
	await ticks(165)
	check(popup.state == SecurityTurret.State.HIDDEN and not popup.head.visible and popup.collision_layer == 0, "T09 idle retraction returns to a traversable hatch")
	player.position = Vector3(-13,0,-12)
	player.turret.rotation.y = PI
	await ticks(1)
	for i in 4:
		player.weapon.fire(arena.settings.weapon, player, Vector3.BACK, &"player", false)
	await ticks(30)
	check(turret.state == SecurityTurret.State.DESTROYED and arena.stats.kills == 0 and arena.stats.hits == 4, "Player pulses destroy a turret without an encounter elimination")

func shark_route() -> void:
	reset_round()
	arena.settings.debug.disable_attacks = true
	player.position = Vector3(-13,0,-0.6)
	arena.spawner._spawn(0, true)
	var shark: FlyingShark = arena.enemies.get_child(0)
	await ticks(80)
	check(shark.state != EnemyActor.State.ENTERING, "T04 spawned Shark clears the entrance")
	shark.position = Vector3(-13,0,-6.7)
	shark.velocity = Vector3.ZERO
	await ticks(35)
	await photo("03-flying-shark",Vector3(-13,0,-3.6), 10)
	var cleared := false
	for i in 420:
		await physics_frame
		if shark.position.distance_to(player.position) < 2.3:
			cleared = true
			break
	check(cleared, "T04 Shark pursues around solid cover")
	arena.settings.debug.disable_attacks = false
	for i in 240:
		await physics_frame
		if shark.state == EnemyActor.State.DISCHARGING:
			break
	check(shark.state == EnemyActor.State.DISCHARGING, "T05 field charges and discharges beside cover")
	if capture:
		arena.spawner._spawn(-2, true)
		arena.spawner._spawn(2, true)
		player.position = Vector3(-9,0,-4.3)
		await ticks(45)
		await photo("10-combat",Vector3(-4,0,-6), 26)
	arena.settings.debug.freeze_enemies = true
	var frozen := shark.position
	await ticks(50)
	check(shark.position.is_equal_approx(frozen), "T16 freeze preserves the Shark position")
	arena.settings.debug.freeze_enemies = false

func mines() -> void:
	reset_round()
	await ticks(35)
	var first: ProximityMine = arena.get_node("Hazards/Mine1")
	var second: ProximityMine = arena.get_node("Hazards/Mine2")
	var third: ProximityMine = arena.get_node("Hazards/Mine3")
	await photo("07-mine-lane",Vector3(-15,0,5), 7)
	player.position = first.position + Vector3.RIGHT * 0.5
	for i in 25:
		await physics_frame
		if first.state == ProximityMine.State.SPENT:
			break
	check(player.health.current == player.health.maximum - tune.mine_damage and first.state == ProximityMine.State.SPENT, "T10/T13 one proximity explosion applies exact damage")
	await ticks(3)
	await photo("08-explosion",first.position, 7)
	await ticks(8)
	await photo("09-chain",second.position, 8)
	await ticks(65)
	check(second.state == ProximityMine.State.SPENT and third.state == ProximityMine.State.SPENT and arena.effects.get_child_count() == 0, "T12 chained blasts terminate and effects clean up")
	arena.settings.debug.god_mode = true
	arena.settings.debug.freeze_enemies = true
	reset_round()
	await ticks(35)
	arena.spawner._spawn(0,true)
	var shark: EnemyActor = arena.enemies.get_child(0)
	shark.position = first.position
	var before := shark.health.current
	await ticks(28)
	check(first.state == ProximityMine.State.SPENT and shark.health.current == before - tune.mine_damage, "T11/T14/T16 frozen enemy triggers and takes the configured blast damage")
	var solo: ProximityMine = arena.get_node("Hazards/Mine4")
	player.position = solo.position
	await ticks(20)
	check(solo.state == ProximityMine.State.SPENT and player.health.current == player.health.maximum, "T15 god mode prevents mine damage")
	reset_round()
	check(first.state == ProximityMine.State.ARMING and first.visible and arena.effects.get_child_count() == 0 and turret.health.current == tune.static_health and popup.state == SecurityTurret.State.HIDDEN, "T17 restart restores mines, both sentries and encounter state")
	arena.settings.debug.god_mode = false
	arena.settings.debug.freeze_enemies = false

func config_checks() -> void:
	var cfg: RuntimeSettings = arena.settings
	var path := "user://m05b-test-%d.json" % OS.get_process_id()
	cfg.hazards.static_interval = 2.5
	cfg.hazards.enemy_triggers_mines = false
	cfg.save_local(path)
	cfg.reset()
	cfg.load_local(path)
	check(is_equal_approx(cfg.hazards.static_interval, 2.5) and not cfg.hazards.enemy_triggers_mines, "Hazard tuning round-trips in v6")
	var old: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	old.version = 5
	old.erase("hazards")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(old))
	file.close()
	check(cfg.load_local(path) == "Settings loaded." and is_equal_approx(cfg.hazards.static_interval, 1.2) and cfg.hazards.enemy_triggers_mines, "Version 5 gains the hazard defaults")
	DirAccess.remove_absolute(path)
	tune = cfg.hazards
	cfg.debug.pause_spawning = true
	cfg.debug.disable_attacks = true
	cfg.debug.show_collisions = true
	cfg.debug.show_fps = true
	arena.apply_settings()
	reset_round()
	player.position = Vector3(-9,0,-8)
	await ticks(125)
	check(turret.shots == 0 and arena.collision_overlays.size() > 0 and arena.get_node("DevView").hud.text.contains("FPS"), "Disable attacks, collision outlines and FPS display")
	tune.turrets_enabled = false
	tune.enemy_triggers_mines = false
	cfg.debug.freeze_enemies = true
	arena.apply_settings()
	arena.spawner._spawn(0,true)
	var actor: EnemyActor = arena.enemies.get_child(0)
	var mine: ProximityMine = arena.get_node("Hazards/Mine4")
	actor.position = mine.position
	await ticks(30)
	check(mine.state == ProximityMine.State.ARMED and not turret.visible, "Independent turret and enemy-trigger switches")
	tune.damage_enemies = false
	tune.damage_player = false
	player.position = mine.position
	await ticks(25)
	check(mine.state == ProximityMine.State.SPENT and actor.health.current == actor.health.maximum and player.health.current == player.health.maximum, "Player can trigger a mine with both damage filters disabled")

func settings_and_endings() -> void:
	tune.hazards_enabled = false
	arena.apply_settings()
	check(not turret.visible and turret.collision_layer == 0 and not arena.get_node("Hazards/Mine1").visible, "Global disable removes hazards from play")
	tune.hazards_enabled = true
	tune.chain_reactions = false
	reset_round()
	await ticks(35)
	player.position = arena.get_node("Hazards/Mine1").position
	await ticks(30)
	check(arena.get_node("Hazards/Mine2").state == ProximityMine.State.ARMED, "Disabled chaining leaves neighbouring mines armed")
	tune.chain_reactions = true
	arena.debug_action("restore")
	check(player.health.current == player.health.maximum, "Restore health after blast")
	player.health.current = 1
	player.position = arena.get_node("Hazards/Mine4").position
	await ticks(65)
	check(arena.state == arena.State.DEFEAT and not arena.spawner.running, "T19 mine fatality resolves defeat")
	arena.settings.reset()
	arena.restart()
	seed(404)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	var held := false
	for i in 12000:
		await physics_frame
		if arena.state != arena.State.RUNNING:
			break
		var nearest: EnemyActor
		for drone: EnemyActor in arena.enemies.get_children():
			if drone.health.alive and (not nearest or drone.position.length_squared() < nearest.position.length_squared()):
				nearest = drone
		if nearest:
			var mouse := InputEventMouseMotion.new()
			mouse.position = camera.unproject_position(nearest.global_position + Vector3.UP * 0.85)
			mouse.relative = Vector2(3,0)
			root.push_input(mouse, true)
			if not held:
				click.position = mouse.position
				click.pressed = true
				root.push_input(click, true)
				held = true
	click.pressed = false
	root.push_input(click, true)
	check(arena.state == arena.State.VICTORY and arena.stats.scheduled_kills == 30 and not arena.stats.assisted, "T18 default 30-Shark encounter won through player aim and fire")
