extends RefCounted
const Brush = preload("res://scripts/animation/actor_art.gd")
const Person = preload("res://scripts/pixel_character.gd")
const WIDTH := 48
const HEIGHT := 38
const GROUND := 34.0
const STEPS := 12
const PALETTE := {
	"rabbit": Color("#a09179"), "deer": Color("#ad7958"), "wolf": Color("#768487"),
	"goat": Color("#d9cdb0"), "hen": Color("#b7714b"), "tiger": Color("#c07a2e"),
}
const EYE := Color("#3a3230")
const CREAM := Color("#eee0bd")
static var frames: Dictionary = {}

static func texture(kind: String, frame: int, direction: int, gait: String) -> Texture2D:
	var key := "%s/%d/%d/%s" % [kind, frame, direction, gait]
	if frames.has(key):
		return frames[key]
	var art := Brush.new()
	var phase := float(frame) / STEPS
	var breath := sin(phase * TAU)
	var forage := pow(sin(phase * PI), 2) if gait == "forage" else 0.0
	var moving := gait == "walk"
	var side: float = -1.0 if direction in [5, 6, 7] else 1.0
	var tint: Color = PALETTE[kind]
	if direction == 2 or direction == 6:
		art.transform(Vector2(24 * (1.0 - side), 0), 0.0, Vector2(side, 1.0))
		match kind:
			"rabbit":
				rabbit(art, tint, phase, breath, moving, forage)
			"hen":
				hen(art, tint, phase, breath, moving, forage)
			"tiger":
				tiger(art, tint, phase, breath, moving, forage)
			_:
				quadruped(art, kind, tint, phase, breath, moving, forage)
		art.end_transform()
	else:
		projected_pose(art, kind, tint, direction, phase, breath, moving, forage)
	var result := art.bake(WIDTH, HEIGHT, 2.0)
	frames[key] = result
	return result

static func leg(art: Brush, root: Vector2, foot: Vector2, bend: float, tint: Color, small: bool) -> void:
	var joint := root.lerp(foot, .53) + Vector2(bend, 0.0)
	art.stroke([root, joint], 2.15 if small else 2.8, tint)
	art.stroke([joint, foot], 1.35 if small else 1.8, tint.darkened(.16))
	art.stroke([foot - Vector2(.42, 0), foot + Vector2(.88, 0)], 1.28, tint.darkened(.29))

