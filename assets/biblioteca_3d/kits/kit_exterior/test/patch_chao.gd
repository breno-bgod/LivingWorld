extends Node3D
## Patch de teste do chao A4 (40x40 m): blend por splat gerado dos campos de layout
## (estrada de terra diagonal, margem de areia/agua, pads de rua/praca, rocha),
## rua de slabs clusterizados com os 5 estados e a vegetacao real do piloto A4
## (patches de grama GRA-001/002/003 via MultiMesh, mato/arbusto, rochas,
## samambaias/flores, arvores hero + clusters de borda florestal, tronco caido
## e camp corner com pocao/maca nos prop-mounts), tudo sob o no "Vegetacao".
## PUSHER_TEST animado cruzando a faixa de grama da borda da estrada.
## CONTRATO DO PUSHER (shader vegetacao_flexao.gdshader): _process escreve
## pushers[0] = (x, z, raio 1.2, forca 1.0) a partir da posicao mundial do
## PUSHER_TEST nos materiais flexao compartilhados (bend_strength 1.0 grama/
## samambaia, 0.3 mato/arbusto); slots 1..7 ficam zerados. Em A5/A8 o gameplay
## (jogador/NPCs/animais) escreve os slots; aqui o PUSHER_TEST faz esse papel.
## Nao altera sistemas de gameplay: cena de teste da biblioteca 3D.

const MATDIR := "res://assets/biblioteca_3d/materiais/"
const AnimeMateriais := preload("res://assets/biblioteca_3d/anime_materiais.gd")
var grass_target := 150  # A4.1: captura de densidade usa 400
const KITDIR := "res://assets/biblioteca_3d/kits/kit_exterior/"
const PATCH := 40.0
const WATER_Y := -0.12
# estrada de terra (polilinha em XZ)
const ROAD: Array[Vector2] = [Vector2(-20, -7), Vector2(-8, -2), Vector2(2, 3), Vector2(12, 10.5)]
# rua de slabs: centro x=12, z de -18 a -6 (2 m x 12 m)
const STREET_X := 12.0
const STREET_Z0 := -18.0
const STREET_Z1 := -6.0
const PLAZA_C := Vector2(-11, -11)

var _pusher: Node3D
var _veg: Node3D
var _flex_mats: Array[ShaderMaterial] = []
var _flat_normal: ImageTexture
var _white_tex: ImageTexture

# ---------- campos de layout (fonte do splat e das alturas) ----------
func _hash2(x: float, z: float) -> float:
	var s := sin(x * 127.1 + z * 311.7) * 43758.5453
	return s - floor(s)

func _noise2(x: float, z: float) -> float:
	var ix: float = floorf(x)
	var iz: float = floorf(z)
	var fx: float = x - ix
	var fz: float = z - iz
	fx = fx * fx * (3.0 - 2.0 * fx)
	fz = fz * fz * (3.0 - 2.0 * fz)
	return lerpf(lerpf(_hash2(ix, iz), _hash2(ix + 1, iz), fx),
		lerpf(_hash2(ix, iz + 1), _hash2(ix + 1, iz + 1), fx), fz)

func road_dist(p: Vector2) -> float:
	var d := 1e9
	for i in ROAD.size() - 1:
		var a := ROAD[i]
		var b := ROAD[i + 1]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		d = minf(d, p.distance_to(a + ab * t))
	return d

func _rect_dist(p: Vector2, c: Vector2, half: Vector2) -> float:
	var q := Vector2(absf(p.x - c.x), absf(p.y - c.y)) - half
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0)

func shore_z(x: float) -> float:
	return 12.6 + 0.8 * sin(x * 0.22)

