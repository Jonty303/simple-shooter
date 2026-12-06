@tool
extends Camera3D

@export var config: CameraConfig = preload("res://resources/defaults/camera.tres")

# Include the entry apron in the frame while keeping the gameplay plane level.
const TARGET := Vector3(0.0, 0.0, -0.8)
const DISTANCE := 32.0


func _ready() -> void:
	set_view(config.elevation_degrees, config.orthographic_size)


func set_view(elevation_degrees: float, view_height: float) -> void:
	var elevation := deg_to_rad(elevation_degrees)
	projection = PROJECTION_ORTHOGONAL
	size = view_height
	position = TARGET + Vector3(0.0, sin(elevation), cos(elevation)) * DISTANCE
	look_at_from_position(position, TARGET, Vector3.UP)
