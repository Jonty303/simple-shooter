extends SceneTree
## Record using Godot Movie Maker. Simulate the regular actor AI and player movement.
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	change_scene_to_file("res://scenes/arena/arena.tscn")
	await scene_changed
	var arena := current_scene
	arena.settings.debug.pause_spawning = true
	arena.apply_settings()
	arena.spawner._spawn(0,true)
	var shark: FlyingShark = arena.enemies.get_child(0)
	shark.position = Vector3(0,0,-5.9)
	shark.hull.rotation.y = PI
	shark.state = EnemyActor.State.PURSUING
	var camera: Camera3D = arena.get_node("Camera")
	camera.set_view(60,10)
	camera.position += Vector3(0,0,-1.0)
	var seen := false
	var since := 0
	for i in 305:
		await physics_frame
		if shark.state == EnemyActor.State.DISCHARGING:
			seen = true
		if seen:
			since += 1
		if since == 8:
			Input.action_press("move_right")
		if since == 34:
			Input.action_release("move_right")
	Input.action_release("move_right")
	quit()