func height_at(x: float, z: float) -> float:
	var h := 0.22 * sin(x * 0.31 + 1.7) * cos(z * 0.27 - 0.6) \
		+ 0.14 * sin(x * 0.83) * sin(z * 0.71 + 2.1) \
		+ 0.10 * (_noise2(x * 0.35 + 9.0, z * 0.35) - 0.5) * 2.0
	h = clampf(h, -0.3, 0.3)
	# elevação rochosa NE
	var dne := Vector2(x, z).distance_to(Vector2(18, -18.5))
	h += 0.35 * smoothstep(6.0, 1.5, dne)
	# estrada nivelada (grade): ondulacao reduzida perto do caminho
	var rd := road_dist(Vector2(x, z))
	h *= lerpf(0.25, 1.0, smoothstep(1.8, 3.4, rd))
	# pads nivelados: rua e praca (y=0)
	var ds := _rect_dist(Vector2(x, z), Vector2(STREET_X, (STREET_Z0 + STREET_Z1) * 0.5), Vector2(1.7, 6.5))
	var dp := _rect_dist(Vector2(x, z), PLAZA_C, Vector2(2.4, 2.4))
	var pad := minf(ds, dp)
	h = lerpf(0.0, h, smoothstep(0.0, 1.6, pad))
	# margem: desce para a agua
	var sz := shore_z(x)
	var shore_h := 0.06
	if z > sz - 1.5:
		var t := clampf((z - (sz - 1.5)) / 7.0, 0.0, 1.0)
		shore_h = lerpf(0.06, -0.62, t * t * (3.0 - 2.0 * t))
		h = lerpf(h, shore_h, smoothstep(sz - 2.5, sz - 0.5, z))
	return h

func splat_at(x: float, z: float) -> Color:
	var p: Vector2 = Vector2(x, z)
	var nz := _noise2(x * 0.55 + 31.0, z * 0.55) * 0.6 + _noise2(x * 1.9, z * 1.9 + 7.0) * 0.4
	# R: terra/estrada com bordas comidas (ruido no campo)
	var rd := road_dist(p) + (nz - 0.5) * 2.3
	var r := smoothstep(2.4, 1.15, rd)
	# G: areia da margem
	var sz := shore_z(x)
	var g := smoothstep(sz - 3.0, sz - 0.7, z)
	g *= 1.0 - r * 0.65
	# B: base de ladrilho sob rua/praca (pads)
	var ds := _rect_dist(p, Vector2(STREET_X, (STREET_Z0 + STREET_Z1) * 0.5), Vector2(1.55, 6.35))
	var dp := _rect_dist(p, PLAZA_C, Vector2(2.25, 2.25))
	var b := smoothstep(0.55, -0.1, minf(ds, dp) + (nz - 0.5) * 0.35)
	# A: rocha (afloramentos + inclinacao)
	var e := 0.35
	var gx := (height_at(x + e, z) - height_at(x - e, z)) / (2.0 * e)
	var gz := (height_at(x, z + e) - height_at(x, z - e)) / (2.0 * e)
	var slope := sqrt(gx * gx + gz * gz)
	var a := smoothstep(0.55, 0.95, slope)
	a = maxf(a, smoothstep(2.8, 1.1, p.distance_to(Vector2(18, -18.5))) * 0.85)
	a = maxf(a, smoothstep(3.2, 1.2, p.distance_to(Vector2(-16.5, 3.5))) * 0.7)
	a *= 0.55 + nz * 0.45
	# ladrilho domina sob as pecas
	r *= 1.0 - b
	g *= 1.0 - b
	a *= 1.0 - b
	return Color(clampf(r, 0, 1), clampf(g, 0, 1), clampf(b, 0, 1), clampf(a, 0, 1))

# ---------- construcao ----------
func _tex(mat: String, kind: String) -> Texture2D:
	return load(MATDIR + mat + "/" + mat + "_" + kind + ".png") as Texture2D

