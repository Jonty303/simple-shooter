extends SceneTree
## Compare identical scripted simulation ticks in separate renderer processes.
const SCENARIOS := ["idle", "movement", "normal", "dense", "stress", "fire"]
const SAMPLE_FRAMES := 240
var arena: Node
var cfg: RuntimeSettings
var player: HoverVehicle

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	change_scene_to_file("res://scenes/arena/arena.tscn")
	await scene_changed
	arena = current_scene
	cfg = arena.settings
	player = arena.player
	print("BENCH ", root.size, " / ", RenderingServer.get_current_rendering_method(), " / ", RenderingServer.get_video_adapter_name())
	print("CSV,pass,scenario,fps,mean_ms,p95_ms,primitives,draw_calls,video_MiB,mean_enemies,mean_pulses")
	for pass_index in 3:
		for scenario: String in SCENARIOS:
			await measure(pass_index, scenario)
	quit()

func measure(pass_index: int, scenario: String) -> void:
	cfg.reset()
	cfg.encounter.flying_sharks = false
	seed(303)
	cfg.debug.god_mode = true
	cfg.debug.pause_spawning = scenario != "normal"
	arena.apply_settings()
	arena.restart()
	player.controls.aim_source = "Joypad"
	cfg.controls.automatic_stick_fire = false
	if scenario in ["dense","stress"]:
		var count := 50 if scenario == "dense" else 96
		for i in count:
			arena.spawner._spawn(0,true)
			var drone: AssaultDrone = arena.enemies.get_child(-1)
			drone.position = Vector3((i%12-5.5)*1.4,0,-3.0-floori(i/12.0)*1.4)
			drone.state = AssaultDrone.State.PURSUING
	if scenario == "fire":
		cfg.weapon.shots_per_second = 60
		player.controls.trigger_held = true
	if scenario == "movement":
		Input.action_press("move_right")
	var times: Array[float] = []
	var sums := PackedFloat64Array([0,0,0,0,0])
	var warmup := 360 if scenario == "normal" else 90
	var previous := 0
	for tick in warmup+SAMPLE_FRAMES:
		if scenario == "movement":
			if tick%100 == 50:
				Input.action_release("move_right")
				Input.action_press("move_left")
			elif tick%100 == 0:
				Input.action_release("move_left")
				Input.action_press("move_right")
			player.controls.cursor = arena.get_node("Camera").unproject_position(player.position + Vector3(sin(tick*.05)*6,.85,cos(tick*.05)*6))
			player.controls.aim_source = "Mouse"
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		if tick >= warmup:
			times.append((now-previous)/1000.0)
			sums[0] += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
			sums[1] += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			sums[2] += Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0
			sums[3] += arena.active_count
			sums[4] += arena.projectiles.get_child_count()
		previous = now
	Input.action_release("move_right")
	Input.action_release("move_left")
	player.controls.trigger_held = false
	var mean: float = times.reduce(func(a,b): return a+b,0.0)/times.size()
	times.sort()
	for j in sums.size():
		sums[j] /= SAMPLE_FRAMES
	print("CSV,%d,%s,%.2f,%.3f,%.3f,%.0f,%.0f,%.2f,%.2f,%.2f" % [pass_index+1,scenario,1000/mean,mean,times[ceili(times.size()*.95)-1],sums[0],sums[1],sums[2],sums[3],sums[4]])
