extends RefCounted
const Art = preload("res://scripts/animation/actor_art.gd")
const WIDTH := 48
const RpgMotion = preload("res://scripts/animation/rpg_motion.gd")
const Rig = preload("res://scripts/animation/humanoid_rig.gd")
const NOMINAL_HEIGHT := 60
const HEIGHT := 68
const W := WIDTH * 2
const H := HEIGHT * 2
const GROUND := 56.0
const STEPS := 16
const HAIR := [Color("#43332e"), Color("#352f35"), Color("#754738"), Color("#a77648")]
const SKIN := [Color("#ad7658"), Color("#e5b48b"), Color("#825747"), Color("#c8936a"), Color("#ebc7a9"), Color("#975e47")]
const BOOT := Color("#61483b")
const LINEN := Color("#e4d4b2")
const INK := Color("#3c3c42")
const FRAME := Basis(Vector3.UP, PI * .25) * Basis(Vector3.RIGHT, -PI * .25)
static var frames: Dictionary = {}

static func direction(facing: Vector3) -> int:
	var screen := Vector2(facing.dot(FRAME.x), -facing.dot(FRAME.y))
	return posmod(roundi(atan2(screen.x, screen.y) / (PI * .25)), 8)

static func configure(sprite: Sprite3D) -> void:
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.alpha_scissor_threshold = .40
	sprite.shaded = false
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.set_layer_mask_value(2, true)
	sprite.centered = true
	sprite.basis = FRAME

static func center_height(height: float) -> float:
	return (GROUND - HEIGHT * .5) * design_metre(height)

static func design_metre(height: float) -> float:
	return height / NOMINAL_HEIGHT

static func art_pixel_size(height: float) -> float:
	return design_metre(height) * .5

static func facing_turn(dir: int) -> float:
	return [0.0, .67, 1.0, .67, 0.0, -.67, -1.0, -.67][dir]

static func feet_for(dir: int, phase: float, travel: float, pace: float, action: String = "walk", pose: PackedVector3Array = PackedVector3Array()) -> PackedVector2Array:
	var turn := facing_turn(dir)
	var side := 1.0 if turn < 0.0 else -1.0
	var spread := lerpf(3.75, 2.25, absf(turn))
	var feet := PackedVector2Array([Vector2(24.0 + side * spread, GROUND - 2.5), Vector2(24.0 - side * spread, GROUND - 1.4)])
	if pose.is_empty() and travel > 0.0:
		pose = RpgMotion.sample(action, mini(STEPS - 1, floori(phase * STEPS)), pace)
	if pose.is_empty() or action == "idle":
		return feet
	var locomotion := action in ["walk", "run"]
	var scale := lerpf(8.0, 10.0, pace) * travel if locomotion else 7.8
	var order := RpgMotion.limb_order(dir)
	for i in 2:
		var index := order[i]
		var delta: Vector3 = pose[RpgMotion.RIGHT_FOOT + index]
		var offset := RpgMotion.project_offset(delta, dir) * scale
		if locomotion:
			offset.y = clampf(offset.y, -10.0, 1.5)
		else:
			offset.x = clampf(offset.x, -7.0, 7.0)
			offset.y = clampf(offset.y, -8.0, 1.0)
		feet[i] += offset
		feet[i].y = minf(feet[i].y, GROUND - 1.0)
	return feet

# Preserve the original projected size, with a vertical plane over the body's
# feet. A tilted plane put the upper body into nearby walls or furniture.
static func upright_basis(tilt: float = 0.0) -> Basis:
	var vertical := Basis(Vector3.UP, PI * .25) * Basis.from_scale(Vector3(1.0, sqrt(2.0), 1.0))
	return vertical * Basis(Vector3.BACK, tilt)

static func upright_offset(height: float, anchor: float = 1.0) -> Vector3:
	return Vector3.UP * (center_height(height) * sqrt(2.0) * anchor + .025)

static func step(cycle: float) -> Vector2:
	# The procedural animal poses use this stance and swing curve.
	var u := fposmod(cycle, 1.0)
	if u < .60:
		return Vector2(1.0 - 2.0 * u / .60, 0.0)
	var rise := (u - .60) / .40
	return Vector2(lerpf(-1.0, 1.0, smoothstep(0.0, 1.0, rise)), -sin(rise * PI))

