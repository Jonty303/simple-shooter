class_name VehicleInput
extends Node

var config: RuntimeSettings
var aim_source := "Mouse"
var cursor := Vector2.ZERO
var mouse_held := false
var trigger_held := false
var block_fire := false
var block_stick := false
var block_move := false
var last_stick := Vector2.ZERO
var mouse_travel := Vector2.ZERO


func _ready() -> void:
	cursor = get_viewport().get_mouse_position()


func suspend() -> void:
	mouse_held = false
	trigger_held = false
	block_move = config != null and not Input.get_vector("move_left", "move_right", "move_forward", "move_back", config.controls.movement_dead_zone).is_zero_approx()
	block_stick = config != null and not aim_stick().is_zero_approx()
	block_fire = Input.is_action_pressed("fire")


func _input(event: InputEvent) -> void:
	if event.is_action_released("fire"):
		if event is InputEventMouseButton:
			mouse_held = false
		elif event is InputEventJoypadMotion:
			trigger_held = false


func _unhandled_input(event: InputEvent) -> void:
	if config == null:
		return
	if event is InputEventMouseMotion:
		cursor = event.position
		mouse_travel += event.relative
		if mouse_travel.length() >= 2.0:
			aim_source = "Mouse"
			mouse_travel = Vector2.ZERO
	elif event is InputEventMouseButton and event.is_action_pressed("fire"):
		cursor = event.position
		aim_source = "Mouse"
		mouse_held = true
	elif event is InputEventJoypadMotion:
		if event.is_action_pressed("fire", false, true):
			aim_source = "Joypad"
			trigger_held = true
		if event.is_action("aim_left") or event.is_action("aim_forward") or event.is_action("aim_right") or event.is_action("aim_back"):
			var stick := aim_stick()
			if stick != Vector2.ZERO and (last_stick.is_zero_approx() or (stick - last_stick).length() > 0.025):
				aim_source = "Joypad"
				mouse_travel = Vector2.ZERO
				last_stick = stick
			elif stick == Vector2.ZERO:
				last_stick = stick


func movement_vector() -> Vector2:
	var value := Input.get_vector("move_left", "move_right", "move_forward", "move_back", config.controls.movement_dead_zone)
	if value.is_zero_approx():
		block_move = false
	return Vector2.ZERO if block_move else value


func aim_stick() -> Vector2:
	return Input.get_vector("aim_left", "aim_right", "aim_forward", "aim_back", config.controls.aim_dead_zone)


func update_gates() -> void:
	if not Input.is_action_pressed("fire"):
		block_fire = false
	if aim_stick().is_zero_approx():
		block_stick = false


func camera_direction(value: Vector2, camera: Camera3D) -> Vector3:
	var right := camera.global_basis.x
	right.y = 0.0
	right = right.normalized()
	return right * value.x + right.cross(Vector3.UP) * value.y


func aim_direction(camera: Camera3D, pivot: Vector3) -> Vector3:
	if aim_source == "Joypad":
		return Vector3.ZERO if block_stick else camera_direction(aim_stick(), camera)
	var point: Variant = Plane(Vector3.UP, pivot.y).intersects_ray(camera.project_ray_origin(cursor), camera.project_ray_normal(cursor))
	if point == null:
		return Vector3.ZERO
	var delta: Vector3 = point - pivot
	return delta.normalized() if delta.length_squared() > 0.0025 else Vector3.ZERO


func fire_requested() -> bool:
	var automatic := aim_source == "Joypad" and config.controls.automatic_stick_fire and not block_stick and aim_stick() != Vector2.ZERO
	return automatic or (not block_fire and (mouse_held or trigger_held))
