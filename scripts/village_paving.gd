extends Node3D

# A5: tile-slab streets + plaza in the starting village (Kit Exterior LAD
# pieces, clustered slabs). Static MultiMeshes per piece; slab tops sit
# ~2 cm above the heightfield so actors walk on the visible stone.
# States by age: plaza newest, avenue worn, edges broken/grass-grown.
#
# A5.1: o layout vem do plano de assentamento (scripts/settlement.gd):
# praça no chão plano, ruas que seguem o contorno ligando todas as
# frentes de casa à praça, barracas de mercado na praça e cercas de
# madeira nas bordas de penhasco. Sem plano (terrenos de teste), cai
# para o layout legado da A5.
const KITDIR := "res://assets/biblioteca_3d/kits/kit_exterior/"
const AnimeMateriais = preload("res://assets/biblioteca_3d/anime_materiais.gd")
const SurfaceSupport = preload("res://scripts/surface_support.gd")
const Geo = preload("res://scripts/geometry.gd")
var terrain
var society
var seed_value := 0
var transforms: Dictionary = {}  # asset -> Array[Transform3D]
var sizes: Dictionary = {}
var fence_modules := 0

func setup(ground: Node3D, seed_number: int, village = null) -> void:
	terrain = ground
	society = village
	seed_value = seed_number
	rebuild()

func rebuild() -> void:
	for child in get_children(): child.queue_free()
	transforms.clear()
	fence_modules = 0
	if terrain.from_zero: return
	if terrain.settlement.is_empty():
		_layout_legacy()
	else:
		_layout_plan()
	for asset in transforms:
		_build_multimesh(asset, transforms[asset])
	if not terrain.settlement.is_empty():
		_build_stalls()
		_build_well()
		_build_signposts()
		_build_field_fence()
		_build_fences()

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

# --- A5.1 layout do plano ---------------------------------------------------

func _layout_plan() -> void:
	var plan: Dictionary = terrain.settlement
	var c: Vector2 = plan.plaza_center
	var yaw: float = float(plan.get("plaza_yaw", 0.0))
	_fit_plaza_plane(c)
	# Praça 12x12 no referencial girado do eixo principal.
	_add("ext_cha_lad_002_praca", c.x, c.y, yaw, 0.09, true)
	for j in range(-3, 3):
		for i in range(-3, 3):
			if i in [-1, 0] and j in [-1, 0]: continue
			var local := Vector2(float(i) * 2.0 + 1.0, float(j) * 2.0 + 1.0)
			var p: Vector2 = c + local.rotated(-yaw)
			var ring := maxi(absi(i + (1 if i >= 0 else 0)), absi(j + (1 if j >= 0 else 0)))
			var asset := "ext_cha_lad_001_velho"
			if ring >= 3:
				if absi(i + (1 if i >= 0 else 0)) == 3 and absi(j + (1 if j >= 0 else 0)) == 3:
					asset = "ext_cha_lad_002_canto" if ResourceLoader.exists(KITDIR+"ext_cha_lad_002_canto/ext_cha_lad_002_canto.glb") else "ext_cha_lad_004_canto"
				elif _hash(i, j) < .4: asset = "ext_cha_lad_001_quebrado"
				elif _hash(i, j) < .65: asset = "ext_cha_lad_001_mato"
			elif ring == 2 and _hash(i, j) < .3:
				asset = "ext_cha_lad_001_sujo"
			_add(asset, p.x, p.y, yaw, 0.09, true)
	# Meios-fios da praça (borda visual).
	for k in range(-3, 3):
		var off := float(k) * 2.0 + 1.0
		for local in [Vector2(off, -6.3), Vector2(off, 6.3)]:
			var p: Vector2 = c + local.rotated(-yaw)
			_add("ext_cha_lad_008_meiofio", p.x, p.y, yaw, 0.09, true)
		for local in [Vector2(-6.3, off), Vector2(6.3, off)]:
			var p: Vector2 = c + local.rotated(-yaw)
			_add("ext_cha_lad_008_meiofio", p.x, p.y, yaw + PI / 2.0, 0.09, true)
	# Ruas: hierarquia legível por material — eixo principal em fila
	# dupla de pedra (~4 m), transversal em fila simples (~2 m), anel
	# em viela de terra (sem placas; a terra vem do splat).
	var streets: Array = plan.get("streets", [])
	for i in range(streets.size()):
		if i == 0:
			_pave_street(streets[i], c, 2)
		elif i == 1:
			_pave_street(streets[i], c, 1)
	# Placa de soleira em cada porta (a ligação rua->frente lê no chão).
	if society != null:
		for house in society.houses:
			var door := Geo.doorstep(house)
			_add("ext_cha_lad_001_velho", door.x, door.z, house.rotation.y, 0.38)

