extends RefCounted

const GroundSprite = preload("res://scripts/animation/ground_sprite.gd")
const Geo = preload("res://scripts/geometry.gd")
const SAMPLE_INTERVAL := .48
const FLOOR_CLEARANCE := .014

# Wildlife and regional travelers use the same solid objects as character bodies.
# The proxy reaches the feet so small rocks and horizontal logs are detected.
static func resolve(sprite: GroundSprite, terrain, target: Vector2, radius: float, height: float) -> Vector2:
	if not sprite.is_inside_tree():
		return target
	var space := sprite.get_world_3d().direct_space_state
	var shape := CapsuleShape3D.new()
	shape.radius = radius
	shape.height = maxf(radius * 2.0, height)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = Geo.STRUCTURE_LAYER
	query.margin = .012
	var lift := shape.height * .5 + FLOOR_CLEARANCE
	var start := sprite.point if sprite.tracking else target
	if not clear_at(space, query, terrain, start, lift):
		start = recover(space, query, terrain, start, lift, radius)
		if not start.is_finite():
			return start
		# A solid can stream in or move onto an occupant. Present the recovered
		# position directly rather than drawing an interpolation through it.
		sprite.point = start
	var safe := sweep(space, query, terrain, start, target, lift)
	if safe.distance_squared_to(start) > .015 or start.distance_squared_to(target) < .035:
		return safe
	var heading := (target - start).normalized()
	var step := minf(start.distance_to(target), .55)
	var best_gap := safe.distance_squared_to(target)
	for angle in [PI * .31, -PI * .31, PI * .48, -PI * .48]:
		var flank := sweep(space, query, terrain, start, start + heading.rotated(angle) * step, lift)
		var gap := flank.distance_squared_to(target)
		if gap < best_gap - .01:
			safe = flank
			best_gap = gap
	return safe

static func foot(terrain, at: Vector2, lift: float) -> Vector3:
	return Vector3(at.x, terrain.height(at.x, at.y) + lift, at.y)

static func clear_at(space: PhysicsDirectSpaceState3D, query: PhysicsShapeQueryParameters3D, terrain, at: Vector2, lift: float) -> bool:
	if terrain.depth(at.x, at.y) > .12:
		return false
	query.motion = Vector3.ZERO
	query.transform = Transform3D(Basis.IDENTITY, foot(terrain, at, lift))
	return space.intersect_shape(query, 1).is_empty()

static func recover(space: PhysicsDirectSpaceState3D, query: PhysicsShapeQueryParameters3D, terrain, start: Vector2, lift: float, radius: float) -> Vector2:
	for ring in range(1, 4):
		var distance := maxf(.44, radius * 1.8) * ring
		for i in 12:
			var candidate := start + Vector2.from_angle(float(i) * TAU / 12.0) * distance
			if clear_at(space, query, terrain, candidate, lift):
				return candidate
	return Vector2(INF, INF)

static func sweep(space: PhysicsDirectSpaceState3D, query: PhysicsShapeQueryParameters3D, terrain, start: Vector2, goal: Vector2, lift: float) -> Vector2:
	var sections := maxi(1, ceili(start.distance_to(goal) / SAMPLE_INTERVAL))
	var at := start
	var origin := foot(terrain, start, lift)
	for i in range(1, sections + 1):
		var next := start.lerp(goal, float(i) / sections)
		if terrain.depth(next.x, next.y) > .12:
			return at
		var dest := foot(terrain, next, lift)
		query.transform = Transform3D(Basis.IDENTITY, origin)
		query.motion = dest - origin
		if query.motion.length_squared() > .0000001:
			var cast := space.cast_motion(query)
			if cast.is_empty():
				return at
			if cast[0] < 1.0:
				return at.lerp(next, maxf(0.0, cast[0] - .018))
		at = next
		origin = dest
	return at
