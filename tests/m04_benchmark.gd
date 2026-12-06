extends SceneTree
## Rendered wall-clock timing with fixed simulation input. Run with --disable-vsync --fixed-fps 60.
const SAMPLES := 120
var arena: Node
var cfg: RuntimeSettings

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	change_scene_to_file("res://scenes/arena/arena.tscn")
	await scene_changed
	arena = current_scene
	cfg = arena.settings
	print("HARDWARE ", OS.get_processor_name(), " | ", RenderingServer.get_video_adapter_name(), " | ", RenderingServer.get_current_rendering_method(), " | ", root.size)
	print("CSV,scenario,population,mean_enemies,mean_fields,fps,mean_ms,p95_ms,draw_calls,primitives,video_MiB,static_MiB")
	await measure("default",15)
	for count in [15,30,50,96,128]:
		for kind in ["shark_fx", "shark_no_fx", "projectile"]:
			await measure(kind,count)
	quit()

func measure(kind: String, count: int) -> void:
	cfg.reset()
	cfg.encounter.flying_sharks = kind != "projectile"
	cfg.debug.god_mode = true
	cfg.debug.pause_spawning = kind != "default"
	cfg.encounter.max_active = count
	cfg.field.show_effects = kind != "shark_no_fx"
	# The same radial formation and engagement radius for both attack types.
	# Long exposure forces concurrent fields for the whole stress sample.
	if kind != "default":
		cfg.field.field_range = 18
		cfg.field.charge_distance = 18
		cfg.field.discharge_duration = 20
		cfg.enemy.attack_range = 18
	seed(404)
	arena.restart()
	arena.apply_settings()
	arena.player.set_physics_process(false)
	if kind != "default":
		for i in count:
			var ring := floori(i/32.0)
			var angle := TAU * (i%32)/minf(32,count) + ring*0.08
			var offset := Vector3(sin(angle),0,cos(angle))*(5.7+ring*1.6)
			arena.spawner._spawn(0,true)
			var actor: EnemyActor = arena.enemies.get_child(-1)
			actor.position = offset
			actor.get_node("HullPivot").rotation.y = atan2(offset.x,offset.z)
			actor.state = EnemyActor.State.PURSUING
	var warmup := 900 if kind=="default" else 90
	var times: Array[float] = []
	var totals := PackedFloat64Array([0,0,0,0,0,0])
	var last := 0
	for frame in warmup+SAMPLES:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		if frame >= warmup:
			times.append((now-last)/1000.0)
			totals[0] += arena.active_count
			totals[1] += arena.stats.active_fields
			totals[2] += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			totals[3] += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
			totals[4] += Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0
			totals[5] += Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0
		last = now
	for i in totals.size():
		totals[i] /= SAMPLES
	var mean: float = times.reduce(func(a,b): return a+b,0.0)/SAMPLES
	times.sort()
	print("CSV,%s,%d,%.1f,%.1f,%.1f,%.2f,%.2f,%.0f,%.0f,%.1f,%.1f" % [
		kind,count,totals[0],totals[1],1000/mean,mean,times[ceili(SAMPLES*.95)-1],totals[2],totals[3],totals[4],totals[5]])