func _pave_street(line: PackedVector2Array, plaza: Vector2, rows: int = 1) -> void:
	var acc := 0.0
	for i in range(line.size() - 1):
		var a := line[i]
		var b := line[i + 1]
		var seg_len := a.distance_to(b)
		var dir := (b - a) / maxf(seg_len, 0.001)
		var yaw := atan2(-dir.y, dir.x)
		var normal := Vector2(-dir.y, dir.x)
		var steps := maxi(1, int(seg_len / 2.0))
		for s in range(steps):
			var p := a.lerp(b, (float(s) + 0.5) / steps)
			if terrain.plaza_outside(p.x, p.y) < 0.4: continue
			acc += seg_len / steps
			var dist_plaza := p.distance_to(plaza)
			var r := _hash(int(p.x * 2.0), int(p.y * 2.0))
			var asset := "ext_cha_lad_001_velho"
			if dist_plaza > 30.0 and r < .5: asset = "ext_cha_lad_001_quebrado"
			elif r < .28: asset = "ext_cha_lad_001_sujo"
			elif r > .84: asset = "ext_cha_lad_001_mato"
			if rows >= 2:
				_add(asset, p.x + normal.x * 1.05, p.y + normal.y * 1.05, yaw, 0.38)
				_add(asset, p.x - normal.x * 1.05, p.y - normal.y * 1.05, yaw, 0.38)
			else:
				_add(asset, p.x, p.y, yaw, 0.38)
			# Bordas de terra/mato comido onde o declive permite.
			var edge_off := 2.3 if rows >= 2 else 1.25
			for side in [-1.0, 1.0]:
				var edge: Vector2 = p + normal * float(side) * edge_off
				if terrain.slope_at(edge.x, edge.y) < 0.35 and terrain.depth(edge.x, edge.y) < 0.05:
					var edge_asset := "ext_cha_lad_007_grama_2x05" if _hash(int(edge.x), int(edge.y)) < .5 else "ext_cha_lad_006_terra_2x05"
					_add(edge_asset, edge.x, edge.y, yaw + PI / 2.0, 0.38)
		# Canto nas curvas fechadas.
		if i + 1 < line.size() - 1:
			var next_dir := (line[i + 2] - b).normalized()
			if absf(dir.angle_to(next_dir)) > 0.5:
				_add("ext_cha_lad_004_canto", b.x, b.y, yaw, 0.38)

func _build_stalls() -> void:
	# Barracas de mercado na borda da praça, viradas para o centro.
	# Dressing simples até o kit de mercado da A6; colisores reais.
	var plan: Dictionary = terrain.settlement
	var c: Vector2 = plan.plaza_center
	var yaw: float = float(plan.get("plaza_yaw", 0.0))
	var wood := Color("#8a6844")
	var wood_dark := Color("#6d503b")
	var canvas := Color("#b0563f")
	for local in [Vector2(-4.4, -4.4), Vector2(4.4, -4.4), Vector2(-4.4, 4.4)]:
		var p: Vector2 = c + local.rotated(-yaw)
		var root := Node3D.new()
		root.position = Vector3(p.x, _plaza_height(p.x, p.y) + .04, p.y)
		root.rotation.y = atan2(c.x - p.x, c.y - p.y)
		add_child(root)
		Geo.solid(Geo.box(root, Vector3(0, .45, 0), Vector3(1.9, .9, .85), wood))
		for sx in [-0.85, 0.85]:
			for sz in [-0.55, 0.55]:
				Geo.solid(Geo.box(root, Vector3(sx, 1.05, sz), Vector3(.11, 2.1, .11), wood_dark))
		var awning := Geo.box(root, Vector3(0, 2.18, 0), Vector3(2.3, .07, 1.5), canvas)
		awning.rotation.x = .16
		Geo.solid(awning)
		Geo.box(root, Vector3(-.5, .98, 0), Vector3(.5, .16, .5), Color("#c96f4a"))
		Geo.box(root, Vector3(.35, .98, .1), Vector3(.45, .16, .45), Color("#7d9b4a"))
		Geo.solid(Geo.box(root, Vector3(1.25, .3, .3), Vector3(.6, .6, .6), wood_dark))
		Geo.solid(Geo.box(root, Vector3(-1.3, .25, -.2), Vector3(.5, .5, .5), wood))

