extends RefCounted

const AXE_CONTACT := .74
const CAST_SECONDS := 1.08
const REEL_SECONDS := .78
const SWING_SECONDS := 1.22

static func chop_phase(progress: float, total: float, age: float) -> float:
	if progress < 0.0:
		return fposmod(age / SWING_SECONDS, 1.0)
	var full_swings := maxf(0.0, floorf(total / SWING_SECONDS) - 1.0)
	return fposmod(progress * (full_swings + AXE_CONTACT), 1.0)

static func chop(phase: float, building: bool) -> Array[Vector3]:
	var still := Vector3(25, -35, -20)
	var ready := Vector3(29, 54, 12) if not building else Vector3(34, 44, -10)
	var strike := Vector3(4, -32, -62) if not building else Vector3(18, -15, -45)
	var carry_axis := Vector3(.20, .60, -.77)
	var raised_axis := Vector3(.28, .84, .46)
	var hit_axis := Vector3(-.02, -.18, -1.0)
	var hand := still.lerp(ready, smoothstep(.0, .49, phase))
	var axis := carry_axis.lerp(raised_axis, smoothstep(.0, .5, phase))
	if phase > .49:
		var stroke := smoothstep(.49, AXE_CONTACT, phase)
		hand = ready.lerp(strike, stroke)
		axis = raised_axis.lerp(hit_axis, stroke)
		var recover := smoothstep(.78, 1.0, phase)
		hand = hand.lerp(still, recover)
		axis = axis.lerp(carry_axis, recover)
	return [hand, axis.normalized()]

static func fishing_phase(progress: float, total: float, age: float) -> float:
	if progress < 0.0:
		return minf(age, CAST_SECONDS)
	var elapsed := progress * total
	if elapsed < CAST_SECONDS:
		return elapsed
	var remaining := (1.0 - progress) * total
	return CAST_SECONDS + (1.0 - smoothstep(0.0, REEL_SECONDS, remaining))

static func fish(phase: float, age: float) -> Array[Vector3]:
	var relaxed := Vector3(25, -32, -28)
	var ready := Vector3(16, 37, 6)
	var cast := Vector3(19, -10, -55)
	var ready_axis := Vector3(.19, .95, .24)
	var cast_axis := Vector3(.06, .09, -1.0)
	if phase < CAST_SECONDS:
		var windup := smoothstep(0.0, .46, phase)
		var throw := smoothstep(.46, .77, phase)
		return [
			relaxed.lerp(ready, windup).lerp(cast, throw).lerp(relaxed, smoothstep(.81, CAST_SECONDS, phase)),
			Vector3(.24, .55, -.79).lerp(ready_axis, windup).lerp(cast_axis, throw).normalized(),
		]
	var pull := clampf(phase - CAST_SECONDS, 0.0, 1.0)
	var bob := sin(age * 3.0) * 1.2
	return [relaxed + Vector3(-10.0 * pull, 36.0 * pull + bob, 6.0 * pull), Vector3(.12, .24 + .68 * pull, -.94).normalized()]

static func impact_phase(phase: float, hit_at: float) -> float:
	# The pack's extension is near the middle of the clip.
	if phase < hit_at:
		return .50 * phase / hit_at
	return lerpf(.50, 1.0, (phase - hit_at) / (1.0 - hit_at))
