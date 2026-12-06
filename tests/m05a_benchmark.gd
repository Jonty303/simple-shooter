extends SceneTree
## Static render throughput in an independent fully framed dense yard.
const KIT := preload("res://scenes/environment/transfer_manifold.tscn")
const WARMUP_USEC := 2_000_000
const SAMPLE_USEC := 10_000_000
var stage := Node3D.new()
var cache := {}

func _initialize() -> void:
	run.call_deferred()

func place(key: String, pos: Vector3, yaw := 0.0) -> void:
	if not cache.has(key):
		cache[key]=load("res://scenes/environment/%s.tscn" % key)
	var node: Node3D = cache[key].instantiate()
	stage.add_child(node)
	node.position=pos
	node.rotation.y=yaw

func run() -> void:
	root.add_child(stage)
	for z in 6:
		for x in 10:
			var floor_key: String = ["deck_plate","deck_hatch","deck_sump","deck_clean"][(x+2*z)%4]
			place(floor_key,Vector3(x*4-18,-.08,z*4-10))
	for x in 10:
		var wall_key: String = ["bulkhead","bulkhead_vent","bulkhead_access"][x%3]
		place(wall_key,Vector3(x*4-18,0,-11.8))
	for i in 50:
		var x := float(i%10)*3.75-17
		var z := floorf(i/10.0)*2.05-7.75
		place(["supply","equipment","cargo"][i%3],Vector3(x,0,z),.2*(i%4))
		place(["fuel","chemical","utility"][i%3],Vector3(x+1.38,0,z+.55))
	for i in 10:
		place("cistern",Vector3((i%5)*7.8-15.6,0,3.1+floorf(i/5.0)*2.1))
	for i in 6:
		var manifold := KIT.instantiate() as Node3D
		stage.add_child(manifold)
		manifold.position=Vector3(i*6.1-15.3,0,9.5)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=29
	camera.position=Vector3(0,38,17.7)
	camera.look_at(Vector3.ZERO)
	var sun := DirectionalLight3D.new()
	stage.add_child(sun)
	sun.rotation_degrees=Vector3(-52,-34,0)
	sun.shadow_enabled=true
	var room := WorldEnvironment.new()
	room.environment=Environment.new()
	room.environment.background_mode=Environment.BG_COLOR
	room.environment.background_color=Color("#465056")
	room.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	room.environment.ambient_light_color=Color("#dadfe1")
	stage.add_child(room)
	var warmup_end := Time.get_ticks_usec()+WARMUP_USEC
	var warmup_frames := 0
	while Time.get_ticks_usec()<warmup_end:
		await RenderingServer.frame_post_draw
		warmup_frames+=1
	var times: Array[float]=[]
	var calls := 0.0
	var primitives := 0.0
	# Drain queued GPU work at the sample boundaries. The second readback is timed.
	var before := root.get_texture().get_image()
	assert(not before.is_empty())
	var t := Time.get_ticks_usec()
	var start := t
	var end := t+SAMPLE_USEC
	while t<end:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		times.append((now-t)/1000.0)
		t=now
		calls+=Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		primitives+=Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var finished := root.get_texture().get_image()
	var elapsed := (Time.get_ticks_usec()-start)/1e6
	var count := times.size()
	var mean: float=times.reduce(func(a,b):return a+b,0.0)/count
	times.sort()
	var report := {"cpu":OS.get_processor_name(),"gpu":RenderingServer.get_video_adapter_name(),
		"renderer":RenderingServer.get_current_rendering_method(),"resolution":str(root.size),
		"warmup_seconds":WARMUP_USEC/1e6,"warmup_frames":warmup_frames,"sample_seconds":SAMPLE_USEC/1e6,"frames":count,"fps":count/elapsed,"mean_ms":elapsed*1000/count,"mean_post_draw_ms":mean,"elapsed_seconds":elapsed,"p95_ms":times[ceili(count*.95)-1],
		"draw_calls":calls/count,"primitives":primitives/count,"video_mib":Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.0,
		"vsync_mode":DisplayServer.window_get_vsync_mode(),"crates":50,"barrels":50,"tanks":10,"manifolds":6,"walls":10,"tiles":60}
	var out := FileAccess.open("res://docs/m05a/performance.json",FileAccess.WRITE)
	out.store_line(JSON.stringify(report,"  "))
	out.close()
	finished.save_png("res://docs/m05a/godot/dense-yard.png")
	print(JSON.stringify(report))
	quit()