func _build_well() -> void:
	# Poço de pedra no centro da praça (água no centro social, referência
	# Heart of the Village). Dressing procedural até o kit de mercado A6.
	var plan: Dictionary = terrain.settlement
	var c: Vector2 = plan.plaza_center
	var root := Node3D.new()
	root.position = Vector3(c.x, _plaza_height(c.x, c.y) + .04, c.y)
	root.rotation.y = float(plan.get("plaza_yaw", 0.0))
	add_child(root)
	var stone := Color("#8d8d94")
	var stone_dark := Color("#6f6f78")
	var wood_dark := Color("#6d503b")
	for k in range(8):
		var ang := float(k) * TAU / 8.0
		var pos := Vector3(cos(ang) * 0.85, 0.32, sin(ang) * 0.85)
		var block := Geo.box(root, pos, Vector3(0.72, 0.64, 0.28), stone if k % 2 == 0 else stone_dark)
		block.rotation.y = -ang + PI / 2.0
		Geo.solid(block)
	Geo.box(root, Vector3(0, 0.18, 0), Vector3(1.3, 0.08, 1.3), Color("#3d6f8f"))
	for sx in [-0.95, 0.95]:
		Geo.solid(Geo.box(root, Vector3(sx, 0.95, 0), Vector3(0.13, 1.9, 0.13), wood_dark))
	var bar := Geo.box(root, Vector3(0, 1.78, 0), Vector3(2.15, 0.11, 0.11), wood_dark)
	Geo.solid(bar)
	Geo.box(root, Vector3(0, 1.45, 0), Vector3(0.05, 0.55, 0.05), Color("#4a3a2a"))
	Geo.box(root, Vector3(0, 1.12, 0), Vector3(0.34, 0.3, 0.34), Color("#7a5c3e"))
	for side in [-1.0, 1.0]:
		var roof := Geo.box(root, Vector3(0, 2.12, side * 0.42), Vector3(2.4, 0.07, 1.05), Color("#a8563c"))
		roof.rotation.x = side * 0.5
		Geo.solid(roof)

func _build_signposts() -> void:
	# Placas nas quatro saídas das ruas (nó de cruzamento legível).
	var plan: Dictionary = terrain.settlement
	var c: Vector2 = plan.plaza_center
	var wood_dark := Color("#6d503b")
	var board_color := Color("#8a6844")
	for exit_point in plan.get("exits", []):
		var p: Vector2 = exit_point
		if terrain.depth(p.x, p.y) > 0.12: continue
		var root := Node3D.new()
		root.position = Vector3(p.x, terrain.height(p.x, p.y), p.y)
		root.rotation.y = atan2(c.x - p.x, c.y - p.y)
		add_child(root)
		Geo.solid(Geo.box(root, Vector3(0, 0.8, 0), Vector3(0.13, 1.7, 0.13), wood_dark))
		Geo.solid(Geo.box(root, Vector3(0, 1.38, 0), Vector3(0.95, 0.24, 0.06), board_color))
		Geo.box(root, Vector3(0, 1.68, 0), Vector3(0.3, 0.1, 0.2), wood_dark)

