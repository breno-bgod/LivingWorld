extends Node3D

# A5: tile-slab streets + plaza in the starting village (Kit Exterior LAD
# pieces, clustered slabs). Static MultiMeshes per piece; slab tops sit
# ~2 cm above the heightfield so actors walk on the visible stone.
# States by age: plaza newest, avenue worn, edges broken/grass-grown.
const KITDIR := "res://assets/biblioteca_3d/kits/kit_exterior/"
const AnimeMateriais = preload("res://assets/biblioteca_3d/anime_materiais.gd")
const SurfaceSupport = preload("res://scripts/surface_support.gd")
var terrain
var seed_value := 0
var transforms: Dictionary = {}  # asset -> Array[Transform3D]
var sizes: Dictionary = {}

func setup(ground: Node3D, seed_number: int) -> void:
	terrain = ground
	seed_value = seed_number
	rebuild()

func rebuild() -> void:
	for child in get_children(): child.queue_free()
	transforms.clear()
	if terrain.from_zero: return
	_layout()
	for asset in transforms:
		_build_multimesh(asset, transforms[asset])

func _add(asset: String, x: float, z: float, yaw: float, max_tilt: float = 0.09, flat: bool = false) -> void:
	if not ResourceLoader.exists(KITDIR+asset+"/"+asset+".glb"): return
	var size := _size(asset)
	var pose: Transform3D
	if flat:
		# Plaza slabs share one fitted plane: coplanar tops, no shingling.
		var basis := _plaza_basis(yaw)
		pose = Transform3D(basis, Vector3(x, _plaza_height(x, z) + .02 - size.y, z))
	else:
		# Street slabs follow the slope (tilt from a wide span for smoothness),
		# seated over the highest footprint point so terrain never pokes through.
		var basis := SurfaceSupport.ground_basis(terrain, Vector2(x, z), Vector2(3.0, 3.0), yaw, max_tilt)
		var center_h: float = terrain.height(x, z)
		var level := center_h
		for ox in [-1.0, 0.0, 1.0]:
			for oz in [-1.0, 0.0, 1.0]:
				level = maxf(level, terrain.height(x + ox, z + oz))
		var y := center_h + (level - center_h) * .55 + .03 - size.y
		pose = Transform3D(basis, Vector3(x, y, z))
	if not transforms.has(asset): transforms[asset] = []
	transforms[asset].append(pose)

func _size(asset: String) -> Vector3:
	if sizes.has(asset): return sizes[asset]
	var size := Vector3(2, .06, 2)
	var scene := load(KITDIR+asset+"/"+asset+".glb") as PackedScene
	if scene != null:
		var probe := scene.instantiate() as Node3D
		add_child(probe)
		var merged := AABB()
		var first := true
		for mi in probe.find_children("*", "MeshInstance3D", true, false):
			var box: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			merged = box if first else merged.merge(box)
			first = false
		if not first: size = merged.size
		probe.queue_free()
	sizes[asset] = size
	return size

func _hash(i: int, j: int) -> float:
	return terrain.rand_at(i, j, seed_value+901)

var _plane := Vector3.ZERO  # plaza plane: h = a*x + b*z + c (a,b stored xy, c z)
func _plaza_height(x: float, z: float) -> float:
	return _plane.x * x + _plane.y * z + _plane.z
func _plaza_basis(yaw: float) -> Basis:
	var n := Vector3(-_plane.x, 1.0, -_plane.y).normalized()
	var x_axis := Vector3(cos(yaw), 0.0, -sin(yaw))
	x_axis = (x_axis - n * x_axis.dot(n)).normalized()
	return Basis(x_axis, n, x_axis.cross(n).normalized())
func _fit_plaza_plane(c: Vector2) -> void:
	var h00: float = terrain.height(c.x - 5.0, c.y - 5.0)
	var h10: float = terrain.height(c.x + 5.0, c.y - 5.0)
	var h01: float = terrain.height(c.x - 5.0, c.y + 5.0)
	var h11: float = terrain.height(c.x + 5.0, c.y + 5.0)
	var a := ((h10 - h00) + (h11 - h01)) / 20.0
	var b := ((h01 - h00) + (h11 - h10)) / 20.0
	var cc := (h00 + h10 + h01 + h11) / 4.0 - a * c.x - b * c.y
	_plane = Vector3(a, b, cc)