func _build_ground() -> void:
	var n := 128
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in n + 1:
		for i in n + 1:
			var x := -PATCH * 0.5 + PATCH * float(i) / n
			var z := -PATCH * 0.5 + PATCH * float(j) / n
			var h := height_at(x, z)
			verts.append(Vector3(x, h, z))
			var e := 0.3
			var gx := (height_at(x + e, z) - height_at(x - e, z)) / (2.0 * e)
			var gz := (height_at(x, z + e) - height_at(x, z - e)) / (2.0 * e)
			normals.append(Vector3(-gx, 1.0, -gz).normalized())
			uvs.append(Vector2(float(i) / n, float(j) / n))
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			var b := a + 1
			var c := a + n + 1
			var d := c + 1
			idx.append_array([a, c, b, b, c, d])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mi := MeshInstance3D.new()
	mi.name = "Ground"
	mi.mesh = mesh
	mi.add_to_group("patch_ground")
	# splat gerado dos campos (512x512, deterministico)
	var img := Image.create(512, 512, false, Image.FORMAT_RGBA8)
	for py in 512:
		for px in 512:
			var x := -PATCH * 0.5 + PATCH * (px + 0.5) / 512.0
			var z := -PATCH * 0.5 + PATCH * (py + 0.5) / 512.0
			img.set_pixel(px, py, splat_at(x, z))
	var splat_tex := ImageTexture.create_from_image(img)
	img.save_png(OS.get_environment("HOME") + "/workspace/olime-road/a4-piloto/splat_gerado.png")
	var sh := ShaderMaterial.new()
	sh.shader = load("res://assets/biblioteca_3d/chao/chao_blend_anime.gdshader")
	sh.set_shader_parameter("splat", splat_tex)
	sh.set_shader_parameter("water_level", WATER_Y)
	sh.set_shader_parameter("noise_breakup", 0.7)
	for layer in ["grama", "terra", "areia", "ladrilho_novo", "rocha"]:
		var key: String = "ladrilho" if layer == "ladrilho_novo" else layer
		for kind in ["albedo", "normal", "roughness", "height", "ao"]:
			var pk: String = "rough" if kind == "roughness" else kind
			sh.set_shader_parameter(key + "_" + pk, _tex(layer, kind))
	mi.material_override = sh
	add_child(mi)
	# colisao do terreno (heightmap)
	var body := StaticBody3D.new()
	body.name = "GroundCollision"
	var cs := CollisionShape3D.new()
	var hs := HeightMapShape3D.new()
	hs.map_width = n + 1
	hs.map_depth = n + 1
	var data := PackedFloat32Array()
	for j in n + 1:
		for i in n + 1:
			data.append(height_at(-PATCH * 0.5 + PATCH * float(i) / n, -PATCH * 0.5 + PATCH * float(j) / n))
	hs.map_data = data
	cs.shape = hs
	cs.scale = Vector3(PATCH / n, 1.0, PATCH / n)
	body.add_child(cs)
	add_child(body)

func _build_water() -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Water"
	var pm := PlaneMesh.new()
	pm.size = Vector2(PATCH, 8.0)
	mi.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.18, 0.70, 0.91, 0.88)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.35
	m.emission_enabled = true
	m.emission = Color(0.10, 0.42, 0.62)
	m.emission_energy_multiplier = 0.35
	m.metallic = 0.0
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	mi.material_override = m
	mi.position = Vector3(0, WATER_Y, 16.6)
	add_child(mi)

func _place(piece: String, pos: Vector3, roty_deg: float, group: String, col_size: Vector3, col_y := 0.06) -> Node3D:
	var ps := load(KITDIR + piece + "/" + piece + ".glb") as PackedScene
	var inst := ps.instantiate() as Node3D
	inst.position = pos
	inst.rotation_degrees.y = roty_deg
	inst.add_to_group(group)
	AnimeMateriais.apply(inst)
	add_child(inst)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = col_size
	cs.shape = bs
	cs.position = pos + Vector3(0, col_y, 0)
	cs.rotation_degrees.y = roty_deg
	body.add_child(cs)
	add_child(body)
	return inst

