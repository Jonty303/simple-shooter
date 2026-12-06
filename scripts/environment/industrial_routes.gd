class_name IndustrialRoutes
extends Node

## One-metre routing grid, inflated by the Shark hull plus clearance for rounded cell centres.
var grid := AStarGrid2D.new()

func build(obstacles: Array) -> void:
	grid.region = Rect2i(-27, -17, 55, 35)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for branch: Node in obstacles:
		for collider: CollisionShape3D in branch.find_children("*", "CollisionShape3D", true, false):
			var shape := collider.shape
			for x in range(-27, 28):
				for z in range(-17, 18):
					var pos := collider.to_local(Vector3(x, collider.global_position.y, z))
					var blocked := false
					if shape is BoxShape3D:
						blocked = absf(pos.x) <= shape.size.x * 0.5 + 0.88 and absf(pos.z) <= shape.size.z * 0.5 + 0.88
					elif shape is CylinderShape3D:
						blocked = Vector2(pos.x, pos.z).length() <= shape.radius + 0.88
					if blocked:
						grid.set_point_solid(Vector2i(x, z))

func cell(pos: Vector3) -> Vector2i:
	return Vector2i(clampi(roundi(pos.x), -27, 27), clampi(roundi(pos.z), -17, 17))

func accessible(id: Vector2i) -> Vector2i:
	if not grid.is_point_solid(id):
		return id
	for radius in range(1, 6):
		var best := id
		var score := INF
		for x in range(-radius, radius + 1):
			for z in range(-radius, radius + 1):
				var near := id + Vector2i(x,z)
				if grid.region.has_point(near) and not grid.is_point_solid(near) and id.distance_squared_to(near) < score:
					best = near
					score = id.distance_squared_to(near)
		if best != id:
			return best
	return id

func clear_segment(start: Vector3, end: Vector3) -> bool:
	var steps := maxi(1, ceili(start.distance_to(end) * 3.0))
	for i in range(1, steps + 1):
		if grid.is_point_solid(cell(start.lerp(end, float(i) / steps))):
			return false
	return true

func next_point(start: Vector3, end: Vector3) -> Vector3:
	if clear_segment(start, end):
		return end
	var first := accessible(cell(start))
	var path := grid.get_id_path(first, accessible(cell(end)))
	if path.is_empty():
		return start
	var next := Vector3(first.x, 0, first.y)
	for id in path:
		var waypoint := Vector3(id.x, 0, id.y)
		if not clear_segment(start, waypoint):
			break
		next = waypoint
	return next
