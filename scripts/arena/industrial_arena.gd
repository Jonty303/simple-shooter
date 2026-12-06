extends "res://scripts/arena/practice_arena.gd"

func _ready() -> void:
	$Routes.build([$Obstacles, $Hazards])
	for installation in $Hazards.get_children():
		if installation is SecurityTurret:
			installation.health.damaged.connect(_damage)
	super()

func apply_settings() -> void:
	super()
	for hazard in $Hazards.get_children():
		hazard.refresh(settings.hazards)

func restart() -> void:
	super()
	for hazard in $Hazards.get_children():
		hazard.reset(settings.hazards)
	var tune := settings.hazards
	if not tune.hazards_enabled or not tune.mines_enabled or not tune.turrets_enabled or not tune.chain_reactions:
		mark_assisted()

func _spawned(drone: EnemyActor) -> void:
	super(drone)
	drone.routes = $Routes
