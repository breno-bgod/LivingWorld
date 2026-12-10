extends RefCounted
# Two-bone chains in sprite-local coordinates. Joint positions are projected
# to integer pixels only when rasterized, keeping the established pixel style.
# This is a procedural skeletal renderer, not a Skeleton2D node/skin.
static func chain(root: Vector2i, target: Vector2i, bend: float, extra: float = 1.0) -> Array[Vector2i]:
	var delta := Vector2(target-root)
	var d := delta.length()
	var axis := delta.normalized() if d > .001 else Vector2.DOWN
	var normal := Vector2(-axis.y,axis.x)
	# Symmetric links; the elbow/knee folds away from the root-target axis.
	var length := maxf(5.5,d*.5+extra)
	var half := minf(d*.5,length)
	var fold := sqrt(maxf(0.0,length*length-half*half))
	var joint := Vector2(root)+axis*half+normal*fold*bend
	return [root,Vector2i(joint.round()),target]

static func humanoid(action: String, frame: int, side: bool, facing: int) -> Dictionary:
	var t := float(posmod(frame,4))*TAU/4.0
	var pose := {"lower":0,"feet":0,"foot_far":Vector2i.ZERO,"foot_near":Vector2i.ZERO,"hand_far":Vector2i.ZERO,"hand_near":Vector2i.ZERO,"knee":1.0}
	match action:
		"sit":
			pose.lower=8
			pose.foot_far=Vector2i(facing*3,0)
			pose.foot_near=Vector2i(facing*5,0)
			pose.knee=2.0
		"jump":
			pose.foot_far=Vector2i(-2,-5)
			pose.foot_near=Vector2i(2,-7)
			pose.hand_far=Vector2i(-3,-6)
			pose.hand_near=Vector2i(3,-6)
		"fall","trip","dive":
			pose.lower=4 if action=="trip" else 2
			pose.foot_far=Vector2i(-3,-3)
			pose.foot_near=Vector2i(3,-5)
			pose.hand_far=Vector2i(-4,-8)
			pose.hand_near=Vector2i(4,-8)
		"fight":
			pose.lower=2
			pose.hand_far=Vector2i(2,-8)
			pose.hand_near=Vector2i(roundi(3.0*sin(t)), -12 if frame%2==0 else -7)
			pose.foot_far=Vector2i(-3,0)
			pose.foot_near=Vector2i(3,0)
		"swim":
			pose.hand_far=Vector2i(0,roundi(4.0*sin(t)))
			pose.hand_near=Vector2i(0,-roundi(4.0*sin(t)))
			pose.foot_far=Vector2i(-2,roundi(2.0*sin(t)))
			pose.foot_near=Vector2i(2,-roundi(2.0*sin(t)))
	return pose