static func quadruped(art: Brush, kind: String, tint: Color, phase: float, breath: float, moving: bool, forage: float) -> void:
	var wolf := kind == "wolf"
	var goat := kind == "goat"
	var underside := tint.darkened(.27)
	var hip := Vector2(13, 22.5 if wolf else 19.5)
	var shoulder := Vector2(30.0, 21.7 if wolf else 19.2)
	var body_y := absf(sin(phase * TAU)) * .85 if moving else breath * .36
	hip.y += body_y
	shoulder.y += body_y
	var cycle := phase if moving else .30
	for i in range(4):
		var far := i < 2
		var hind := i % 2 == 0
		var root := (hip if hind else shoulder) + Vector2(-.75 if far else 1.4, -1.0 if far else 0.0)
		var stride := Person.step(cycle + ([.08, .53, .57, .02][i] if moving else 0.0))
		var foot := Vector2(root.x + stride.x * (4.4 if wolf else 4.8), GROUND - (.9 if far else 0.0) + stride.y * 4.2)
		leg(art, root, foot, -2.2 if hind else 1.7, underside.darkened(.14) if far else tint.darkened(.13), not wolf)
	art.transform(Vector2(12, hip.y - 3.0), breath * (10.0 if wolf else 4.0))
	if wolf:
		art.path("M1 -1 Q-2 -3 -5 2 Q-8.2 8 -11 7 L-11 9 Q-6 11 -2 6 L2 2Z", underside)
	else:
		art.path("M2 -1 Q-3 -4 -5.6 -2 Q-5.2 2 .2 3 L3 2Z", tint.darkened(.23))
		art.path("M1 -.6 Q-3 -3 -4.5 -2 Q-3.5 .8 0 1.1Z", tint.lightened(.29))
	art.end_transform()
	art.transform(Vector2(0, body_y))
	if wolf:
		art.path("M9 18 Q12 13 20 16 Q25 16 28 13 Q32 13 35 18 Q38 22 32 26 Q26 26 23 23 Q16 25 11 23Z", underside)
		art.path("M9.7 17.9 Q13 14.2 19.7 17 Q26 17.2 28 14 Q31 13.7 34 17.8 L32 21.8 L27 23.6 L24 21.2 Q17 23.1 12.2 21.8Z", tint)
		art.path("M22 16.9 Q28 13 32 14.7 L33 18 L27 20.8 L25.9 18.8 L19 18.7Z", tint.lightened(.22))
	else:
		art.path("M8.4 17.7 Q10 12.8 17 13.9 Q26 14.7 29.3 12.3 Q35 13.1 35.4 18.4 Q33.5 22 27.6 23.7 Q24 24.7 20 22.9 Q14 24.9 10 22.4Z", underside)
		art.path("M9.3 17.7 Q11.3 13.2 17 14.4 Q25 15.7 29 12.7 Q33.5 12.8 34.6 16.9 Q31.5 19.4 28.5 19.8 Q22 21.9 20.3 20.8 Q13 23.3 10 21.4Z", tint)
		if goat:
			art.path("M10.5 16.1 Q14 13.9 18 14.9 L22.8 15.6 Q21.3 20.2 17.8 20.7 L16 23 L11.3 22.2Z", tint.lightened(.18))
		else:
			art.path("M11.3 15.8 Q17 14.2 21.1 16.5 L22 17.6 Q15.3 16.4 12.1 18.1Z", tint.lightened(.22))
			for i in range(3):
				art.oval(Vector2(14.5 + i * 3.5, 17.9 + (i % 2) * 2.3), Vector2(.96, .61), tint.lightened(.36))
	var pivot := Vector2(29.5, 19.1 if wolf else 17.8)
	art.transform(pivot, forage * (40.0 if wolf else 59.0) + breath * (5.0 if moving else 2.9))
	if wolf:
		wolf_head(art, tint)
	else:
		grazer_head(art, tint, goat)
	art.end_transform()
	art.end_transform()

static func tiger_head(art: Brush, tint: Color) -> void:
	# Orelhas redondas, focinho curto, listras na testa.
	art.path("M-3 -2 L.4 -7.3 L4.3 -7.1 L7.8 -5.3 L9.3 -2.8 L14.1 -1.5 L13 1.1 L8.1 2.1 Q5.5 3.4 1.3 2 L-.8 4.5Z", tint)
	art.oval(Vector2(1.0, -7.6), Vector2(2.2, 2.0), tint.darkened(.22))
	art.oval(Vector2(6.8, -7.1), Vector2(2.2, 2.0), tint.darkened(.22))
	art.oval(Vector2(1.0, -7.6), Vector2(1.2, 1.1), CREAM)
	art.oval(Vector2(6.8, -7.1), Vector2(1.2, 1.1), CREAM)
	art.stroke([Vector2(3.0, -5.5), Vector2(3.0, -3.2)], 1.0, Color("#2e2018"))
	art.stroke([Vector2(5.5, -5.5), Vector2(5.5, -3.2)], 1.0, Color("#2e2018"))
	art.path("M-.4 .3 Q3 2 6.6 -.1 L9 .4 L13.1 -.3 L12.2 1.6 L8 2.4 L5.2 3.4 L1.8 4.4Z", CREAM.lerp(tint, .44))
	art.oval(Vector2(13.4, -1.15), Vector2(.82, .82), EYE)
	art.oval(Vector2(6.4, -3.3), Vector2(.72, .57), EYE)
	art.oval(Vector2(12.6, .4), Vector2(.7, .45), Color("#2e2018"))


