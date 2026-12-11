extends RefCounted

const SEGMENTS := 12
const LEATHER := Color("#59412e")
const LINEN := Color("#e3d2a8")
const IRON := Color("#b6c0b6")

var skeleton: Skeleton3D
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var bones := PackedInt32Array()
var weights := PackedFloat32Array()
var indices := PackedInt32Array()

func build(rig: Skeleton3D, shirt: Color, skin: Color, hair: Color, style: int, sex: int, age_group: int) -> ArrayMesh:
	skeleton = rig
	var cloth := shirt.lerp(Color("#8c8964"), .24)
	var trim := LINEN.lerp(cloth, .23)
	var pants := Color("#485050").lerp(cloth.darkened(.4), .34)
	var pelvis := bone("B_Pelvis")
	var spine := bone("B_Spine")
	var waist := bone("B_Spine1")
	var chest := bone("B_Spine2")
	var neck := bone("B_Neck")
	var cut := .92 if sex == 1 else 1.0
	var wardrobe := floori((style-12)/4.0) if style >= 12 else -1
	var hem := 106.0 if wardrobe == 1 else (138.0 if wardrobe == 2 else (121.0 if style % 3 == 1 else 126.0))
	var body := [
		ring(Vector3(0, hem - 2, -2), 22 * cut, 13, pelvis),
		ring(Vector3(0, hem, -2), 26 * cut, 15, pelvis),
		ring(Vector3(0, 143, -2), 19.5 * cut, 13, pelvis, spine, .7),
		ring(Vector3(0, 159, -2), 21 * cut, 13.8, waist),
		ring(Vector3(0, 179, -2), 25 * cut, 15.5, waist, chest, .65),
		ring(Vector3(0, 196, -2), 31 * cut, 14.6, chest),
		ring(Vector3(0, 205, -2), 27 * cut, 12.8, chest),
		ring(Vector3(0, 213, -1), 12 * cut, 9.5, chest, neck, .25),
		ring(Vector3(0, 214, -1), .2, .2, neck),
	]
	sweep(body, Vector3.RIGHT, cloth)
	if wardrobe == 1:
		oval(Vector3(0, 197, 11), Vector3(29, 10, 5), chest, trim, 5)
	elif wardrobe == 2:
		oval(Vector3(0,166,-15), Vector3(15,23,3), spine, LEATHER.lightened(.19), 5)
	sweep([
		ring(Vector3(0, hem, -2), 26.1 * cut, 15.2, pelvis),
		ring(Vector3(0, hem + 3.3, -2), 25.4 * cut, 15, pelvis),
	], Vector3.RIGHT, cloth.darkened(.22))
	sweep([
		ring(Vector3(0, 140, -2), 21.9 * cut, 14.7, pelvis, spine, .5),
		ring(Vector3(0, 145, -2), 21.0 * cut, 14.6, pelvis, spine, .75),
	], Vector3.RIGHT, LEATHER)
	oval(Vector3(0, 142.7, -17.4), Vector3(4.4, 3.2, 1.5), spine, Color("#be9862"), 4)
	oval(Vector3(0, 142.7, -18.4), Vector3(2.8, 1.6, .7), spine, LEATHER, 4)
	oval(Vector3(-17 * cut, 139, -11), Vector3(6.5, 7.6, 4.5), pelvis, LEATHER.lightened(.16))
	sweep([
		ring(Vector3(0, 207, -1), 12, 9.6, chest),
		ring(Vector3(0, 213, -1), 13.1, 10.4, chest),
		ring(Vector3(0, 217, -1), 10, 8.4, neck),
	], Vector3.RIGHT, trim)
	oval(Vector3(-5, 207, -11.3), Vector3(5.6, 5.9, 3.5), chest, trim.darkened(.11))
	oval(Vector3(0, 220, 0), Vector3(8.8, 15, 8.5), neck, skin.darkened(.13))
	for side in ["L", "R"]:
		leg(side, pants)
		arm(side, cloth, trim, skin, style)
	head(skin, hair, style, age_group)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func bone(label: String) -> int:
	return skeleton.find_bone(label)

func rest(index: int) -> Vector3:
	return skeleton.get_bone_global_rest(index).origin

func ring(center: Vector3, a: float, b: float, primary: int, secondary: int = -1, influence: float = 0.0) -> Array:
	return [center, a, b, primary, secondary if secondary >= 0 else primary, influence]

