class_name EnergyPulse
extends Node3D

@onready var sweep: ShapeCast3D = $Sweep
@onready var surface: MeshInstance3D = $Surface
@onready var light: OmniLight3D = $Light
var direction: Vector3
var speed: float
var before_sample := false
var damage: int
var remaining: float
var source: WeakRef
var faction := &"player"
var radius: float
var effects: Node3D
var outline: MeshInstance3D


func launch(breech: Vector3, origin: Vector3, heading: Vector3, config: WeaponConfig, shooter: CollisionObject3D, sweep_offset_y := 0.0, hit_enemies := false) -> void:
	direction = heading.normalized()
	speed = config.projectile_speed
	damage = config.damage
	remaining = config.projectile_lifetime
	source = weakref(shooter)
	sweep.collision_mask = 5 if faction == &"player" else (7 if hit_enemies else 3)
	radius = config.collision_radius
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	sweep.shape = sphere
	sweep.add_exception(shooter)
	surface.scale = Vector3.ONE * (2.0 * radius * config.visual_scale)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = config.projectile_colour
	surface.material_override = material
	light.light_color = config.projectile_colour
	apply_light_settings(config)
	# Check the barrel path as well: a muzzle can extend into or beyond a wall.
	sweep.position.y = sweep_offset_y
	# The visible pulse reaches the muzzle while the cast starts exactly at the breech.
	global_position = breech - Vector3.UP * sweep_offset_y
	advance(origin - global_position)


func apply_light_settings(config: WeaponConfig) -> void:
	light.visible = config.projectile_light_enabled and config.projectile_light_energy > 0
	light.light_energy = config.projectile_light_energy
	light.omni_range = config.projectile_light_range
	light.omni_attenuation = config.projectile_light_falloff


func _physics_process(delta: float) -> void:
	if is_queued_for_deletion():
		return
	advance(direction * speed * minf(delta, remaining))
	remaining -= delta
	if remaining <= 0:
		queue_free()


func advance(motion: Vector3) -> void:
	sweep.target_position = motion
	sweep.force_shapecast_update()
	if not sweep.is_colliding():
		global_position += motion
		return
	var collider := sweep.get_collider(0)
	var health := collider.get_node_or_null("Health") as HealthComponent if collider is Node else null
	if health and (faction != &"hazard" or collider is HoverVehicle or collider is EnemyActor):
		health.hit(damage, faction, source.get_ref(), sweep.get_collision_point(0), before_sample)
	elif collider is PracticeTarget and faction == &"player":
		collider.record_hit(damage)
	var effect := MeshInstance3D.new()
	effect.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effect.mesh = surface.mesh
	effect.material_override = surface.material_override
	effect.add_to_group("impact_effects")
	effects.add_child(effect)
	effect.global_position = sweep.get_collision_point(0)
	effect.scale = Vector3.ONE * 0.24
	var tween := effect.create_tween()
	tween.tween_property(effect, "scale", Vector3.ONE * 0.58, 0.08)
	tween.tween_property(effect, "scale", Vector3.ONE * 0.01, 0.08)
	tween.tween_callback(effect.queue_free)
	queue_free()


func show_collision(enabled: bool) -> void:
	if enabled and not outline:
		outline = MeshInstance3D.new()
		outline.mesh = sweep.shape.get_debug_mesh()
		sweep.add_child(outline)
	if outline:
		outline.visible = enabled