## Fase 9: o tigre de lado — corpo esguio como o lobo, laranja com
## listras, cabeça própria. Reaproveita pernas/cauda do quadrúpede.
static func tiger(art: Brush, tint: Color, phase: float, breath: float, moving: bool, forage: float) -> void:
	var underside := tint.darkened(.27)
	var stripe := Color("#2e2018")
	var hip := Vector2(13, 22.0)
	var shoulder := Vector2(30.0, 21.2)
	var body_y := absf(sin(phase * TAU)) * .85 if moving else breath * .36
	hip.y += body_y
	shoulder.y += body_y
	var cycle := phase if moving else .30
	for i in range(4):
		var far := i < 2
		var hind := i % 2 == 0
		var root := (hip if hind else shoulder) + Vector2(-.75 if far else 1.4, -1.0 if far else 0.0)
		var stride := Person.step(cycle + ([.08, .53, .57, .02][i] if moving else 0.0))
		var foot := Vector2(root.x + stride.x * 4.6, GROUND - (.9 if far else 0.0) + stride.y * 4.2)
		leg(art, root, foot, -2.2 if hind else 1.7, underside.darkened(.14) if far else tint.darkened(.13), false)
	art.transform(Vector2(12, hip.y - 3.0), breath * 8.0)
	art.path("M1 -1 Q-2 -3 -5 2 Q-8.2 8 -11 7 L-11 9 Q-6 11 -2 6 L2 2Z", underside)
	art.end_transform()
	art.transform(Vector2(0, body_y))
	art.path("M9 18 Q12 13 20 16 Q25 16 28 13 Q32 13 35 18 Q38 22 32 26 Q26 26 23 23 Q16 25 11 23Z", underside)
	art.path("M9.7 17.9 Q13 14.2 19.7 17 Q26 17.2 28 14 Q31 13.7 34 17.8 L32 21.8 L27 23.6 L24 21.2 Q17 23.1 12.2 21.8Z", tint)
	for i in range(4):
		var x := 13.0 + float(i) * 5.2
		art.stroke([Vector2(x, 15.5), Vector2(x + 1.2, 19.5)], 1.1, stripe)
	art.path("M22 16.9 Q28 13 32 14.7 L33 18 L27 20.8 L25.9 18.8 L19 18.7Z", tint.lightened(.22))
	var pivot := Vector2(29.5, 18.6)
	art.transform(pivot, forage * 45.0 + breath * (5.0 if moving else 2.9))
	tiger_head(art, tint)
	art.end_transform()
	art.end_transform()


static func wolf_head(art: Brush, tint: Color) -> void:
	art.path("M-3 -2 L.4 -7.3 L4.3 -7.1 L7.8 -5.3 L9.3 -2.8 L14.1 -1.5 L13 1.1 L8.1 2.1 Q5.5 3.4 1.3 2 L-.8 4.5Z", tint)
	art.path("M.5 -6.1 L.2 -12 L4.7 -7 L7 -11 L7.8 -5.3 L4.4 -5.9Z", tint.darkened(.22))
	art.path("M1.1 -9.8 L3.6 -7.2 L1.4 -7Z", tint.lightened(.27))
	art.path("M-.4 .3 Q3 2 6.6 -.1 L9 .4 L13.1 -.3 L12.2 1.6 L8 2.4 L5.2 3.4 L1.8 4.4Z", CREAM.lerp(tint, .44))
	art.oval(Vector2(13.4, -1.15), Vector2(.82, .82), EYE)
	art.oval(Vector2(6.4, -3.3), Vector2(.72, .57), EYE)

static func grazer_head(art: Brush, tint: Color, goat: bool) -> void:
	art.path("M-4 2.2 Q-.8 -1.7 1.2 -8.4 L4.3 -11.9 L8.7 -11.7 L11.5 -7.6 L13.2 -5.6 Q13.2 -3.4 10.7 -3.3 L6.9 -5.7 Q6.3 -1.6 3.1 -.2 L1 2.6Z", tint)
	art.path("M-1 1.2 Q1.7 -1.5 3.4 -7.1 L5.8 -9.4 L7.2 -8.2 Q7.6 -5.9 10.9 -5.7 L13 -5 L11.1 -3.2 L7.8 -5.2 Q6.2 -1.7 2.1 1.7Z", CREAM.lerp(tint, .31))
	art.path("M5.7 -10.2 Q1.5 -12.5 -.4 -10.8 Q1 -7.7 5 -8.4Z", tint.darkened(.23))
	art.path("M.5 -10.6 Q2.5 -11.1 4.3 -9.6 L3.3 -9.3Z", tint.lightened(.26))
	art.oval(Vector2(8.3, -8.9), Vector2(.64, .58), EYE)
	art.oval(Vector2(12.45, -5.3), Vector2(.67, .62), EYE)
	var horn := Color("#82705e")
	if goat:
		art.path("M5.7 -11.1 Q5 -14.3 2.3 -16.2 Q7.2 -16.2 7.9 -11.4Z", horn)
		art.path("M8 -11.4 Q9.5 -13.6 7.5 -16 Q11 -14.9 10 -11Z", horn.lightened(.16))
		art.path("M9.2 -4.4 L9.5 -.5 Q11.8 -1 11.7 -3.8Z", tint.darkened(.28))
	else:
		art.stroke([Vector2(6, -11.7), Vector2(4.8, -15.8), Vector2(5.1, -17.0)], 1.0, horn)
		art.stroke([Vector2(5, -14.4), Vector2(2.3, -16.7)], .78, horn)
		art.stroke([Vector2(8.5, -11.8), Vector2(8.9, -15.8), Vector2(10.5, -17)], .9, horn)