static func get_frame(shirt: Color, skin: Color, hair: Color, style: int, sex: int, age: int, dir: int, action: String, frame: int, cargo: String, movement: float = 1.0, run: float = -1.0, support: Vector3i = Vector3i.ZERO, hand_target: Vector2i = Vector2i.ZERO) -> Texture2D:
	var gait := roundi(clampf(movement, 0.0, 1.0) * 4.0)
	var speed := (4 if action == "run" else 0) if run < 0.0 else roundi(clampf(run, 0.0, 1.0) * 4.0)
	var key := "%s/%s/%s/%d/%d/%d/%d/%s/%d/%s/%d/%d" % [shirt.to_html(false), skin.to_html(false), hair.to_html(false), posmod(style, 4), sex, age, dir, action, frame, cargo, gait, speed]
	key += "/%d/%d/%d/%d/%d" % [support.x, support.y, support.z, hand_target.x, hand_target.y]
	if frames.has(key):
		return frames[key]
	var painter := Art.new()
	var turn := facing_turn(dir)
	var back := dir in [3, 4, 5]
	var profile := absf(turn)
	var width := lerpf(1.0, .72, profile)
	var far_sign := 1.0 if turn < 0.0 else -1.0
	var coat := shirt.lerp(Color("#797871"), .15)
	var shade := coat.darkened(.25).lerp(Color("#404f56"), .15)
	var light := coat.lightened(.15).lerp(LINEN, .12)
	var trousers := Color("#48575a").lerp(shade, .24)
	var phase := float(frame) / STEPS
	var travel := gait / 4.0 if action in ["walk", "run"] else 0.0
	var pace := speed / 4.0
	var breath := sin(phase * TAU)
	var dip := 0.0
	var lean := 0.0
	var gesture := 0.0
	var pose := RpgMotion.sample(action, frame, pace)
	var order := RpgMotion.limb_order(dir)
	var hip := Vector2(24.0, 35.0)
	var pose_strength := travel if action in ["walk", "run"] else (.36 if action == "idle" else 1.0)
	var left_lift := 0.0
	var right_lift := 0.0
	var reach := Vector2.ZERO
	var brace := Vector2.ZERO
	var arc := sin(phase * PI)
	match action:
		"sit":
			dip = 7.0
			lean = 1.5
		"chop", "build":
			gesture = .5 - .5 * cos(phase * TAU)
			lean = gesture * 3.0
			dip = gesture * 2.0
		"fish":
			reach = Vector2(5.5, -2 + breath)
			lean = 1.1
		"swim":
			dip = 7.5
			lean = 3.5
			left_lift = 3.0 + breath * 2.0
			right_lift = 3.0 - breath * 2.0
			reach = Vector2(4.0 + breath * 4.5, -4.0 - breath * 4.0)
			brace = Vector2(3.0 - breath * 4.5, -4.0 + breath * 4.0)
		"dive":
			lean = 4.5 * arc
			left_lift = arc * 4.0
			right_lift = arc * 5.0
			reach = Vector2(4.0, -12.0) * arc
			brace = reach
		"hurt":
			lean = -3.0 * arc
			reach = Vector2(3.0, -4.0) * arc
			brace = reach
	hip.y += dip + clampf((support.x + support.y) * .29, -3.0, 3.0)
	lean += float(support.z)
	if not pose.is_empty():
		var shift := RpgMotion.project_offset(pose[RpgMotion.HIP], dir) * (8.5 * pose_strength)
		hip += shift.clamp(Vector2(-4.0, -4.0), Vector2(4.0, 7.0))
	var shoulder := hip + Vector2(turn * lean, -13.5 + breath * .32)
	var neck := Vector2(turn * (.80 + lean * .28), -8.2)
	if not pose.is_empty():
		shoulder += (RpgMotion.project_offset(pose[RpgMotion.CHEST], dir) * (12.0 * pose_strength)).clamp(Vector2(-6.0, -3.0), Vector2(6.0, 4.0))
		neck += (RpgMotion.project_offset(pose[RpgMotion.HEAD], dir) * (8.0 * pose_strength)).clamp(Vector2(-3.5, -2.5), Vector2(3.5, 3.0))
	var head := shoulder + neck
	var feet := feet_for(dir, phase, travel, pace, action, pose)
	var far_foot := feet[0] + Vector2(0, support.x - left_lift)
	var near_foot := feet[1] + Vector2(0, support.y - right_lift)
	if action == "sit":
		near_foot.x -= far_sign * 4.0
		far_foot.x -= far_sign * 3.0
	var far_shoulder := shoulder + Vector2(far_sign * 5.0 * width, -.8)
	var near_shoulder := shoulder - Vector2(far_sign * 5.8 * width, 0)
	var far_hand := far_shoulder + Vector2(far_sign * 2.8, 13.0)
	var near_hand := near_shoulder + Vector2(-far_sign * 3.3, 13.5)
	var hints := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
	if not pose.is_empty():
		var far_arm := RpgMotion.project_offset(pose[RpgMotion.RIGHT_HAND + order.x], dir) * (13.0 * pose_strength)
		var near_arm := RpgMotion.project_offset(pose[RpgMotion.RIGHT_HAND + order.y], dir) * (13.0 * pose_strength)
		far_hand += far_arm.clamp(Vector2(-11.0, -12.0), Vector2(11.0, 4.0))
		near_hand += near_arm.clamp(Vector2(-11.0, -12.0), Vector2(11.0, 4.0))
		hints[0] = RpgMotion.project_offset(pose[RpgMotion.RIGHT_KNEE + order.x], dir)
		hints[1] = RpgMotion.project_offset(pose[RpgMotion.RIGHT_KNEE + order.y], dir)
		if cargo.is_empty() and (action != "gather" or hand_target == Vector2i.ZERO):
			hints[2] = RpgMotion.project_offset(pose[RpgMotion.RIGHT_ELBOW + order.x], dir)
			hints[3] = RpgMotion.project_offset(pose[RpgMotion.RIGHT_ELBOW + order.y], dir)
	far_hand += Vector2(far_sign * brace.x, brace.y)
	near_hand += Vector2(-far_sign * reach.x, reach.y)
	if action in ["chop", "build"]:
		var hand_side := -far_sign
		near_hand = near_shoulder + Vector2(hand_side * lerpf(2.0, 9.0, gesture), lerpf(-6.0, 9.0, gesture))
		far_hand = far_hand.lerp(near_hand + Vector2(-hand_side * 3.0, 1.5), .58 if action == "chop" else .24)
	if cargo != "":
		far_hand = shoulder + Vector2(far_sign * 9.0, 10.4)
		near_hand = shoulder - Vector2(far_sign * 9.0, -9.5)
	elif action == "gather" and hand_target != Vector2i.ZERO:
		var reach_weight := smoothstep(.06, .25, phase) * (1.0 - smoothstep(.43, .84, phase))
		near_hand = near_hand.lerp(Vector2(hand_target), reach_weight)
	leg(painter, hip + Vector2(far_sign * 3.2 * width, 0), far_foot, turn, trousers.darkened(.26), false, hints[0])
	leg(painter, hip - Vector2(far_sign * 3.2 * width, 0), near_foot, turn, trousers, true, hints[1])
	arm(painter, far_shoulder, far_hand, far_sign, shade, skin.darkened(.2), hints[2])
	painter.stroke([shoulder + Vector2(0, -4.4), shoulder + Vector2(0, 1.0)], 4.1, skin.darkened(.17))
	painter.transform(shoulder, (hip.x - shoulder.x) * -2.9, Vector2(width, 1.0))
	tunic(painter, coat, shade, light, posmod(style, 4), sex, back)
	painter.end_transform()
	painter.transform(head, turn * (lean * 2.3 + breath * 1.3))
	face(painter, skin, hair, light, posmod(style, 4), age, turn, back)
	painter.end_transform()
	if cargo != "":
		bundle(painter, shoulder + Vector2(0.0, 10.0), cargo)
	near_hand = arm(painter, near_shoulder, near_hand, -far_sign, coat, skin, hints[3])
	if action in ["chop", "build", "fish"]:
		tool(painter, near_hand, action, -far_sign, gesture, breath)
	var result := painter.bake(WIDTH, HEIGHT, 2.0)
	frames[key] = result
	if frames.size() > 2400:
		frames.erase(frames.keys()[0])
	return result