func _build_street() -> void:
	var slabs := ["ext_cha_lad_001_novo", "ext_cha_lad_001_velho", "ext_cha_lad_001_sujo",
		"ext_cha_lad_001_quebrado", "ext_cha_lad_001_mato", "ext_cha_lad_004_canto"]
	for i in slabs.size():
		var z := STREET_Z0 + 1.0 + i * 2.0
		_place(slabs[i], Vector3(STREET_X, 0.0, z), 0.0, "lad_slab", Vector3(2, 0.12, 2))
	# bordas: oeste terra (tile -> +X: rotY 90), leste grama (tile -> -X: rotY -90)
	for i in 6:
		var z := STREET_Z0 + 1.0 + i * 2.0
		_place("ext_cha_lad_006_terra_2x05", Vector3(STREET_X - 1.25, 0.0, z), 90.0, "lad_edge", Vector3(0.5, 0.12, 2))
		_place("ext_cha_lad_007_grama_2x05", Vector3(STREET_X + 1.25, 0.0, z), -90.0, "lad_edge", Vector3(0.5, 0.12, 2))
		_place("ext_cha_lad_008_meiofio", Vector3(STREET_X + 1.65, 0.0, z), 90.0, "lad_curb", Vector3(0.25, 0.2, 2), 0.1)
	# cap sul: bordas 1x0.5 + filler + half + buraco
	_place("ext_cha_lad_006_terra_1x05", Vector3(STREET_X - 1.25, 0.0, -5.5), 90.0, "lad_edge", Vector3(0.5, 0.12, 1))
	_place("ext_cha_lad_007_grama_1x05", Vector3(STREET_X + 1.25, 0.0, -5.5), -90.0, "lad_edge", Vector3(0.5, 0.12, 1))
	_place("ext_cha_lad_003_filler", Vector3(STREET_X - 0.5, 0.0, -5.5), 0.0, "lad_filler", Vector3(1, 0.12, 1))
	_place("ext_cha_lad_003_half", Vector3(STREET_X + 0.5, 0.0, -5.75), 0.0, "lad_filler", Vector3(1, 0.12, 0.5))
	_place("ext_cha_lad_005_buraco", Vector3(STREET_X + 0.5, 0.0, -4.5), 0.0, "lad_filler", Vector3(1, 0.05, 1), 0.025)
	# praca 4x4 + borda grama ao sul (tile -> -Z: rotY 180)
	_place("ext_cha_lad_002_praca", Vector3(PLAZA_C.x, 0.0, PLAZA_C.y), 0.0, "lad_slab", Vector3(4, 0.12, 4))
	_place("ext_cha_lad_007_grama_2x05", Vector3(PLAZA_C.x - 1.0, 0.0, PLAZA_C.y + 2.25), 180.0, "lad_edge", Vector3(2, 0.12, 0.5))
	_place("ext_cha_lad_007_grama_2x05", Vector3(PLAZA_C.x + 1.0, 0.0, PLAZA_C.y + 2.25), 180.0, "lad_edge", Vector3(2, 0.12, 0.5))

# ---------- vegetacao real (integracao A4) ----------
func _make_flat_textures() -> void:
	var nimg := Image.create(2, 2, false, Image.FORMAT_RGB8)
	nimg.fill(Color(0.5, 0.5, 1.0))
	_flat_normal = ImageTexture.create_from_image(nimg)
	var wimg := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	wimg.fill(Color.WHITE)
	_white_tex = ImageTexture.create_from_image(wimg)

func _flex_material(src_mat: Material, strength: float, height_ref: float) -> ShaderMaterial:
	# material do shader de flexao preservando albedo/normal do material do GLB
	var m := ShaderMaterial.new()
	m.shader = load(KITDIR + "vegetacao_flexao.gdshader")
	var alb: Texture2D = _white_tex
	var nrm: Texture2D = _flat_normal
	var tint := Color.WHITE
	var scissor := 0.0
	if src_mat is StandardMaterial3D:
		var sm := src_mat as StandardMaterial3D
		if sm.albedo_texture:
			alb = sm.albedo_texture
		else:
			tint = sm.albedo_color
		if sm.normal_texture:
			nrm = sm.normal_texture
		if sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or sm.alpha_scissor_threshold > 0.01:
			scissor = 0.45
	m.set_shader_parameter("albedo_tex", alb)
	m.set_shader_parameter("normal_tex", nrm)
	m.set_shader_parameter("albedo_tint", tint)
	m.set_shader_parameter("alpha_scissor", scissor)
	m.set_shader_parameter("bend_strength", strength)
	m.set_shader_parameter("bend_height_ref", height_ref)
	m.set_shader_parameter("max_bend", 0.85)
	_flex_mats.append(m)
	return m

func _glb_mesh_parts(asset: String) -> Array:
	# [{mesh (duplicada), src_mesh, xform relativo a raiz do asset}]
	var ps := load(KITDIR + asset + "/" + asset + ".glb") as PackedScene
	var root := ps.instantiate() as Node3D
	var parts: Array = []
	var stack: Array = [root]
	while stack.size() > 0:
		var node: Node = stack.pop_back()
		for c in node.get_children():
			stack.append(c)
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			var rel := Transform3D.IDENTITY
			var anc: Node = mi
			while anc != null and anc != root:
				if anc is Node3D:
					rel = (anc as Node3D).transform * rel
				anc = anc.get_parent()
			parts.append({"mesh": mi.mesh.duplicate() as Mesh, "src_mesh": mi.mesh, "xform": rel})
	root.free()
	return parts