static func rabbit(art: Brush, tint: Color, phase: float, breath: float, moving: bool, forage: float) -> void:
	var spring := pow(maxf(0, sin(phase * PI)), 1.5) if moving else 0.0
	var stretch := sin(phase * TAU) if moving else 0.0
	var deep := tint.darkened(.25)
	art.transform(Vector2(0, -4.7 * spring + breath * .18))
	art.oval(Vector2(7.4, 26.9), Vector2(3.2, 2.7), CREAM.lerp(tint, .25))
	art.path("M8 27 Q9 20 16 20 Q23 20 29 22.5 L33.6 27 Q32 32.4 24 32.3 Q15 35.3 8 30Z", deep)
	art.path("M8.6 26.8 Q9.9 20.5 16 20.6 Q22 20.7 28.8 23.1 L30 27.5 Q26 29.4 20 27.5 Q13 32.6 9 28.8Z", tint)
	art.oval(Vector2(15.2, 24.2), Vector2(4.3, 2.4), tint.lightened(.15))
	art.stroke([Vector2(15, 29.2), Vector2(13.7 - stretch * 3.8, 32.7), Vector2(18.7 - stretch * 5, 33.6 + spring)], 2.6, tint.darkened(.13))
	art.stroke([Vector2(29, 28), Vector2(32 + stretch * 3, 32.8 + spring)], 2.2, deep)
	art.transform(Vector2(28.0, 24.4), forage * 27.0 - breath * 5.0 - stretch * 6.5)
	art.path("M-2 -.7 Q-5 -11 -3.7 -14 Q-1.9 -16 0 -12 L1.3 -3Z", deep)
	art.path("M.3 -2 Q-.3 -12 2 -15.5 Q5 -17 5.2 -13 Q4.8 -8.3 3.4 -2Z", tint)
	art.path("M1.7 -3.4 Q1.2 -11.4 2.9 -13.9 Q4 -14.1 3.8 -12.5 L3 -4Z", Color("#bf8d7a"))
	art.path("M-3 -.5 Q-.3 -5.2 4.3 -4.3 Q7.3 -4 9.1 -.1 L11.3 1.5 Q11.2 4.2 7.6 5.1 Q.8 7.2 -2.9 3.7Z", tint.lightened(.09))
	art.path("M2.4 3.8 Q6.6 1 9.2 1.8 L11.1 2.6 Q7.4 6.5 3.4 5.4Z", CREAM.lerp(tint, .23))
	art.oval(Vector2(5.7, -.15), Vector2(.86, 1.0), EYE)
	art.oval(Vector2(10.7, 1.9), Vector2(.86, .58), Color("#805746"))
	art.end_transform()
	art.end_transform()

