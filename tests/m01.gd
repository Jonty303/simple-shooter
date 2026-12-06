extends SceneTree
## Run with the Godot editor binary: --headless --fixed-fps 60 --path . --script res://tests/m01.gd

var arena: Node
var player: HoverVehicle
var cfg: RuntimeSettings
var ui: CanvasLayer
var failures := 0
var checks := 0


func _initialize() -> void:
	run.call_deferred()


func check(ok: bool, label: String) -> void:
	checks += 1
	print("PASS " if ok else "FAIL ", label)
	if not ok:
		failures += 1


func ticks(count: int) -> void:
	for _i in count:
		await physics_frame


func input_event(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	input_event(event)


func axis(id: JoyAxis, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = id
	event.axis_value = value
	input_event(event)


func mouse_aim(world: Vector3) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = arena.get_node("Camera").unproject_position(world)
	motion.relative = Vector2(10, 5)
	root.push_input(motion, true)


func mouse_fire(down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = player.controls.cursor
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	root.push_input(event, true)


func run() -> void:
	change_scene_to_file("res://scenes/arena/arena.tscn")
	await scene_changed
	arena = current_scene
	player = arena.player
	cfg = arena.settings
	ui = arena.get_node("DevView")
	cfg.refreshed.connect(_range_mode)
	_range_mode()
	await ticks(3)
	await movement()
	await aiming()
	await weapons()
	await settings()
	await stress()
	print("M01: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _range_mode() -> void:
	cfg.debug.practice_targets = true
	cfg.debug.pause_spawning = true
	arena.apply_settings()


func movement() -> void:
	key(KEY_W, true)
	await ticks(3)
	check(player.velocity.z < 0 and player.velocity.length() < 6, "T01 accelerate north with W")
	key(KEY_D, true)
	await ticks(30)
	check(is_equal_approx(player.velocity.length(),6.0) and absf(player.velocity.x + player.velocity.z) < 0.01, "T03 normalized diagonal")
	key(KEY_D, false)
	key(KEY_W, false)
	var yaw := player.hull.rotation.y
	await ticks(3)
	check(player.velocity.length() > 0 and player.velocity.length() < 6, "deceleration")
	await ticks(25)
	check(player.velocity.is_zero_approx() and is_equal_approx(yaw,player.hull.rotation.y), "T08 hull holds after release")
	arena.reset_player()
	axis(JOY_AXIS_LEFT_X, 0.10)
	await ticks(12)
	check(player.position.is_zero_approx(), "movement drift rejected")
	axis(JOY_AXIS_LEFT_X, 0.575)
	await ticks(20)
	check(absf(player.velocity.x - 3.0) < 0.06, "T02 half-strength analogue movement")
	axis(JOY_AXIS_LEFT_X, 0)
	await ticks(15)
	for item in [[KEY_W,Vector3(4,0,0),2,-17.17],[KEY_W,Vector3.ZERO,2,-17.17],[KEY_S,Vector3.ZERO,2,17.17],[KEY_A,Vector3.ZERO,0,-27.17],[KEY_D,Vector3.ZERO,0,27.17]]:
		arena.reset_player()
		player.position = item[1]
		# Approach the gate off-centre to avoid the practice target on its centreline.
		if item[0] == KEY_W and item[1] == Vector3.ZERO:
			player.position.x = 1.0
			player.position.z = -6
		key(item[0], true)
		await ticks(320)
		check(absf(player.position[item[2]] - item[3]) < 0.12, "T04/T05 boundary %s from %s" % [item[0],item[1]])
		key(item[0], false)
		await ticks(2)
	arena.restart()
	await ticks(3)


func aiming() -> void:
	key(KEY_W,true)
	axis(JOY_AXIS_RIGHT_Y,1.0)
	await ticks(24)
	check(player.velocity.z < 0 and (-player.turret.global_basis.z).z > 0.99 and (-player.hull.global_basis.z).z < -0.99, "T06 northbound, turret south")
	check(player.weapon.shots > 0, "right stick auto-fire")
	key(KEY_W,false)
	axis(JOY_AXIS_RIGHT_Y,0.0)
	await ticks(2)
	var shots := player.weapon.shots
	var yaw := player.turret.rotation.y
	axis(JOY_AXIS_RIGHT_X,0.1)
	await ticks(30)
	check(player.weapon.shots == shots and is_equal_approx(player.turret.rotation.y,yaw), "T08 release holds turret, drift cannot fire")
	axis(JOY_AXIS_TRIGGER_RIGHT,1.0)
	await ticks(2)
	check(player.weapon.shots == shots+1 and is_equal_approx(player.turret.rotation.y,yaw), "trigger fires along retained heading")
	axis(JOY_AXIS_TRIGGER_RIGHT,0)
	axis(JOY_AXIS_RIGHT_X,0)
	arena.reset_player()
	var mark := Vector3(5,player.turret.position.y,2)
	mouse_aim(mark)
	await ticks(20)
	check((-player.turret.global_basis.z).dot((mark-player.turret.global_position).normalized()) > 0.999, "T09 deliberate mouse takes aim")
	cfg.camera.elevation_degrees = 43
	cfg.camera.orthographic_size = 17
	arena.apply_settings()
	mouse_aim(mark)
	await ticks(12)
	check((-player.turret.global_basis.z).dot((mark-player.turret.global_position).normalized()) > 0.999, "T16 mouse ray after pitch and zoom")
	mouse_aim(player.turret.global_position)
	yaw = player.turret.rotation.y
	await ticks(3)
	check(is_equal_approx(yaw,player.turret.rotation.y), "near-zero mouse aim holds heading")
	cfg.controls.automatic_stick_fire = false
	shots = player.weapon.shots
	for aim in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
		axis(JOY_AXIS_RIGHT_X,aim.x)
		axis(JOY_AXIS_RIGHT_Y,aim.y)
		await ticks(15)
		var front := -player.turret.global_basis.z
		check(Vector2(front.x,front.z).dot(aim)>0.99, "joypad aim %s with stationary mouse" % aim)
	check(player.weapon.shots==shots, "disable automatic fire while aiming")
	axis(JOY_AXIS_RIGHT_X,0)
	axis(JOY_AXIS_RIGHT_Y,0)
	cfg.reset()
	arena.restart()
	await ticks(2)


func weapons() -> void:
	mouse_aim(Vector3(0,0.85,-4))
	mouse_fire(true)
	await ticks(600)
	mouse_fire(false)
	check(absi(player.weapon.shots-40)<=1, "T10 ten seconds at 4/s (%d shots)" % player.weapon.shots)
	await ticks(25)
	var near: PracticeTarget = arena.targets.get_child(0)
	check(near.hits == player.weapon.shots and near.nominal_damage == 10*near.hits, "T15 target impacts and nominal damage")
	near.record_hit(0)
	var other: PracticeTarget = arena.targets.get_child(1)
	check(near.material.albedo_color == Color.WHITE and other.material.albedo_color != Color.WHITE, "target flash is local to the hit target")
	arena.reset_targets()
	check(arena.hits()==0,"reset target statistics")
	var start := player.weapon.shots
	for i in 40:
		mouse_fire(i%2 == 0)
		await ticks(1)
	mouse_fire(false)
	check(player.weapon.shots-start <= 3, "T11 tapping respects cooldown")
	cfg.weapon.shots_per_second = 10
	start = player.weapon.shots
	mouse_fire(true)
	await ticks(120)
	mouse_fire(false)
	check(absi(player.weapon.shots-start-20)<=1,"T12 live 10/s")
	arena.restart()
	await ticks(2)
	cfg.weapon.projectile_speed = 1.0
	cfg.weapon.projectile_lifetime = 0.25
	player.weapon.tick(1.0/60.0,true,cfg.weapon,player,false)
	var pulse: EnergyPulse = arena.projectiles.get_child(0)
	check(pulse.global_position.is_equal_approx(player.weapon.muzzle.global_position) and pulse.direction.dot(-player.turret.global_basis.z)>0.999,"muzzle origin and actual forward")
	var initial := pulse.position
	cfg.weapon.projectile_speed = 100
	cfg.weapon.damage = 71
	await ticks(6)
	check(pulse.speed == 1 and pulse.damage == 10 and absf(pulse.position.distance_to(initial)-0.1)<0.03,"T13 independent projectile snapshot and speed")
	await ticks(16)
	check(arena.projectiles.get_child_count()==0,"projectile lifetime")
	var thin := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.02,1.8,0.02)
	var col := CollisionShape3D.new()
	col.shape = shape
	thin.add_child(col)
	arena.add_child(thin)
	thin.position = Vector3(0.08,0.9,-2)
	await ticks(2)
	player.weapon.elapsed = INF
	player.weapon.tick(1.0/60,true,cfg.weapon,player,false)
	await ticks(3)
	check(arena.projectiles.get_child_count()==0 and arena.effects.get_child_count()>0 and near.hits==0,"T14 radius sweep catches offset 2 cm obstacle at 100 m/s")
	thin.queue_free()
	player.position = Vector3(27.15,0,0)
	player.turret.rotation.y = -PI/2
	player.weapon.elapsed = INF
	player.weapon.tick(1.0/60,true,cfg.weapon,player,false)
	var wall_pulse: EnergyPulse = arena.projectiles.get_child(0)
	check(wall_pulse.is_queued_for_deletion(),"barrel sweep catches nearby arena wall before muzzle")
	cfg.reset()
	arena.restart()
	await ticks(3)
	# Step around the target clockwise, aiming and firing inward at every sample.
	player.position = near.position + Vector3(2,0,2)
	mouse_aim(near.position + Vector3.UP*0.85)
	mouse_fire(true)
	for i in 240:
		var radial := player.position - near.position
		var tangent := Vector3(radial.z,0,-radial.x).normalized()
		var course := (tangent + radial.normalized()*(2.8-radial.length())).normalized()
		axis(JOY_AXIS_LEFT_X,course.x)
		axis(JOY_AXIS_LEFT_Y,course.z)
		mouse_aim(near.position + Vector3.UP*0.85)
		await ticks(1)
	axis(JOY_AXIS_LEFT_X,0)
	axis(JOY_AXIS_LEFT_Y,0)
	mouse_fire(false)
	check(near.hits>=10 and player.weapon.shots>=14 and player.controls.aim_source=="Mouse","T07 circle and fire using independent inputs")
	arena.restart()


func settings() -> void:
	var path := "user://m01-test-%d.json" % Time.get_ticks_usec()
	await ticks(3)
	key(KEY_D,true)
	mouse_aim(Vector3(5,0.85,2))
	mouse_fire(true)
	await ticks(5)
	key(KEY_F1,true)
	key(KEY_F1,false)
	var at := player.position
	var shots := player.weapon.shots
	await ticks(20)
	check(paused and ui.panel.visible and player.position==at and player.weapon.shots==shots,"T17 opening panel pauses simulation")
	ui.inputs["player.move_speed"].value = 12
	ui.inputs["debug.show_collisions"].button_pressed = true
	check(arena.collision_overlays.size()>=10 and arena.collision_overlays[0].visible,"runtime collision overlay")
	check(cfg.player.move_speed==12 and cfg.DEFAULTS.player.move_speed==6,"T18 live edit isolated from defaults")
	check(cfg.save_local(path)=="Settings saved." and cfg.save_local(path)=="Settings saved.","save and replace local preset")
	cfg.reset()
	check(cfg.player.move_speed==6 and ui.inputs["player.move_speed"].value==6,"T20 restore defaults and controls")
	arena.restart()
	check(cfg.load_local(path)=="Settings loaded." and cfg.player.move_speed==12,"T19 reload after restart")
	var fresh := RuntimeSettings.new()
	check(fresh.load_local(path)=="Settings loaded." and fresh.player.move_speed==12,"saved configuration loads in a fresh runtime")
	fresh.free()
	var damaged := FileAccess.open(path,FileAccess.WRITE)
	damaged.store_string('{"version":1,"player":{"move_speed":999}}')
	damaged.close()
	check("Defaults restored" in cfg.load_local(path) and cfg.player.move_speed==6,"invalid preset safely resets")
	DirAccess.remove_absolute(path)
	key(KEY_F1,true)
	key(KEY_F1,false)
	await ticks(20)
	check(not paused and player.velocity.is_zero_approx() and player.weapon.shots==0,"held inputs suppressed on resume")
	key(KEY_D,false)
	mouse_fire(false)
	await ticks(2)
	var model: Node3D = player.hull.get_node("HullModel")
	for child in model.get_children():
		child.queue_free()
	var replacement := MeshInstance3D.new()
	replacement.mesh = SphereMesh.new()
	model.add_child(replacement)
	key(KEY_D,true)
	axis(JOY_AXIS_RIGHT_X,1)
	await ticks(18)
	check(player.velocity.x>5 and player.weapon.shots>0,"T23 replace hull mesh, drive and shoot")
	key(KEY_D,false)
	axis(JOY_AXIS_RIGHT_X,0)
	check(arena.projectiles.get_child_count()>0,"active projectiles before restart")
	arena.restart()
	check(arena.projectiles.get_child_count()==0 and player.position==Vector3.ZERO and player.weapon.shots==0 and arena.hits()==0,"T21 restart clears simulation")
	await ticks(3)


func stress() -> void:
	cfg.weapon.shots_per_second = 20
	cfg.weapon.projectile_speed = 1
	cfg.weapon.projectile_lifetime = 2
	mouse_aim(Vector3(12,0.85,0))
	mouse_fire(true)
	var peak := 0
	for _i in 60:
		await ticks(60)
		peak = maxi(peak,arena.projectiles.get_child_count())
	mouse_fire(false)
	check(absi(player.weapon.shots-1200)<=1 and peak<=42,"T22 60 simulation seconds at 20/s: %d shots, peak %d at samples" % [player.weapon.shots,peak])
	await ticks(125)
	check(arena.projectiles.get_child_count()==0,"stress projectiles all expire")