func _add_multimesh(asset: String, transforms: Array, bend: float, height_ref: float, mm_name: String, shadows := true) -> void:
	# bend < 0 mantem os materiais originais do GLB; senao aplica o shader de flexao
	var parts := _glb_mesh_parts(asset)
	for pi in parts.size():
		var part: Dictionary = parts[pi]
		var mesh: Mesh = part["mesh"]
		var src_mesh: Mesh = part["src_mesh"]
		for s in mesh.get_surface_count():
			if bend >= 0.0:
				mesh.surface_set_material(s, _flex_material(src_mesh.surface_get_material(s), bend, height_ref))
			else:
				var arr2 := src_mesh.surface_get_arrays(s)
				var uv2_v: Variant = arr2[Mesh.ARRAY_TEX_UV2]
				var has_uv2: bool = uv2_v != null and (uv2_v as PackedVector2Array).size() > 0
				mesh.surface_set_material(s, AnimeMateriais.convert_material(src_mesh.surface_get_material(s), has_uv2))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = transforms.size()
		for i in transforms.size():
			mm.set_instance_transform(i, transforms[i] * part["xform"])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = mm_name + "_" + str(pi)
		mmi.multimesh = mm
		if not shadows:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_veg.add_child(mmi)

func _xf(p: Vector2, rot_deg: float, s: float) -> Transform3D:
	var basis := Basis(Vector3.UP, deg_to_rad(rot_deg)) * Basis.from_scale(Vector3.ONE * s)
	return Transform3D(basis, Vector3(p.x, height_at(p.x, p.y), p.y))

func _place_veg(asset: String, pos: Vector3, roty_deg: float, col_size := Vector3.ZERO, col_y := 0.5) -> Node3D:
	var ps := load(KITDIR + asset + "/" + asset + ".glb") as PackedScene
	var inst := ps.instantiate() as Node3D
	inst.position = pos
	inst.rotation_degrees.y = roty_deg
	AnimeMateriais.apply(inst)
	_veg.add_child(inst)
	if col_size != Vector3.ZERO:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = col_size
		cs.shape = bs
		cs.position = pos + Vector3(0, col_y, 0)
		cs.rotation_degrees.y = roty_deg
		body.add_child(cs)
		_veg.add_child(body)
	return inst

func _place_hero(asset: String, p: Vector2, roty_deg: float) -> void:
	# colisor da ficha: cilindro r=0.35 h=3 (hero); jovem proporcional
	var pos := Vector3(p.x, height_at(p.x, p.y), p.y)
	var ps := load(KITDIR + asset + "/" + asset + ".glb") as PackedScene
	var inst := ps.instantiate() as Node3D
	inst.position = pos
	inst.rotation_degrees.y = roty_deg
	AnimeMateriais.apply(inst)
	_veg.add_child(inst)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.35
	cyl.height = 3.0
	cs.shape = cyl
	cs.position = pos + Vector3(0, 1.5, 0)
	body.add_child(cs)
	_veg.add_child(body)

func _road_edge_points(rng: RandomNumberGenerator, step: float, off_min: float, off_max: float, skip: float) -> Array:
	var out: Array = []
	for i in ROAD.size() - 1:
		var a := ROAD[i]
		var b := ROAD[i + 1]
		var seg_len := a.distance_to(b)
		var steps := int(seg_len / step)
		var dir := (b - a) / seg_len
		var perp := Vector2(-dir.y, dir.x)
		for s in steps:
			for side: float in [-1.0, 1.0]:
				if rng.randf() < skip:
					continue
				var t := (s + rng.randf()) / steps
				var p: Vector2 = a + (b - a) * t + perp * side * rng.randf_range(off_min, off_max)
				if absf(p.x) > 19.0 or absf(p.y) > 19.0 or p.y > 11.5:
					continue
				out.append(p)
	return out