static func leg(art: Art, hip: Vector2, sole: Vector2, turn: float, colors: Color, near: bool, knee_hint: Vector2) -> void:
	var chain := Rig.leg(hip, sole - Vector2(0, 2.1), turn, knee_hint)
	var knee := Rig.project(chain[1])
	var ankle := Rig.project(chain[2])
	var foot := ankle + Vector2(0, 2.1)
	art.stroke([hip, knee], 4.8, colors)
	art.stroke([knee, ankle], 3.4, colors)
	var leather := BOOT if near else BOOT.darkened(.25)
	art.stroke([ankle - Vector2(0, 1.9), foot, foot + Vector2(turn * 2.5, .1)], 3.05, leather)
	art.stroke([foot - Vector2(.5, .9), foot + Vector2(turn * 2.0, -.8)], .8, leather.lightened(.24))

static func arm(art: Art, start: Vector2, goal: Vector2, side: float, sleeve: Color, skin: Color, elbow_hint: Vector2) -> Vector2:
	var chain := Rig.arm(start, goal, side, elbow_hint)
	var elbow := Rig.project(chain[1])
	var hand := Rig.project(chain[2])
	var cuff := elbow.lerp(hand, .37)
	art.stroke([start, elbow, cuff], 3.9, sleeve)
	art.stroke([cuff, hand], 2.45, skin)
	art.oval(hand, Vector2(1.45, 1.61), skin)
	art.stroke([start + Vector2(-.6, .9), elbow + Vector2(-.6, 0)], 1.05, sleeve.lightened(.19))
	art.stroke([cuff + Vector2(-.9, -.2), cuff + Vector2(.9, -.7)], .86, sleeve.darkened(.25))
	return hand