static func hen(art: Brush, tint: Color, phase: float, breath: float, moving: bool, forage: float) -> void:
	var gold := Color("#bc8b47")
	var comb := Color("#a65449")
	var bob := cos(phase * TAU * 2.0) * .8 if moving else breath * .32
	for i in range(2):
		var step := Person.step(phase + i * .5 if moving else .30)
		var root := Vector2(20.4 + float(i) * 3, 27.2 + bob)
		var foot := Vector2(root.x + step.x * 3.5, GROUND - .3 * i + step.y * 3.3)
		leg(art, root, foot, 1.25, gold.darkened(.18) if i == 0 else gold, true)
	art.transform(Vector2(0, bob))
	art.path("M18 24 Q11 24 6 17 Q11 19 11 15 Q16 17 19 22Z", tint.darkened(.26))
	art.path("M13 22 Q17 18 23 19 L31 21.7 Q30 31 22 31 Q15 31 12 26Z", tint)
	art.path("M14 23 Q21 19.9 25 23.9 L24.7 27.6 Q19.2 30.2 15.6 26.6Z", tint.darkened(.16))
	art.path("M16 22.8 Q21 21 24.1 23.8 L21.6 25.4 L19.2 25 L18.1 25.6 L16.1 24.4Z", tint.lightened(.24))
	art.transform(Vector2(27.7, 24), forage * 65.0 + breath * (13.5 if moving else 4.0))
	art.path("M-3.6 4 Q-4.1 .2 -1.4 -4 L.4 -8 Q2.4 -11 6.7 -9 Q10 -7.2 7.5 -4 L5.4 -2 Q4.3 5.4 1.4 5.1Z", tint.lightened(.26))
	art.path("M1.5 -9.3 Q.7 -13.7 3.4 -11.7 Q5.3 -14.5 6.2 -11.9 Q9.3 -12.7 8.3 -9.2Z", comb)
	art.path("M6 -4.7 Q9.3 -4.9 8.7 -2.3 Q7.2 -.7 6 -2.8Z", comb)
	art.path("M8.3 -7.5 L12.4 -5.8 L8.4 -4.8Z", gold.lightened(.12))
	art.oval(Vector2(6.3, -7.45), Vector2(.7, .72), EYE)
	art.end_transform()
	art.end_transform()


# Coordinates are across the animal, along its body and above the ground.
# Facing angles change the viewing depth independently of its walking phase.
static func project(point: Vector3, heading: float) -> Vector2:
	var floor_plane := Vector2(point.x, point.y).rotated(-heading)
	return Vector2(24 + floor_plane.x, 32 + floor_plane.y * .34 - point.z)

static func pose_mass(art: Brush, center: Vector2, radius: Vector2, tint: Color, shine: float = .13) -> void:
	art.oval(center, radius, tint.darkened(.25))
	art.oval(center + Vector2(0, -radius.y * .16), radius * Vector2(.91, .78), tint)
	art.oval(center + Vector2(-radius.x * .21, -radius.y * .43), radius * Vector2(.49, .32), tint.lightened(shine))