func _scatter_free(rng: RandomNumberGenerator, count: int, area: Rect2, min_road: float, min_gap: float) -> Array:
	var out: Array = []
	var tries := 0
	while out.size() < count and tries < count * 80:
		tries += 1
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		if road_dist(p) < min_road:
			continue
		if p.y > shore_z(p.x) - 1.2:
			continue
		if _rect_dist(p, Vector2(STREET_X, -12), Vector2(2.4, 7.2)) < 0.4:
			continue
		if _rect_dist(p, PLAZA_C, Vector2(2.8, 2.8)) < 0.4:
			continue
		var ok := true
		for q in out:
			if p.distance_to(q) < min_gap:
				ok = false
				break
		if ok:
			out.append(p)
	return out

func _gen_grass_positions() -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261213
	var out: Array = []
	# bordas da estrada: amostras ao longo da polilinha, dois lados
	for i in ROAD.size() - 1:
		var a := ROAD[i]
		var b := ROAD[i + 1]
		var seg_len := a.distance_to(b)
		var steps := int(seg_len / 1.05)
		var dir := (b - a) / seg_len
		var perp := Vector2(-dir.y, dir.x)
		for s in steps:
			for side: float in [-1.0, 1.0]:
				if rng.randf() < 0.22:
					continue
				var t := (s + rng.randf()) / steps
				var p: Vector2 = a + (b - a) * t + perp * side * rng.randf_range(1.95, 2.9)
				if absf(p.x) > 19.2 or absf(p.y) > 19.2:
					continue
				out.append(p)
	# borda leste da rua (alem do meio-fio)
	for i in 14:
		out.append(Vector2(STREET_X + rng.randf_range(2.0, 3.4), rng.randf_range(STREET_Z0, STREET_Z1 + 1.5)))
	# sul da praca
	for i in 8:
		out.append(Vector2(PLAZA_C.x + rng.randf_range(-2.4, 2.4), PLAZA_C.y + rng.randf_range(2.9, 3.8)))
	# campo de grama: dispersao com rejeicao por campos (densidade A4.1)
	var tries := 0
	var min_gap := 1.6 if grass_target <= 150 else 0.85
	while out.size() < grass_target and tries < grass_target * 30:
		tries += 1
		var p: Vector2 = Vector2(rng.randf_range(-19, 19), rng.randf_range(-19, 10.5))
		if road_dist(p) < 3.1:
			continue
		if _rect_dist(p, Vector2(STREET_X, -12), Vector2(2.2, 7.0)) < 0.4:
			continue
		if _rect_dist(p, PLAZA_C, Vector2(2.6, 2.6)) < 0.4:
			continue
		var ok := true
		for q in out:
			if p.distance_to(q) < min_gap:
				ok = false
				break
		if ok:
			out.append(p)
	var result: Array = []
	for p in out:
		result.append({
			"pos": [snappedf(p.x, 0.01), snappedf(height_at(p.x, p.y), 0.01), snappedf(p.y, 0.01)],
			"size": snappedf(rng.randf_range(0.9, 1.6), 0.01),
			"rot_deg": snappedf(rng.randf_range(0, 360), 0.1),
			"seed": rng.randi_range(1, 999999),
		})
	return result