func leg(side: String, pants: Color) -> void:
	var thigh := bone("B_%s_Thigh" % side)
	var shin := bone("B_%s_Calf" % side)
	var ankle := bone("B_%s_Foot" % side)
	var toe := bone("B_%s_Toe0" % side)
	var upper := rest(thigh)
	var knee := rest(shin)
	var foot := rest(ankle)
	sweep([
		ring(upper + Vector3.UP * 10, 13.6, 12.6, thigh),
		ring(upper.lerp(knee, .4), 12.5, 11, thigh),
		ring(upper.lerp(knee, .88), 10.7, 9.6, thigh, shin, .25),
		ring(knee, 10, 9.5, thigh, shin, .5),
		ring(knee.lerp(foot, .19), 9.5, 8.5, shin),
		ring(knee.lerp(foot, .60), 8, 7.2, shin),
		ring(knee.lerp(foot, .73), 7.4, 7.2, shin),
	], Vector3.RIGHT, pants)
	sweep([
		ring(knee.lerp(foot, .59), 9.5, 8.5, shin),
		ring(knee.lerp(foot, .66), 8.9, 8.1, shin),
		ring(foot, 8.2, 9.2, ankle),
		ring(foot - Vector3.UP * 6, 8.4, 8.3, ankle),
	], Vector3.RIGHT, LEATHER)
	var sole := Vector3(foot.x, 5.8, (foot.z + rest(toe).z) * .5)
	oval(sole, Vector3(9.5, 8.0, 16.1), ankle, LEATHER.lightened(.13), 7)
	oval(sole + Vector3(0, -4.8, -.6), Vector3(9.7, 2.7, 16.6), ankle, LEATHER.darkened(.36), 4)

func arm(side: String, cloth: Color, trim: Color, skin: Color, style: int) -> void:
	var chest := bone("B_Spine2")
	var upper_bone := bone("B_%s_UpperArm" % side)
	var fore_bone := bone("B_%s_Forearm" % side)
	var hand_bone := bone("B_%s_Hand" % side)
	var upper := rest(upper_bone)
	var elbow := rest(fore_bone)
	var wrist := rest(hand_bone)
	var cuff := elbow.lerp(wrist, .34 if style % 2 == 0 else .57)
	var shoulder := upper.lerp(rest(chest), .32)
	sweep([
		ring(shoulder, 11.2, 11.8, chest, upper_bone, .64),
		ring(upper, 12.4, 11.5, upper_bone),
		ring(upper.lerp(elbow, .66), 9.8, 9.2, upper_bone),
		ring(elbow, 9.1, 8.7, upper_bone, fore_bone, .52),
		ring(cuff, 7.8, 7.5, fore_bone),
	], Vector3.UP, cloth.darkened(.075))
	var cuff_end := cuff.lerp(wrist, .15)
	sweep([
		ring(cuff, 8.1, 7.7, fore_bone),
		ring(cuff_end, 7.6, 7.0, fore_bone),
	], Vector3.UP, trim.darkened(.14))
	sweep([
		ring(cuff_end, 6.8, 6.5, fore_bone),
		ring(wrist, 5.4, 5.3, fore_bone, hand_bone, .48),
		ring(wrist + (wrist - elbow).normalized() * 3, 5.4, 5.4, hand_bone),
	], Vector3.UP, skin.darkened(.055))
	var hand_end := rest(bone("B_%s_Finger2" % side))
	var palm := wrist.lerp(hand_end, .54)
	oval(palm, Vector3(absf(hand_end.x - wrist.x) * .62, 5.4, 7.0), hand_bone, skin, 7)
	for digit in [0, 1, 2, 3, 4]:
		var index := bone("B_%s_Finger%d" % [side, digit])
		var joint := rest(index)
		oval(joint + (wrist - elbow).normalized() * 2.0, Vector3(4.6 if digit == 0 else 5.5, 3.0, 2.8), index, skin.darkened(.05), 5)

