extends RefCounted

const Geo = preload("res://scripts/geometry.gd")
const Pixel = preload("res://scripts/pixel_character.gd")
const SUPPORTED := ["idle", "walk", "run", "gather", "chop", "build", "fish", "sit"]

var correction := Vector3.ZERO
var target := Vector3.ZERO
var sample_left := 0.0
var last_position := Vector3.INF
var last_heading := Vector3.ZERO

func reset() -> void:
	correction = Vector3.ZERO
	target = Vector3.ZERO
	sample_left = 0.0
	last_position = Vector3.INF
	last_heading = Vector3.ZERO

func adapt(actor: CharacterBody3D, terrain, floor_height: Callable, heading: Vector3, motion: float, leads: Vector2, feet: PackedVector2Array, metre: float, dt: float, interval: float) -> Vector3i:
	var position := actor.global_position
	if last_position.distance_squared_to(position) > 1.5 or last_heading.dot(heading) < .15:
		reset()
	sample_left -= dt
	if sample_left <= 0.0:
		var right := Pixel.FRAME.x
		var depth := heading - right * heading.dot(right)
		var support := Vector2.ZERO
		for i in 2:
			var across := (feet[i].x - Pixel.WIDTH * .5) * metre
			var drawn := position + right * across
			var contact := drawn + depth * (leads[i] * .22 * motion)
			var floor_y := sample_support(actor, terrain, floor_height, contact, position.y)
			# The sprite is upright. Its projection can overlap a bank even
			# when the actual foot target at the far side is clear.
			floor_y = maxf(floor_y, terrain.height(drawn.x, drawn.z))
			support[i] = clampf((position.y - floor_y) / (metre * sqrt(2.0)), -7.0, 5.0)
		var head := position + heading * .26
		var tail := position - heading * .26
		var incline := clampf((floor_at(terrain, floor_height, head) - floor_at(terrain, floor_height, tail)) * 11.0, -3.0, 3.0)
		target = Vector3(support.x, support.y, incline * motion)
		if not last_position.is_finite():
			correction = target
		sample_left = interval
	last_position = position
	last_heading = heading
	correction = correction.lerp(target, 1.0 - exp(-dt * 19.0))
	return Vector3i(correction.round())

static func floor_at(terrain, floor_height: Callable, point: Vector3) -> float:
	var soil: float = terrain.height(point.x, point.z)
	return float(floor_height.call(point.x, point.z, soil)) if floor_height.is_valid() else soil

static func sample_support(actor: CharacterBody3D, terrain, floor_height: Callable, point: Vector3, reference: float) -> float:
	var ground := floor_at(terrain, floor_height, point)
	var top := Vector3(point.x, reference + .25, point.z)
	var bottom := Vector3(point.x, reference - .25, point.z)
	var ray := PhysicsRayQueryParameters3D.create(top, bottom, Geo.STRUCTURE_LAYER)
	var hit := actor.get_world_3d().direct_space_state.intersect_ray(ray)
	if not hit.is_empty() and hit.normal.y > .60:
		ground = maxf(ground, hit.position.y)
	return ground