func _build_field_fence() -> void:
	# Cerca do campo com porteira para a trilha (zonas da fazenda:
	# talhão cercado, porteira abre para a trilha que leva à rua).
	var plan: Dictionary = terrain.settlement
	var services: Dictionary = plan.get("services", {})
	if not services.has("field"): return
	var field: Vector2 = services.field
	var trail: PackedVector2Array = plan.get("field_trail", PackedVector2Array())
	var gate_dir := Vector2(1, 0)
	if trail.size() > 1:
		gate_dir = (trail[trail.size() - 1] - field).normalized()
	var half := Vector2(5.0, 3.5)
	var corners := [
		field + Vector2(-half.x, -half.y), field + Vector2(half.x, -half.y),
		field + Vector2(half.x, half.y), field + Vector2(-half.x, half.y),
	]
	# Ponto da porteira: borda do retângulo na direção da trilha.
	var gate := field + gate_dir * 2.0
	for i in range(4):
		var near := Geometry2D.get_closest_point_to_segment(field + gate_dir * 8.0, corners[i], corners[(i + 1) % 4])
		if near.distance_to(field + gate_dir * 8.0) < gate.distance_to(field + gate_dir * 8.0):
			gate = near
	var mesh := _fence_mesh()
	var poses: Array[Transform3D] = []
	var body := StaticBody3D.new()
	body.collision_layer = Geo.STRUCTURE_LAYER
	body.collision_mask = 0
	add_child(body)
	for i in range(4):
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var length := a.distance_to(b)
		var count := maxi(1, int(round(length / 2.0)))
		for k in range(count):
			var p := a.lerp(b, (float(k) + 0.5) / count)
			if p.distance_to(gate) < 1.3: continue
			if terrain.depth(p.x, p.y) > 0.12: continue
			var dir := (b - a) / maxf(length, 0.001)
			var ha: float = terrain.height(p.x - dir.x, p.y - dir.y)
			var hb: float = terrain.height(p.x + dir.x, p.y + dir.y)
			var x_axis := Vector3(dir.x * 2.0, hb - ha, dir.y * 2.0).normalized()
			var z_axis := Vector3(-dir.y, 0, dir.x)
			var y_axis := z_axis.cross(x_axis).normalized()
			z_axis = x_axis.cross(y_axis).normalized()
			var scale_x := (length / count) / 2.0
			var basis := Basis(x_axis * scale_x, y_axis, z_axis)
			var pose := Transform3D(basis, Vector3(p.x, terrain.height(p.x, p.y), p.y))
			poses.append(pose)
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(length / count, 1.15, 0.2)
			shape.shape = box
			shape.transform = Transform3D(basis, pose.origin + y_axis * 0.55)
			body.add_child(shape)
	if poses.is_empty(): return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = poses.size()
	for i in range(poses.size()):
		mm.set_instance_transform(i, poses[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.extra_cull_margin = 6.0
	add_child(mmi)

func _fence_material() -> Material:
	var src := load("res://assets/biblioteca_3d/materiais/madeira_viga/madeira_viga.tres") as Material
	if src != null:
		return AnimeMateriais.convert_material(src, false)
	var fallback := StandardMaterial3D.new()
	fallback.resource_name = "madeira_cerca"
	fallback.albedo_color = Color("#7a5c3e")
	return AnimeMateriais.convert_material(fallback, false)

func _fence_mesh() -> ArrayMesh:
	# Módulo de cerca 2 m: 2 mourões + 2 travessas, origem no chão,
	# mourões enterrados 0,35 m. UV em escala ~0,5/m para a madeira mestre.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var boxes := [
		[Vector3(-0.92, 0.35, 0), Vector3(0.13, 1.4, 0.13)],
		[Vector3(0.92, 0.35, 0), Vector3(0.13, 1.4, 0.13)],
		[Vector3(0, 0.92, 0), Vector3(2.0, 0.1, 0.05)],
		[Vector3(0, 0.52, 0), Vector3(2.0, 0.1, 0.05)],
	]
	for entry in boxes:
		var centre: Vector3 = entry[0]
		var size: Vector3 = entry[1]
		var h := size * 0.5
		var faces := [
			[Vector3(0, 0, 1), [Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(1, 1, 1), Vector3(-1, 1, 1)]],
			[Vector3(0, 0, -1), [Vector3(1, -1, -1), Vector3(-1, -1, -1), Vector3(-1, 1, -1), Vector3(1, 1, -1)]],
			[Vector3(1, 0, 0), [Vector3(1, -1, 1), Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(1, 1, 1)]],
			[Vector3(-1, 0, 0), [Vector3(-1, -1, -1), Vector3(-1, -1, 1), Vector3(-1, 1, 1), Vector3(-1, 1, -1)]],
			[Vector3(0, 1, 0), [Vector3(-1, 1, 1), Vector3(1, 1, 1), Vector3(1, 1, -1), Vector3(-1, 1, -1)]],
		]
		for face in faces:
			var normal: Vector3 = face[0]
			var corners: Array = face[1]
			st.set_normal(normal)
			for idx in [0, 1, 2, 0, 2, 3]:
				var corner: Vector3 = corners[idx]
				var v := centre + Vector3(corner.x * h.x, corner.y * h.y, corner.z * h.z)
				st.set_uv(Vector2(v.x * 0.5 + v.z * 0.5, v.y * 0.5))
				st.set_uv2(Vector2(v.x * 0.5, v.y * 0.5))
				st.add_vertex(v)
	var mesh := st.commit()
	mesh.surface_set_material(0, _fence_material())
	return mesh

func _build_fences() -> void:
	if terrain.fence_segments.is_empty(): return
	var mesh := _fence_mesh()
	var poses: Array[Transform3D] = []
	var body := StaticBody3D.new()
	body.collision_layer = Geo.STRUCTURE_LAYER
	body.collision_mask = 0
	add_child(body)
	for seg in terrain.fence_segments:
		var a: Vector2 = seg.a
		var b: Vector2 = seg.b
		var length := a.distance_to(b)
		var count := maxi(1, int(round(length / 2.0)))
		for i in range(count):
			var p := a.lerp(b, (float(i) + 0.5) / count)
			var dir := (b - a) / maxf(length, 0.001)
			var ha: float = terrain.height(p.x - dir.x, p.y - dir.y)
			var hb: float = terrain.height(p.x + dir.x, p.y + dir.y)
			var x_axis := Vector3(dir.x * 2.0, hb - ha, dir.y * 2.0).normalized()
			var z_axis := Vector3(-dir.y, 0, dir.x)
			var y_axis := z_axis.cross(x_axis).normalized()
			z_axis = x_axis.cross(y_axis).normalized()
			var scale_x := (length / count) / 2.0
			var basis := Basis(x_axis * scale_x, y_axis, z_axis)
			var pose := Transform3D(basis, Vector3(p.x, terrain.height(p.x, p.y), p.y))
			poses.append(pose)
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(length / count, 1.15, 0.2)
			shape.shape = box
			shape.transform = Transform3D(basis, pose.origin + y_axis * 0.55)
			body.add_child(shape)
	fence_modules = poses.size()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = poses.size()
	for i in range(poses.size()):
		mm.set_instance_transform(i, poses[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.extra_cull_margin = 6.0
	add_child(mmi)

# --- layout legado (A5, sem plano) ------------------------------------------

func _layout_legacy() -> void:
	var c: Vector2 = terrain.VILLAGE
	_fit_plaza_plane(c)
	_add("ext_cha_lad_002_praca", c.x, c.y, 0.0, 0.09, true)
	for j in range(-3, 3):
		for i in range(-3, 3):
			if i in [-1, 0] and j in [-1, 0]: continue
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
			_add(asset, x, z, 0.0, 0.09, true)
	for k in range(-9, 10):
		if absi(k) <= 3: continue
		var z := c.y + float(k) * 2.0
		var asset := "ext_cha_lad_001_velho"
		var r := _hash(31, k)
		if absi(k) >= 8 and r < .5: asset = "ext_cha_lad_001_quebrado"
		elif r < .3: asset = "ext_cha_lad_001_sujo"
		elif r > .82: asset = "ext_cha_lad_001_mato"
		_add(asset, c.x, z, 0.0, 0.38)
		var edge_asset := "ext_cha_lad_007_grama_2x05" if _hash(37, k) < .5 else "ext_cha_lad_006_terra_2x05"
		_add(edge_asset, c.x - 1.25, z, PI/2.0, 0.38)
		_add(edge_asset, c.x + 1.25, z, PI/2.0, 0.38)
	for lane_z in [-18.0, -6.0, 6.0, 18.0]:
		for k in range(-4, 5):
			if k == 0: continue
			if absf(lane_z) == 6.0 and absi(k) <= 3: continue
			var x := c.x + float(k) * 2.0
			var z: float = c.y + lane_z
			var asset := "ext_cha_lad_001_velho"
			var r := _hash(k, int(lane_z))
			if absi(k) == 4 and r < .55: asset = "ext_cha_lad_001_mato"
			elif r < .25: asset = "ext_cha_lad_001_sujo"
			elif r > .85: asset = "ext_cha_lad_001_quebrado"
			_add(asset, x, z, PI/2.0, 0.38)
		_add("ext_cha_lad_004_canto", c.x - 2.0, c.y + lane_z, 0.0, 0.38)
		_add("ext_cha_lad_004_canto", c.x + 2.0, c.y + lane_z, PI, 0.38)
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