func head(skin: Color, hair: Color, style: int, age_group: int) -> void:
	var index := bone("B_Head")
	var top := rest(index)
	var youthful := 1.07 if age_group <= 1 else 1.0
	var face := top + Vector3(0, 7, -3)
	oval(face, Vector3(18.5 * youthful, 23.0 * youthful, 17.7 * youthful), index, skin, 9)
	oval(face + Vector3(0, -3.5, -16.0), Vector3(4.3, 5.6, 5.0), index, skin.lightened(.13), 6)
	oval(face + Vector3(0, -13.2, -13.5), Vector3(5.1, 1.4, 1.3), index, skin.darkened(.32), 4)
	for side in [-1, 1]:
		oval(face + Vector3(side * 18.1, -1.4, .5), Vector3(4.4, 6.2, 4.6), index, skin.darkened(.09), 5)
		oval(face + Vector3(side * 7.1, 3.1, -16.2), Vector3(2.6, 2.8, 1.5), index, Color("#34302a"), 4)
		oval(face + Vector3(side * 7.2, 8.4, -15.3), Vector3(4.2, 1.45, 1.3), index, hair.darkened(.22), 4)
	oval(face + Vector3(0, 5, 9.3), Vector3(19.6, 21.2, 13.0), index, hair.darkened(.1), 8)
	oval(face + Vector3(0, 15.0, 2.0), Vector3(20.5, 12.3, 18.2), index, hair, 8)
	match style % 4:
		0:
			oval(face + Vector3(-8.7, 15.2, -11.7), Vector3(11.1, 8.2, 7.0), index, hair.lightened(.13), 6)
			oval(face + Vector3(2.8, 17.4, -13.2), Vector3(12.1, 6.7, 5.3), index, hair.lightened(.06), 5)
		1:
			oval(face + Vector3(0, 19, 14), Vector3(11.5, 10.4, 8.3), index, hair.lightened(.13), 7)
			oval(face + Vector3(0, 9, 17), Vector3(5.0, 5.7, 5.1), index, LEATHER.lightened(.28), 5)
		2:
			for side in [-1, 1]:
				oval(face + Vector3(side * 13.0, -3, 9), Vector3(7.5, 17.3, 9.3), index, hair, 7)
			oval(face + Vector3(-8.5, 13, -12), Vector3(10.4, 9.7, 5.2), index, hair.lightened(.09), 7)
		_:
			oval(face + Vector3(0, 17, 0), Vector3(21.7, 9.5, 20), index, Color("#937355"), 6)
			oval(face + Vector3(0, 14.5, -1), Vector3(23.2, 3.0, 22.7), index, Color("#785942"), 5)
	if age_group == 3 and style % 2 == 0:
		oval(face + Vector3(0, -13, -11), Vector3(12.1, 10.7, 8.7), index, hair, 7)

func oval(center: Vector3, radii: Vector3, bind: int, tint: Color, layers: int = 6) -> void:
	var rings: Array = []
	for i in range(layers + 1):
		var phi := PI * float(i) / layers
		var radial := maxf(.009, sin(phi))
		rings.append(ring(center - Vector3.UP * (cos(phi) * radii.y), radii.x * radial, radii.z * radial, bind))
	sweep(rings, Vector3.RIGHT, tint)

func sweep(rings: Array, width_axis: Vector3, tint: Color) -> void:
	var offset := vertices.size()
	for i in rings.size():
		var current: Array = rings[i]
		var previous: Array = rings[maxi(0, i - 1)]
		var next: Array = rings[mini(rings.size() - 1, i + 1)]
		var axis: Vector3 = (next[0] - previous[0]).normalized()
		var side := (width_axis - axis * axis.dot(width_axis)).normalized()
		var back := axis.cross(side)
		var separation: float = next[0].distance_to(previous[0])
		var taper := float(previous[1] + previous[2] - next[1] - next[2]) / maxf(separation * 2.0, .0001)
		for j in SEGMENTS:
			var angle := TAU * j / SEGMENTS
			var x := cos(angle)
			var z := sin(angle)
			var normal := (side * x + back * z + axis * taper).normalized()
			var point: Vector3 = current[0] + side * (current[1] * x) + back * (current[2] * z)
			vertices.append(point)
			normals.append(normal)
			var light := clampf(point.y / 260.0, 0, 1)
			colors.append(tint.darkened(.11).lerp(tint.lightened(.09), light).darkened((1.0 - normal.dot(Vector3(-.2, .7, -.65))) * .042))
			bones.append_array(PackedInt32Array([current[3], current[4], 0, 0]))
			weights.append_array(PackedFloat32Array([1.0 - current[5], current[5], 0, 0]))
		if i == 0:
			continue
		for j in SEGMENTS:
			var p := offset + (i - 1) * SEGMENTS + j
			var q := offset + (i - 1) * SEGMENTS + (j + 1) % SEGMENTS
			indices.append_array(PackedInt32Array([p, p + SEGMENTS, q, q, p + SEGMENTS, q + SEGMENTS]))
