extends RefCounted
const RpgMotion = preload("res://scripts/animation/rpg_motion.gd")
# Proportions in unscaled character-art units. Both sides use the same lengths.
const THIGH := 10.8
const SHIN := 10.7
const UPPER_ARM := 8.1
const FOREARM := 7.9
const MIN_KNEE := 7.0
const MAX_KNEE := 143.0
const MIN_ELBOW := 5.0
const MAX_ELBOW := 149.0

static func leg(hip: Vector2, ankle: Vector2, turn: float, hint: Vector2 = Vector2.ZERO) -> PackedVector3Array:
	return chain(hip, ankle, THIGH, SHIN, RpgMotion.knee_bend(hip, ankle, hint, -turn * .89), MIN_KNEE, MAX_KNEE)

static func arm(shoulder: Vector2, wrist: Vector2, side: float, hint: Vector2 = Vector2.ZERO) -> PackedVector3Array:
	return chain(shoulder, wrist, UPPER_ARM, FOREARM, RpgMotion.knee_bend(shoulder, wrist, hint, -side * .63), MIN_ELBOW, MAX_ELBOW)

static func chain(root: Vector2, target: Vector2, upper: float, lower: float, bend_side: float, minimum: float, maximum: float) -> PackedVector3Array:
	# The bend is solved in 3D. Its hidden axis maintains bone length when a
	# front-facing limb foreshortens in the projection.
	var offset := target - root
	var distance := offset.length()
	var aim := offset / distance if distance > .0001 else Vector2.DOWN
	var reach := clampf(distance, extension(upper, lower, maximum), extension(upper, lower, minimum))
	var along := (reach * reach + upper * upper - lower * lower) / (2.0 * reach)
	var fold := sqrt(maxf(0.0, upper * upper - along * along))
	var side := aim.orthogonal() * bend_side
	var pivot := Vector3(root.x, root.y, 0)
	var direction := Vector3(aim.x, aim.y, 0)
	var pole := Vector3(side.x, side.y, sqrt(maxf(0.0, 1.0 - bend_side * bend_side)))
	return PackedVector3Array([pivot, pivot + direction * along + pole * fold, pivot + direction * reach])

static func extension(first: float, second: float, flexion: float) -> float:
	return sqrt(first * first + second * second + 2.0 * first * second * cos(deg_to_rad(flexion)))

static func project(joint: Vector3) -> Vector2:
	return Vector2(joint.x, joint.y)