func _layout() -> void:
	var c: Vector2 = terrain.VILLAGE
	_fit_plaza_plane(c)
	# Plaza 12x12 m: one 4x4 praca centrepiece, 2x2 slabs around it.
	# Centre newest, outer ring worn/broken/grass-grown, corners cantos.
	_add("ext_cha_lad_002_praca", c.x, c.y, 0.0, 0.09, true)
	for j in range(-3, 3):
		for i in range(-3, 3):
			if i in [-1, 0] and j in [-1, 0]: continue  # praca covers centre 4x4
			var x := c.x + float(i) * 2.0 + 1.0
			var z := c.y + float(j) * 2.0 + 1.0
			var ring := maxi(absi(i + (1 if i >= 0 else 0)), absi(j + (1 if j >= 0 else 0)))
			var asset := "ext_cha_lad_001_velho"
			if ring >= 3:
				if absi(i + (1 if i >= 0 else 0)) == 3 and absi(j + (1 if j >= 0 else 0)) == 3:
					asset = "ext_cha_lad_002_canto" if ResourceLoader.exists(KITDIR+"ext_cha_lad_002_canto/ext_cha_lad_002_canto.glb") else "ext_cha_lad_004_canto"
				elif _hash(i, j) < .4: asset = "ext_cha_lad_001_quebrado"
				elif _hash(i, j) < .65: asset = "ext_cha_lad_001_mato"
			elif ring == 2 and _hash(i, j) < .3:
				asset = "ext_cha_lad_001_sujo"
			# Uniform yaw: tile grout lines stay continuous across slabs.
			_add(asset, x, z, 0.0, 0.09, true)
	# Avenue north-south (2 m wide), worn states, broken near the ends.
	for k in range(-9, 10):
		if absi(k) <= 3: continue  # plaza covers the centre
		var z := c.y + float(k) * 2.0
		var asset := "ext_cha_lad_001_velho"
		var r := _hash(31, k)
		if absi(k) >= 8 and r < .5: asset = "ext_cha_lad_001_quebrado"
		elif r < .3: asset = "ext_cha_lad_001_sujo"
		elif r > .82: asset = "ext_cha_lad_001_mato"
		_add(asset, c.x, z, 0.0, 0.38)
		# Eaten-grass/dirt edge strips on both sides.
		var edge_asset := "ext_cha_lad_007_grama_2x05" if _hash(37, k) < .5 else "ext_cha_lad_006_terra_2x05"
		_add(edge_asset, c.x - 1.25, z, PI/2.0, 0.38)
		_add(edge_asset, c.x + 1.25, z, PI/2.0, 0.38)
	# Side lanes east-west at the inherited lane rows.
	for lane_z in [-18.0, -6.0, 6.0, 18.0]:
		for k in range(-4, 5):
			if k == 0: continue  # avenue crossing
			if absf(lane_z) == 6.0 and absi(k) <= 3: continue  # plaza paves this stretch
			var x := c.x + float(k) * 2.0
			var z: float = c.y + lane_z
			var asset := "ext_cha_lad_001_velho"
			var r := _hash(k, int(lane_z))
			if absi(k) == 4 and r < .55: asset = "ext_cha_lad_001_mato"
			elif r < .25: asset = "ext_cha_lad_001_sujo"
			elif r > .85: asset = "ext_cha_lad_001_quebrado"
			_add(asset, x, z, PI/2.0, 0.38)
		# Lane/avenue corners.
		_add("ext_cha_lad_004_canto", c.x - 2.0, c.y + lane_z, 0.0, 0.38)
		_add("ext_cha_lad_004_canto", c.x + 2.0, c.y + lane_z, PI, 0.38)
	# Curbs along the plaza square (visual edge, no collision needed).
	for k in range(-3, 3):
		_add("ext_cha_lad_008_meiofio", c.x + float(k) * 2.0 + 1.0, c.y - 6.3, 0.0, 0.09, true)
		_add("ext_cha_lad_008_meiofio", c.x + float(k) * 2.0 + 1.0, c.y + 6.3, 0.0, 0.09, true)
		_add("ext_cha_lad_008_meiofio", c.x - 6.3, c.y + float(k) * 2.0 + 1.0, PI/2.0, 0.09, true)
		_add("ext_cha_lad_008_meiofio", c.x + 6.3, c.y + float(k) * 2.0 + 1.0, PI/2.0, 0.09, true)

func _build_multimesh(asset: String, list: Array) -> void:
	var scene := load(KITDIR+asset+"/"+asset+".glb") as PackedScene
	var root := scene.instantiate() as Node3D
	var stack: Array = [root]
	while stack.size() > 0:
		var node: Node = stack.pop_back()
		for ch in node.get_children(): stack.append(ch)
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			var rel := Transform3D.IDENTITY
			var anc: Node = mi
			while anc != null and anc != root:
				if anc is Node3D: rel = (anc as Node3D).transform * rel
				anc = anc.get_parent()
			var mesh := mi.mesh.duplicate() as Mesh
			for s in mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(s)
				var uv2_v: Variant = arr[Mesh.ARRAY_TEX_UV2]
				var has_uv2: bool = uv2_v != null and (uv2_v as PackedVector2Array).size() > 0
				mesh.surface_set_material(s, AnimeMateriais.convert_material(mi.mesh.surface_get_material(s), has_uv2))
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh
			mm.instance_count = list.size()
			for i in list.size():
				mm.set_instance_transform(i, list[i] * rel)
			var mmi := MultiMeshInstance3D.new()
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.multimesh = mm
			mmi.extra_cull_margin = 4.0
			add_child(mmi)
	root.free()

func slab_count() -> int:
	var total := 0
	for asset in transforms: total += transforms[asset].size()
	return total
