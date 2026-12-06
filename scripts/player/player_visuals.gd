extends Node
## The arena's debug selector changes presentation for this player instance only.
@onready var hull: Node3D = $"../HullPivot/HullModel"
@onready var turret: Node3D = $"../TurretPivot/TurretModel"
@onready var weapon: PulseCannon = $"../TurretPivot/Weapon"
@onready var imported_muzzle := weapon.muzzle.position
@export var reference_muzzle := Vector3(0, 0, -1.12)

@export var hit_tint: StandardMaterial3D
@onready var hit_timer: Timer = $HitTimer
var previous_overlays := {}

func _ready() -> void:
	var health: HealthComponent = $"../Health"
	health.damaged.connect(_flash)
	health.changed.connect(_health_changed)
	hit_timer.timeout.connect(_clear_flash)

func _flash(event: Dictionary) -> void:
	if not event.target.health.alive:
		return
	for attachment: Node3D in [hull,turret,weapon.get_node("WeaponModel")]:
		for mesh: MeshInstance3D in attachment.find_children("*","MeshInstance3D",true,false):
			if mesh.is_visible_in_tree() and not previous_overlays.has(mesh):
				previous_overlays[mesh] = mesh.material_overlay
				mesh.material_overlay = hit_tint
	hit_timer.start()

func _health_changed(current: int, maximum: int) -> void:
	if current == 0 or current == maximum:
		_clear_flash()

func _clear_flash() -> void:
	hit_timer.stop()
	for mesh in previous_overlays:
		if is_instance_valid(mesh):
			mesh.material_overlay = previous_overlays[mesh]
	previous_overlays.clear()

func show_reference(enabled: bool) -> void:
	_clear_flash()
	hull.get_node("ImportedHull").visible = not enabled
	turret.get_node("ImportedTurret").visible = not enabled
	hull.get_node("ReferenceHull").visible = enabled
	turret.get_node("ReferenceTurret").visible = enabled
	weapon.get_node("WeaponModel").visible = enabled
	weapon.muzzle.position = reference_muzzle if enabled else imported_muzzle
