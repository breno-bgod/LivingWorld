extends RefCounted

const Bank = preload("res://assets/animation/rpg_pose_bank.gd")
const HIP := 0
const CHEST := 1
const HEAD := 2
const RIGHT_FOOT := 3
const LEFT_FOOT := 4
const RIGHT_HAND := 5
const LEFT_HAND := 6
const RIGHT_KNEE := 7
const LEFT_KNEE := 8
const RIGHT_ELBOW := 9
const LEFT_ELBOW := 10

static func sample(action: String, frame: int, pace: float = 0.0) -> PackedVector3Array:
	if action in ["walk", "run"]:
		var walk: Array = Bank.CLIPS.walk[frame]
		var run: Array = Bank.CLIPS.run[frame]
		var sprint: Array = Bank.CLIPS.sprint[frame]
		var result := PackedVector3Array()
		for i in walk.size():
			var running: Vector3 = run[i].lerp(sprint[i], smoothstep(.75, 1.0, pace) * .58)
			result.append(walk[i].lerp(running, pace))
		return result
	if Bank.CLIPS.has(action):
		return PackedVector3Array(Bank.CLIPS[action][frame])
	return PackedVector3Array()

static func limb_order(dir: int) -> Vector2i:
	return Vector2i(1, 0) if dir >= 5 or dir == 4 else Vector2i(0, 1)

static func project_offset(value: Vector3, dir: int) -> Vector2:
	var angle := dir * PI / 4.0
	var forwards := -value.z
	return Vector2(-value.x * cos(angle) + forwards * sin(angle), -value.y + (forwards * cos(angle) + value.x * sin(angle)) * .34)

static func foot_leads(pose: PackedVector3Array, dir: int) -> Vector2:
	if pose.is_empty():
		return Vector2.ZERO
	var order := limb_order(dir)
	return Vector2(-pose[RIGHT_FOOT + order.x].z, -pose[RIGHT_FOOT + order.y].z) / .68

static func knee_bend(root: Vector2, target: Vector2, hint: Vector2, fallback: float) -> float:
	if hint.is_zero_approx() or root.is_equal_approx(target):
		return fallback
	var perpendicular := (target - root).normalized().orthogonal()
	return lerpf(fallback, clampf(hint.dot(perpendicular) * 2.0, -.95, .95), .68)
