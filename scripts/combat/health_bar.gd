extends Node3D

## Horizontal model radius used to clear its silhouette as the camera tilts overhead.
@export var footprint_clearance := 0.0
var background: MeshInstance3D
var fill: MeshInstance3D

func _ready() -> void:
	var health: HealthComponent = get_parent().get_node("Health")
	background = _quad(1.22, 0.16, Color("#172028"))
	fill = _quad(1.16, 0.10, Color("#80edb4"))
	fill.position.z = 0.008
	health.changed.connect(_update)
	_update(health.current, health.maximum)

func _quad(width: float, height: float, colour: Color) -> MeshInstance3D:
	var surface := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(width, height)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = colour
	quad.material = material
	surface.mesh = quad
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(surface)
	return surface

func _update(current: int, maximum: int) -> void:
	visible = current > 0 and current < maximum
	var fraction := float(current) / maximum
	fill.scale.x = maxf(0.001, fraction)
	fill.position.x = (fraction - 1.0) * 0.58
	if visible:
		_face_camera()

func _process(_delta: float) -> void:
	if visible:
		_face_camera()

func _face_camera() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera:
		global_basis = camera.global_basis.orthonormalized()
		var lift := footprint_clearance * absf(global_basis.z.y)
		background.position.y = lift
		fill.position.y = lift