func _build_vegetation() -> void:
	_veg = Node3D.new()
	_veg.name = "Vegetacao"
	add_child(_veg)
	_make_flat_textures()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261214
	# --- grama: posicoes de tuft_positions.json (geradas dos campos, seed fixa),
	# mistura GRA-001/002/003 por seed do patch; MultiMesh + shader de flexao
	var positions := _gen_grass_positions()
	var payload := {
		"type": "grass_patch", "count": positions.size(), "patch_size_m": [1.0, 2.0],
		"note": "posicoes de PATCHES de grama (1-2 m); malhas GRA-001/002/003 + vegetacao_flexao; pusher via PUSHER_TEST -> pushers[0]",
		"patches": positions,
	}
	var f := FileAccess.open(KITDIR + "test/tuft_positions.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(payload, "\t"))
		f.close()
	var grass_xf := {"grama_patch_1x1": [], "grama_patch_alta": [], "grama_patch_2x2": []}
	for d in positions:
		var p: Array = d["pos"]
		var pick: int = int(d["seed"]) % 10
		var asset := "grama_patch_1x1" if pick < 4 else ("grama_patch_alta" if pick < 7 else "grama_patch_2x2")
		var s: float = d["size"] * (0.55 if asset == "grama_patch_2x2" else 1.0)
		var basis := Basis(Vector3.UP, deg_to_rad(d["rot_deg"])) * Basis.from_scale(Vector3.ONE * s)
		grass_xf[asset].append(Transform3D(basis, Vector3(p[0], p[1], p[2])))
	for asset in grass_xf:
		_add_multimesh(asset, grass_xf[asset], 1.0, 0.4, "Grama_" + asset, false)
	# --- mato/arbusto: bordas da estrada + borda florestal oeste + leste da rua
	var brush_pts := _road_edge_points(rng, 2.3, 2.35, 3.5, 0.3)
	for i in 14:
		brush_pts.append(Vector2(rng.randf_range(-15.6, -13.2), rng.randf_range(-16.0, 8.0)))
	for i in 5:
		brush_pts.append(Vector2(STREET_X + rng.randf_range(2.2, 3.2), rng.randf_range(STREET_Z0, STREET_Z1)))
	var brush_xf := {"mato_patch": [], "arbusto_patch": []}
	for p in brush_pts:
		var asset := "mato_patch" if rng.randf() < 0.6 else "arbusto_patch"
		brush_xf[asset].append(_xf(p, rng.randf_range(0, 360), rng.randf_range(0.8, 1.25)))
	for asset in brush_xf:
		_add_multimesh(asset, brush_xf[asset], 0.3, 1.0, "Mato_" + asset)
	# --- rochas decorativas (ROC-003 A/B + musgo), dispersas
	var rock_pts := _scatter_free(rng, 12, Rect2(-19, -19, 38, 29), 2.4, 3.2)
	rock_pts.append(Vector2(16.8, -16.6))
	rock_pts.append(Vector2(-15.8, 4.6))
	var rock_assets := ["rochas_grupo_a", "rochas_grupo_a_musgo", "rochas_grupo_b", "rochas_grupo_b_musgo"]
	var rock_xf := {}
	for a in rock_assets:
		rock_xf[a] = []
	for i in rock_pts.size():
		rock_xf[rock_assets[i % 4]].append(_xf(rock_pts[i], rng.randf_range(0, 360), rng.randf_range(0.75, 1.3)))
	for a in rock_assets:
		_add_multimesh(a, rock_xf[a], -1.0, 0.0, "Rochas_" + a)
	# --- samambaias: margem da agua + bordas da estrada
	var fern_xf: Array = []
	for i in 14:
		var x := rng.randf_range(-18.0, 18.0)
		fern_xf.append(_xf(Vector2(x, shore_z(x) - rng.randf_range(1.0, 2.4)), rng.randf_range(0, 360), rng.randf_range(0.8, 1.3)))
	for p in _road_edge_points(rng, 6.0, 2.6, 3.4, 0.45):
		fern_xf.append(_xf(p, rng.randf_range(0, 360), rng.randf_range(0.8, 1.2)))
	_add_multimesh("samambaia_grupo", fern_xf, 1.0, 0.3, "Samambaias", false)
	# --- flores: bordas da estrada + sul da praca (materiais originais, sem flexao)
	var flower_xf: Array = []
	for p in _road_edge_points(rng, 5.0, 2.5, 3.3, 0.4):
		flower_xf.append(_xf(p, rng.randf_range(0, 360), rng.randf_range(0.9, 1.4)))
	for i in 5:
		flower_xf.append(_xf(Vector2(PLAZA_C.x + rng.randf_range(-2.6, 2.6), PLAZA_C.y + rng.randf_range(3.0, 4.0)), rng.randf_range(0, 360), 1.1))
	_add_multimesh("flores_patch", flower_xf, -1.0, 0.0, "Flores", false)
	# --- borda florestal oeste: 4 clusters (volume) + 3 heroes + 1 jovem na frente
	_place_veg("cluster_arvores", Vector3(-16.5, height_at(-16.5, -13.0), -13.0), 15.0, Vector3(8, 6, 8), 3.0)
	_place_veg("cluster_arvores", Vector3(-17.0, height_at(-17.0, -5.0), -5.0), 95.0, Vector3(8, 6, 8), 3.0)
	_place_veg("cluster_arvores", Vector3(-16.5, height_at(-16.5, 3.0), 3.0), 210.0, Vector3(8, 6, 8), 3.0)
	_place_veg("cluster_arvores", Vector3(-17.0, height_at(-17.0, 8.5), 8.5), 320.0, Vector3(8, 6, 8), 3.0)
	_place_hero("arvore_hero", Vector2(-12.5, -8.0), 40.0)
	_place_hero("arvore_hero", Vector2(-13.0, 1.5), 160.0)
	_place_hero("arvore_hero", Vector2(-11.5, 7.5), 260.0)
	_place_hero("arvore_jovem", Vector2(-9.5, 2.5), 80.0)
	# --- tronco caido (set) junto a borda florestal + variante musgo
	_place_veg("tronco_caido_set", Vector3(-12.0, height_at(-12.0, 5.5), 5.5), 30.0, Vector3(5.4, 0.8, 1.2), 0.4)
	_place_veg("tronco_caido_set_musgo", Vector3(-14.5, height_at(-14.5, -10.0), -10.0), 120.0, Vector3(5.4, 0.8, 1.2), 0.4)
	# --- camp corner perto da estrada, pocao + maca sobre os prop-mounts
	var camp_p := Vector2(-3.5, 4.6)
	var camp_y := height_at(camp_p.x, camp_p.y)
	var camp_rot := -20.0
	_place_veg("camp_corner", Vector3(camp_p.x, camp_y, camp_p.y), camp_rot, Vector3(3.1, 0.8, 1.7), 0.4)
	var camp_basis := Basis(Vector3.UP, deg_to_rad(camp_rot))
	var camp_origin := Vector3(camp_p.x, camp_y, camp_p.y)
	_place_veg("pocao", camp_origin + camp_basis * Vector3(0.73, 0.55, -0.65), 0.0)
	_place_veg("maca", camp_origin + camp_basis * Vector3(0.99, 0.55, -0.47), 0.0)

func _build_pusher() -> void:
	_pusher = Node3D.new()
	_pusher.name = "PUSHER_TEST"
	add_child(_pusher)
	var vis := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.35
	sm.height = 0.7
	vis.mesh = sm
	vis.visible = false  # pusher invisivel: so empurra a grama via uniform
	_pusher.add_child(vis)
	# caminho cruzando a faixa de grama da borda da estrada (lado sul do trecho central)
	var pts := [Vector2(-12, 0.6), Vector2(-5, 3.4), Vector2(3, 7.0), Vector2(7, 9.6)]
	var anim := Animation.new()
	anim.length = 10.0
	anim.loop_mode = Animation.LOOP_LINEAR
	var track := anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(track, NodePath("PUSHER_TEST"))
	for i in pts.size():
		var t := 10.0 * float(i) / float(pts.size() - 1) * 0.5
		anim.track_insert_key(track, t, Vector3(pts[i].x, height_at(pts[i].x, pts[i].y) + 0.4, pts[i].y))
	for i in pts.size():
		var j := pts.size() - 1 - i
		var t := 5.0 + 10.0 * float(i) / float(pts.size() - 1) * 0.5
		anim.track_insert_key(track, t, Vector3(pts[j].x, height_at(pts[j].x, pts[j].y) + 0.4, pts[j].y))
	var lib := AnimationLibrary.new()
	lib.add_animation("pusher_cross", anim)
	var ap := AnimationPlayer.new()
	ap.name = "PusherAnim"
	ap.add_animation_library("", lib)
	add_child(ap)
	ap.play("pusher_cross")

func _ready() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.49, 0.78, 0.97)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.58, 0.70, 0.88)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.fog_enabled = true
	env.fog_light_color = Color(0.75, 0.85, 0.95)
	env.fog_density = 0.0012
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.03
	env.adjustment_brightness = 1.0
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_color = Color(1.0, 0.90, 0.72)
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	add_child(sun)
	_build_ground()
	_build_water()
	_build_street()
	_build_vegetation()
	_build_pusher()

func _process(_delta: float) -> void:
	# contrato do pusher: pushers[0] = (x, z, raio 1.2, forca 1.0); a amplitude
	# por tipo vem do bend_strength do material (grama 1.0, mato 0.3)
	if _pusher and _flex_mats.size() > 0:
		var arr := PackedVector4Array()
		arr.resize(8)
		var p := _pusher.global_position
		arr[0] = Vector4(p.x, p.z, 1.2, 1.0)
		for m in _flex_mats:
			m.set_shader_parameter("pushers", arr)