static func tunic(art: Art, coat: Color, shade: Color, light: Color, style: int, sex: int, back: bool) -> void:
	var hem := 6.9 if sex == 1 and style != 2 else 5.7
	art.transform(Vector2.ZERO, 0, Vector2(1.0, hem / 5.7))
	art.path("M-3 -2 Q-7 -1.9 -7 1 L-5 7 Q-4 10 -6.8 15 Q-2 17 4.6 15.9 L6.6 14.7 Q4.4 10 5.4 6 L7 1.8 Q7 .1 3 -2 Q0 .1 -3 -2Z", shade)
	art.path("M-3 -1.4 Q-6 -.8 -6 1 L-4.4 7.2 Q-3.7 10.2 -5.5 14 Q-2.3 15.6 3.6 14.7 Q2.2 10.5 3.4 6.8 L4.9 .5 L2.4 -1Z", coat)
	art.path("M-5.8 .2 Q-2.3 -1.6 1.5 -.4 L.7 2.5 L-2 6.6 L-4.3 5.3Z", light)
	if style in [0, 2]:
		var wrap := "M-6 -.8 Q-4 3 1.3 4.4 L5.9 8.6 L6.9 6 Q2.3 2.7 1.4 -1.9Z" if back else "M-3.7 -2 Q-2.4 .7 .8 .6 L4.3 -1.5 L5.6 .9 L2.2 3.1 L-1.5 2.8 L-5 .1Z"
		art.path(wrap, LINEN.lerp(light, .38))
	else:
		art.path("M-4 -1.3 L-.5 2.8 L4 -1.3 L2.9 -2.1 L0 .8 L-2.7 -2.1Z", LINEN)
	art.path("M-4.8 9.9 Q.5 11.4 5.1 9.6 L5.45 11.1 Q.3 12.6 -5.3 11.4Z", BOOT)
	if not back:
		art.oval(Vector2(.65, 11.15), Vector2(1.25, .8), Color("#c3a76b"))
	art.end_transform()