static func projected_pose(art: Brush, kind: String, tint: Color, direction: int, phase: float, breath: float, moving: bool, forage: float) -> void:
	var heading := direction * TAU / 8.0
	var front := cos(heading) > 0.0
	var small := kind in ["rabbit", "hen"]
	var wolf := kind == "wolf"
	var hop := pow(maxf(0, sin(phase * PI)), 1.5) * 3.1 if moving and kind == "rabbit" else 0.0
	var lift := hop + (absf(breath) * .52 if moving else breath * .25)
	var body_height := (7.2 if small else (12.1 if wolf or kind == "tiger" else 15.0)) + lift
	var body_width := 4.2 if small else (4.4 if wolf else 4.6)
	var half_length := 5.7 if small else 9.8
	var dark := tint.darkened(.24)
	var limbs: Array[Dictionary] = []
	for left in [-1.0, 1.0]:
		for forward in [-1.0, 1.0]:
			if kind == "hen" and forward < 0.0:
				continue
			var along: float = forward * half_length * .76
			var stride := Person.step(phase + (0.5 if left != forward else 0.0)) if moving else Vector2.ZERO
			var base := Vector3(left * body_width * .68, along, body_height - (1.6 if small else 2.7))
			var foot := Vector3(base.x * 1.16, along + stride.x * (2.65 if small else 4.5), -stride.y * 3.9 + hop)
			limbs.append({"base":project(base, heading), "foot":project(foot, heading), "depth":project(Vector3(base.x, base.y, 0), heading).y})
	limbs.sort_custom(func(a, b): return a.depth < b.depth)
	for i in limbs.size():
		var part := limbs[i]
		var leg_color := Color("#b99052") if kind == "hen" else dark
		leg(art, part.base, part.foot, (part.foot.x - part.base.x) * .12, leg_color.lightened(.09 * i), small or not wolf)

	var c := project(Vector3(0, 0, body_height), heading)
	var extent := Vector2(body_width + absf(sin(heading)) * half_length * .35, 4.1 if small else 5.25)
	pose_mass(art, c, extent, tint)
	var near_joint := project(Vector3(0, (1.0 if front else -1.0) * half_length * .61, body_height + .10), heading)
	pose_mass(art, near_joint, Vector2(body_width*.96, extent.y*.93), tint.lightened(.05) if front else tint.darkened(.04))

	var head_height := body_height + (3.6 if kind == "rabbit" else (5.3 if kind == "hen" else (4.1 if wolf or kind == "tiger" else 8.7)))
	var head_point := Vector3(0, half_length+1.0 + forage*1.2, head_height - forage*(3.2 if small else 6.3))
	var head := project(head_point, heading)
	var head_width := 3.65 if kind == "rabbit" or wolf or kind == "tiger" else (2.25 if kind == "hen" else 3.1)
	var head_radius := Vector2(head_width, 2.6 if small else 3.6)
	if not small:
		var neck := project(Vector3(0, half_length*.69, body_height+1.5), heading)
		art.stroke([neck, head], 5.1 if wolf else 4.5, tint)
	pose_mass(art, head, head_radius, tint.lightened(.08))
	match kind:
		"rabbit":
			for ear in [-1.0, 1.0]:
				var root := head + Vector2(ear*1.5, -1.7)
				var tip := root + Vector2(ear*1.35 - sin(heading)*1.3, -7.8+forage)
				art.stroke([root, tip], 2.18, dark)
				if front:
					art.stroke([root.lerp(tip,.27), tip.lerp(root,.15)], .93, Color("#b98578"))
		"hen":
			art.stroke([head + Vector2(-1.1,-2), head + Vector2(-.2,-4.0), head + Vector2(1.1,-2.5)], 1.8, Color("#a65449"))
		"wolf":
			for ear in [-1.0, 1.0]:
				var root := head + Vector2(ear*2.38,-1.4)
				art.stroke([root, root + Vector2(ear*.75,-3.9)], 2.0, dark)
		"tiger":
			# Orelhas redondas e listras na testa — sem chifres.
			for ear in [-1.0, 1.0]:
				art.oval(head + Vector2(ear*2.1,-2.6), Vector2(1.4, 1.3), dark)
			art.stroke([head + Vector2(-1.5,-2.5), head + Vector2(-1.0,-.5)], 1.0, Color("#2e2018"))
			art.stroke([head + Vector2(1.5,-2.5), head + Vector2(1.0,-.5)], 1.0, Color("#2e2018"))
		_:
			for horn in [-1.0, 1.0]:
				var root := head + Vector2(horn*1.9,-2.1)
				var tip := root + Vector2(horn*(2.0 if kind == "goat" else 3.7), -4.4 if kind == "goat" else -6.7)
				art.stroke([root, root.lerp(tip,.55) + Vector2(horn*.75,0), tip], 1.15, Color("#82705e"))
				if kind == "deer":
					art.stroke([root.lerp(tip,.53), root.lerp(tip,.49) + Vector2(-horn*1.2,-2.0)], .85, Color("#82705e"))
	if front:
		for eye in [-1.0, 1.0]:
			art.oval(head + Vector2(eye*head_width*.59, -.3), Vector2(.53, .57), EYE)
		var muzzle := project(head_point + Vector3(0, 1.4 if small else 2.35, -.9), heading)
		var snout := Color("#c19758") if kind == "hen" else CREAM.lerp(tint, .41)
		art.oval(muzzle, Vector2(1.32, .86), snout)
		if kind != "hen":
			art.oval(muzzle + Vector2(0,.25), Vector2(.7,.43), EYE)
	else:
		var rump := project(Vector3(0, -half_length*.77, body_height), heading)
		var tail := rump + Vector2(-sin(heading)*2.7, -1.3 if small else 1.8)
		if wolf:
			art.stroke([rump, tail + Vector2(-sin(heading)*2.4, 2.2)], 2.7, dark)
		else:
			art.oval(tail, Vector2(1.6, 1.4), CREAM.lerp(tint, .30))
