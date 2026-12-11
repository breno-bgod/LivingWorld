extends Sprite3D
# Present successive collision-resolved ground targets without snapping between samples.
var point := Vector2.ZERO
var target := Vector2.ZERO
var remaining := 0.0
var tracking := false

func track(goal: Vector2, interval: float) -> void:
	visible = goal.is_finite()
	if not visible:
		tracking = false
		return
	if not tracking or point.distance_squared_to(goal) > 25.0:
		point = goal
	tracking = true
	target = goal
	remaining = interval

func advance(dt: float) -> Vector2:
	var previous := point
	point = previous.lerp(target, minf(1.0, dt / maxf(.0001, remaining)))
	remaining = maxf(0.0, remaining - dt)
	return point - previous