static func face(art: Art, skin: Color, hair: Color, scarf: Color, style: int, age: int, turn: float, back: bool) -> void:
	var cheek := skin.darkened(.17)
	var face_x := turn * 1.3
	var h := 1.06 if age < 2 else .94
	art.transform(Vector2.ZERO, 0, Vector2(h, h))
	art.oval(Vector2(-turn * .5, -.35), Vector2(5.7, 6.4), hair.darkened(.17))
	if style == 1 or style == 2:
		art.path("M-5 -2 C-7 .5 -6 5 -7.4 8 Q-4.4 8.7 -3 6 L4 4 Q6 2 5 -2Z", hair.darkened(.10))
	if style == 1:
		art.oval(Vector2(-turn * 3.3 - .9, -6.3), Vector2(2.6, 2.4), hair)
	if not back:
		art.oval(Vector2(face_x, 1.25), Vector2(4.65, 5.15), cheek)
		art.path("M-4.8 -.8 C-4.4 -3.2 .8 -3.8 3.5 -.5 Q5 2 3.3 4.8 Q.8 6.8 -2.4 5 Q-4.3 3.2 -4.8 -.8Z", skin)
		art.oval(Vector2(-1.5 + turn, 2.4), Vector2(1.38, .94), skin.lightened(.18))
		art.oval(Vector2(-1.8 + turn * 2.75, 1.3), Vector2(.56, .71), INK)
		if absf(turn) < .8:
			art.oval(Vector2(1.9 + turn * 2.7, 1.36), Vector2(.50, .66), INK)
		if absf(turn) > .7:
			art.oval(Vector2(turn * 5, 2.15), Vector2(.87, .65), skin)
		if age == 3:
			art.path("M-3.3 4.1 Q-.2 5.3 3.7 4 L2.2 6.3 Q-.7 7.8 -2.7 5.9Z", hair)
		art.path("M-5.7 1.8 Q-7 -4.8 -2.5 -6.3 Q2 -8 5.4 -4.2 Q6.2 -2.7 5 -.1 L3.7 -2.35 Q1 -1.4 -1 -3.2 Q-3 -1.3 -4.2 .7 L-4.6 3.6Z", hair)
	else:
		art.oval(Vector2.ZERO, Vector2(5.4, 5.9), hair)
		art.path("M-5 1 Q-3.7 5.8 1.4 5.4 Q4.6 4.8 5.4 1 Q5.4 6.2 1.4 6.4 Q-3.6 6.9 -5 1Z", hair.darkened(.18))
	art.path("M-4 -3.7 Q-1.8 -7.2 2.5 -5.9 L3.3 -4.7 Q-.5 -5.7 -3.7 -2.9Z", hair.lightened(.23))
	if style == 3:
		art.path("M-5.8 -2 L-4.4 -6.7 Q.3 -8.4 3.6 -6.3 L4.9 -2.3Z", scarf.darkened(.22))
		art.path("M-6.9 -2.4 Q-1 -4.5 6 -2.5 Q7.9 -1.5 5.6 -.9 L-6.4 -.5 Q-8 -.8 -6.9 -2.4Z", scarf)
	art.end_transform()

static func tool(art: Art, hand: Vector2, action: String, side: float, gesture: float, breath: float) -> void:
	if action == "fish":
		var tip := hand + Vector2(8.6 * side, -15.5 + breath)
		art.stroke([hand, hand.lerp(tip, .63) + Vector2(-side, 0), tip], 1.1, BOOT.lightened(.31))
		art.stroke([tip, tip + Vector2(side * 1.35, 12)], .42, Color("#c5c9b1"))
		return
	var angle := lerpf(-.93, .80, gesture)
	var tip := hand + Vector2(side * sin(angle), -cos(angle)) * 8.0
	art.stroke([hand - (tip - hand).normalized(), tip], 1.6, BOOT.lightened(.22))
	var side_edge := (tip - hand).normalized().orthogonal()
	art.stroke([tip - side_edge * 2.0, tip + side_edge * 2.4], 2.8, Color("#758385"))
	if action == "chop":
		art.polygon([tip, tip + side_edge * 4.4 - Vector2(0, .9), tip + side_edge * 4.4 + Vector2(0, 2.7), tip + Vector2(0, 1.7)], Color("#b9c1b4"))

static func bundle(art: Art, middle: Vector2, cargo: String) -> void:
	art.transform(middle, -8)
	if cargo in ["log", "wood", "cargo"]:
		art.stroke([Vector2(-8, 0), Vector2(8, 0)], 5.4, Color("#896444"))
		art.stroke([Vector2(-8, -1.5), Vector2(8, -1.5)], 1.15, Color("#c29864"))
		art.oval(Vector2(8, 0), Vector2(2.0, 2.7), Color("#d0b080"))
	else:
		art.path("M-7 2 Q-8 -5 -2 -4 Q4 -6 7 -2 L7 2 Q1 5 -7 2Z", Color("#917252"))
		art.stroke([Vector2(-5, 1), Vector2(4, 2)], 1.0, Color("#c19d69"))
	art.end_transform()
