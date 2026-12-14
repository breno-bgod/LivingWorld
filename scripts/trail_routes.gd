extends RefCounted

const CELL := 1.30
const LEG_LENGTH := 15.0
const MARGIN := 5
const MIN_COST := .40

class StreetGrid extends AStarGrid2D:
	var elevations: Dictionary = {}

	func _estimate_cost(from_id: Vector2i, to_id: Vector2i) -> float:
		return Vector2(from_id - to_id).length() * MIN_COST

	func _compute_cost(from_id: Vector2i, to_id: Vector2i) -> float:
		var distance := Vector2(from_id - to_id).length()
		var rise := absf(float(elevations.get(to_id, 0.0)) - float(elevations.get(from_id, 0.0)))
		var grade := rise / maxf(distance * CELL, 0.001)
		# A5.1: declive pesa desde cedo; penhasco é quase parede. As ruas
		# do plano (<=0,20) continuam baratas e preferidas pelo peso.
		var cost := distance * (1.0 + 2.0 * smoothstep(.10, .30, grade) + 8.0 * smoothstep(.30, .60, grade))
		if grade > .55: cost *= 30.0
		return cost

var active: Dictionary = {}
var next_plan: Dictionary = {}
var plan_tokens := 0

func begin_frame() -> void:
	plan_tokens = 2

func forget(id: int) -> void:
	active.erase(id)
	next_plan.erase(id)

func steering(id: int, start: Vector2, target: Vector2, terrain, houses: Array) -> Vector2:
	var distance := start.distance_to(target)
	if distance < 3.0:
		active.erase(id)
		return target
	var now := Time.get_ticks_msec()
	var entry: Dictionary = active.get(id, {})
	if not entry.is_empty():
		if entry.target.distance_squared_to(target) <= 2.25 and now < int(entry.expires):
			var points: PackedVector2Array = entry.points
			var cursor: int = entry.cursor
			while cursor < points.size() and start.distance_squared_to(points[cursor]) < .62 * .62:
				cursor += 1
			if cursor < points.size() and start.distance_squared_to(points[cursor]) < 12.0:
				entry.cursor = cursor
				return points[cursor]
		active.erase(id)
	if plan_tokens <= 0 or now < int(next_plan.get(id, 0)):
		return target
	plan_tokens -= 1
	next_plan[id] = now + 800 + (id % 9) * 79
	var path := calculate(start, target, terrain, houses)
	if path.size() > 1:
		active[id] = {"points": path, "cursor": 1, "target": target, "expires": now + 6800 + (id % 7) * 450}
		return path[1]
	return target

static func cell_at(point: Vector2) -> Vector2i:
	return Vector2i((point / CELL).floor())

static func point_at(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(.5, .5)) * CELL

static func calculate(start: Vector2, target: Vector2, terrain, houses: Array) -> PackedVector2Array:
	var stop := start.move_toward(target, LEG_LENGTH)
	var origin := cell_at(start)
	var finish := cell_at(stop)
	if origin == finish:
		return PackedVector2Array()
	var lo := Vector2i(mini(origin.x, finish.x), mini(origin.y, finish.y)) - Vector2i.ONE * MARGIN
	var hi := Vector2i(maxi(origin.x, finish.x), maxi(origin.y, finish.y)) + Vector2i.ONE * (MARGIN + 1)
	var area := Rect2i(lo, hi - lo)
	var nearby: Array[Dictionary] = []
	for house in houses:
		if house.get_meta("phase", -1) < 0 or house.get_meta("ruined", false):
			continue
		var point := Vector2(house.position.x, house.position.z)
		var radius: Vector2 = house.get_meta("footprint")
		if Rect2(Vector2(lo) * CELL, Vector2(area.size) * CELL).grow(radius.length()).has_point(point):
			nearby.append({"point": point, "half": radius * .5 + Vector2.ONE * .34, "angle": house.rotation.y})
	var grid := StreetGrid.new()
	grid.region = area
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for z in range(lo.y, hi.y):
		for x in range(lo.x, hi.x):
			var cell := Vector2i(x, z)
			var point := point_at(cell)
			var height: float = terrain.height(point.x, point.y)
			if terrain.has_method("bridge_height"):
				height = maxf(height,float(terrain.bridge_height(point.x,point.y)))
			grid.elevations[cell] = height
	for z in range(lo.y, hi.y):
		for x in range(lo.x, hi.x):
			var cell := Vector2i(x, z)
			var point := point_at(cell)
			var blocked: bool = point.x < 2.0 or point.y < 2.0 or point.x > 1022.0 or point.y > 1022.0
			var height: float = grid.elevations[cell]
			blocked = blocked or terrain.water_level(point.x, point.y) - height > .24
			# A5.1: parede de penhasco bloqueia (declive alto atravessável
			# em contorno não — o custo de grade e o pitch do clear_step
			# cuidam dele); cerca bloqueia.
			if not blocked and terrain.has_method("slope_at") and terrain.slope_at(point.x, point.y) > 2.75:
				blocked = true
			if not blocked and terrain.has_method("fence_distance") and terrain.fence_distance(point.x, point.y) < .75:
				blocked = true
			if not blocked:
				for plot in nearby:
					var local := (point - Vector2(plot.point)).rotated(float(plot.angle)).abs()
					if local.x < plot.half.x and local.y < plot.half.y:
						blocked = true
						break
			grid.set_point_solid(cell, blocked and cell != origin)
			var wear: float = terrain.traffic.sample(point.x, point.y)
			var street: float = terrain.village_path(point.x, point.y)
			var preference := maxf(smoothstep(.08, .65, wear), street * .45)
			grid.set_point_weight_scale(cell, lerpf(1.06, MIN_COST, preference))
	if grid.is_point_solid(finish):
		var nearest := INF
		var blocked_goal := finish
		for z in range(blocked_goal.y - 2, blocked_goal.y + 3):
			for x in range(blocked_goal.x - 2, blocked_goal.x + 3):
				var candidate := Vector2i(x, z)
				var gap := point_at(candidate).distance_squared_to(stop)
				if area.has_point(candidate) and not grid.is_point_solid(candidate) and gap < nearest:
					nearest = gap
					finish = candidate
		if nearest == INF:
			return PackedVector2Array()
	var cells := grid.get_id_path(origin, finish, true)
	var result := PackedVector2Array()
	for cell in cells:
		result.append(point_at(cell))
	return result
