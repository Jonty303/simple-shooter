class_name FieldVisuals
extends Node3D

@onready var fan: MeshInstance3D = $Fan
@onready var lens: MeshInstance3D = $Lens
@onready var material: ShaderMaterial = fan.material_override
@onready var lamp: StandardMaterial3D = lens.material_override
var previous_state := -1
var previous_range := -1.0
var dirty := true

func update_field(tune: FieldConfig, state: int, elapsed: float, clock: float, debug: bool) -> void:
	var active := state == EnemyActor.State.DISCHARGING
	var charging := state in [EnemyActor.State.CHARGING, EnemyActor.State.CHARGED]
	fan.visible = (active and (debug or tune.show_effects)) or (charging and tune.show_effects and tune.show_warning)
	lens.visible = tune.show_effects
	if state != previous_state or dirty:
		var colour := tune.field_colour if active else tune.charge_colour
		material.set_shader_parameter("tint", colour)
		material.set_shader_parameter("active", active)
		material.set_shader_parameter("intensity", tune.discharge_intensity if active else tune.charge_intensity)
		material.set_shader_parameter("opacity", tune.field_opacity)
		material.set_shader_parameter("arcs", float(tune.arc_density))
		material.set_shader_parameter("overlay", debug and active)
		material.set_shader_parameter("decorative", tune.show_effects)
		material.set_shader_parameter("half_angle", deg_to_rad(tune.field_angle*0.5))
		previous_state = state
		dirty = false
		lamp.albedo_color = colour * (tune.discharge_intensity if active else tune.idle_intensity)
		lens.scale = Vector3.ONE * (1.6 if active else 1.0)
	if charging:
		var progress := 1.0 if state == EnemyActor.State.CHARGED else clampf(elapsed/maxf(0.001,tune.charge_duration),0,1)
		var pulse := 0.84 + 0.16*sin(clock*(12.0+10.0*progress))
		lamp.albedo_color = tune.charge_colour * lerpf(tune.idle_intensity,tune.charge_intensity,progress)*pulse
		lens.scale = Vector3.ONE * (1.0+0.55*progress*pulse)
	if fan.visible:
		material.set_shader_parameter("clock", clock)
	if previous_range != tune.field_range:
		fan.scale = Vector3(tune.field_range, 1, tune.field_range)
		fan.position.z = -tune.field_range*0.5
		previous_range = tune.field_range
