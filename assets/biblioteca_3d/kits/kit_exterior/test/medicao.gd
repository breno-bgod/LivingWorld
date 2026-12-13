extends Node3D
## Cena de medicao A4 FINAL: patch de chao (sem a vegetacao da cena do patch)
## + slots MultiMesh com os GLBs REAIS do piloto (hero x30, cluster x6, grama
## x150 das posicoes de tuft_positions.json, mato x100, rochas x60) e relatorio
## numerico: instancias, tris reais (malha x instancias), draw calls (monitor +
## estrutural), memoria de textura, frame time de 120 frames (renderizacao por
## software = valor relativo) e comparativo de clustering com tris medidos.
## Rodar: ver test/README.md. Saida: stdout + medicao_final.txt (a4-piloto).
## Captura opcional: MEDICAO_SHOT=/caminho.png salva o overview no frame 40.

const KITDIR := "res://assets/biblioteca_3d/kits/kit_exterior/"
const AnimeMateriais := preload("res://assets/biblioteca_3d/anime_materiais.gd")
const SLOT_COUNTS := {"hero": 30, "cluster": 6, "patch": 150, "brush": 100, "rock": 60}
# tufos fundidos por patch (fichas: 24-46) e tris/tufo da matematica de
# cobertura da vegetacao (2400 tufos = 38400 tris -> 16 tris/tufo)
const TUFTS_PER_PATCH := {"grama_patch_1x1": 24, "grama_patch_alta": 30, "grama_patch_2x2": 46}
const TUFT_TRIS := 16
const HEROES_PER_CLUSTER := 7  # cobertura: 49 clusters = 343 heroes (resumo vegetacao)

var _patch: Node3D
var _slots: Dictionary = {}
var _slot_surfaces := 0
var _frames := 0
var _warmup := 0
var _time_acc := 0.0
var _draw_calls := 0
var _shot_path := ""
var _shot_done := false
var _flat_normal: ImageTexture
var _white_tex: ImageTexture

func _mesh_tris(mesh: Mesh) -> int:
	var total := 0
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var idx_v: Variant = arrays[Mesh.ARRAY_INDEX]
		var idx: PackedInt32Array = idx_v if idx_v != null else PackedInt32Array()
		if idx.size() > 0:
			total += idx.size() / 3
		else:
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			total += verts.size() / 3
	return total

func _make_flat_textures() -> void:
	var nimg := Image.create(2, 2, false, Image.FORMAT_RGB8)
	nimg.fill(Color(0.5, 0.5, 1.0))
	_flat_normal = ImageTexture.create_from_image(nimg)
	var wimg := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	wimg.fill(Color.WHITE)
	_white_tex = ImageTexture.create_from_image(wimg)

func _flex_material(src_mat: Material, strength: float, height_ref: float) -> ShaderMaterial:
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
	return m

func _glb_mesh_parts(asset: String) -> Array:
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

func _add_slot(slot: String, asset: String, transforms: Array, bend: float, height_ref: float) -> void:
	# um MultiMesh por malha do GLB (hero: copa/galhos/tronco; cluster: casca/folha)
	var parts := _glb_mesh_parts(asset)
	var tris_each := 0
	var surfaces := 0
	for pi in parts.size():
		var part: Dictionary = parts[pi]
		var mesh: Mesh = part["mesh"]
		tris_each += _mesh_tris(mesh)
		surfaces += mesh.get_surface_count()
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
		mmi.name = "Slot_%s_%s_%d" % [slot, asset, pi]
		mmi.multimesh = mm
		if slot == "patch":
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
	_slot_surfaces += surfaces
	if not _slots.has(slot):
		_slots[slot] = {"count": 0, "tris_total": 0, "detail": []}
	_slots[slot]["count"] += transforms.size()
	_slots[slot]["tris_total"] += tris_each * transforms.size()
	_slots[slot]["detail"].append("%s x%d (%d tris/cada)" % [asset, transforms.size(), tris_each])

func _scatter(rng: RandomNumberGenerator, count: int, area: Rect2, min_road: float) -> Array:
	var out: Array = []
	var tries := 0
	while out.size() < count and tries < count * 80:
		tries += 1
		var p := Vector2(rng.randf_range(area.position.x, area.end.x), rng.randf_range(area.position.y, area.end.y))
		if _patch.road_dist(p) < min_road:
			continue
		if p.y > _patch.shore_z(p.x) - 1.2:
			continue
		if _patch._rect_dist(p, Vector2(12, -12), Vector2(2.4, 7.2)) < 0.3:
			continue
		if _patch._rect_dist(p, Vector2(-11, -11), Vector2(2.8, 2.8)) < 0.3:
			continue
		out.append(p)
	return out

func _xfs(rng: RandomNumberGenerator, pts: Array, smin: float, smax: float) -> Array:
	var out: Array = []
	for p in pts:
		var s := rng.randf_range(smin, smax)
		var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)) * Basis.from_scale(Vector3.ONE * s)
		out.append(Transform3D(basis, Vector3(p.x, _patch.height_at(p.x, p.y), p.y)))
	return out

func _ready() -> void:
	_shot_path = OS.get_environment("MEDICAO_SHOT")
	if _shot_path != "":
		get_tree().root.size = Vector2i(1600, 900)
	_make_flat_textures()
	_patch = (load(KITDIR + "test/patch_chao.tscn") as PackedScene).instantiate()
	add_child(_patch)
	# a medicao usa o chao+slabs do patch e os proprios slots: remove a
	# vegetacao da cena do patch para nao contar duas vezes
	var veg := _patch.get_node_or_null("Vegetacao")
	if veg:
		_patch.remove_child(veg)
		veg.free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261213
	# heroes x30 (floresta NW + dispersao) e clusters x6
	var hero_pos := _scatter(rng, SLOT_COUNTS["hero"], Rect2(-19, -19, 24, 28), 3.4)
	_add_slot("hero", "arvore_hero", _xfs(rng, hero_pos, 0.85, 1.15), -1.0, 0.0)
	var cluster_pos := _scatter(rng, SLOT_COUNTS["cluster"], Rect2(-19, -19, 22, 24), 5.0)
	_add_slot("cluster", "cluster_arvores", _xfs(rng, cluster_pos, 0.9, 1.1), -1.0, 0.0)
	# grama x150: posicoes exportadas (tuft_positions.json), mistura GRA-001/002/003
	var grass_xf := {"grama_patch_1x1": [], "grama_patch_alta": [], "grama_patch_2x2": []}
	var f := FileAccess.open(KITDIR + "test/tuft_positions.json", FileAccess.READ)
	if f:
		var data: Dictionary = JSON.parse_string(f.get_as_text())
		for d in data["patches"]:
			var pick: int = int(d["seed"]) % 10
			var asset := "grama_patch_1x1" if pick < 4 else ("grama_patch_alta" if pick < 7 else "grama_patch_2x2")
			var s: float = d["size"] * (0.55 if asset == "grama_patch_2x2" else 1.0)
			var basis := Basis(Vector3.UP, deg_to_rad(d["rot_deg"])) * Basis.from_scale(Vector3.ONE * s)
			grass_xf[asset].append(Transform3D(basis, Vector3(d["pos"][0], d["pos"][1], d["pos"][2])))
	for asset in grass_xf:
		_add_slot("patch", asset, grass_xf[asset], 1.0, 0.4)
	# mato x100 (MAT-001 60 + ARB-001 40)
	var brush_pos := _scatter(rng, SLOT_COUNTS["brush"], Rect2(-19, -19, 38, 28), 2.6)
	_add_slot("brush", "mato_patch", _xfs(rng, brush_pos.slice(0, 60), 0.8, 1.3), 0.3, 1.0)
	_add_slot("brush", "arbusto_patch", _xfs(rng, brush_pos.slice(60), 0.8, 1.3), 0.3, 1.0)
	# rochas x60 (ROC-003 A/B + musgo, 15 cada)
	var rock_pos := _scatter(rng, SLOT_COUNTS["rock"], Rect2(-19, -19, 38, 30), 2.2)
	var rock_assets := ["rochas_grupo_a", "rochas_grupo_a_musgo", "rochas_grupo_b", "rochas_grupo_b_musgo"]
	for i in 4:
		_add_slot("rock", rock_assets[i], _xfs(rng, rock_pos.slice(i * 15, i * 15 + 15), 0.7, 1.4), -1.0, 0.0)
	# camera do jogo (45 graus, ortografica) para frame time representativo
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 36.0
	add_child(cam)
	var target := Vector3(0, 0, 0.5)
	cam.global_position = target + Vector3(0.5, 0.7071, 0.5).normalized() * 42.0
	cam.look_at(target, Vector3.UP)
	cam.current = true

func _collect_patch_stats() -> Dictionary:
	var tris := 0
	var surfaces := 0
	var instances := 0
	var slab_tris := 0
	var slab_surfaces := 0
	var slab_count := 0
	var stack: Array = [_patch]
	while stack.size() > 0:
		var node: Node = stack.pop_back()
		for c in node.get_children():
			stack.append(c)
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			if mi.mesh:
				var t := _mesh_tris(mi.mesh)
				tris += t
				surfaces += mi.mesh.get_surface_count()
				instances += 1
				var anc: Node = mi
				var is_slab := false
				while anc != null and anc != _patch:
					if anc.is_in_group("lad_slab"):
						is_slab = true
						break
					anc = anc.get_parent()
				if is_slab:
					slab_tris += t
					slab_surfaces += mi.mesh.get_surface_count()
					slab_count += 1
	return {"tris": tris, "surfaces": surfaces, "instances": instances,
		"slab_tris": slab_tris, "slab_surfaces": slab_surfaces, "slab_count": slab_count}

func _texture_memory() -> Dictionary:
	var seen := {}
	var stack: Array = [self]
	while stack.size() > 0:
		var node: Node = stack.pop_back()
		for c in node.get_children():
			stack.append(c)
		var mesh: Mesh = null
		var mi: MeshInstance3D = null
		if node is MeshInstance3D:
			mi = node as MeshInstance3D
			mesh = mi.mesh
		elif node is MultiMeshInstance3D:
			var mmi := node as MultiMeshInstance3D
			if mmi.multimesh:
				mesh = mmi.multimesh.mesh
		if mesh:
			for s in mesh.get_surface_count():
				var m: Material = null
				if mi:
					m = mi.get_surface_override_material(s)
				if m == null:
					m = mesh.surface_get_material(s)
				_collect_mat_textures(m, seen)
			if mi and mi.material_override:
				_collect_mat_textures(mi.material_override, seen)
	var raw := 0
	for k in seen:
		raw += seen[k]
	return {"textures": seen.size(), "raw_bytes": raw, "compressed_est_bytes": int(raw / 6.0)}

func _collect_mat_textures(m: Material, seen: Dictionary) -> void:
	if m == null:
		return
	if m is StandardMaterial3D:
		var sm := m as StandardMaterial3D
		for t in [sm.albedo_texture, sm.normal_texture, sm.roughness_texture, sm.ao_texture, sm.metallic_texture]:
			if t:
				_add_tex(t, seen)
	elif m is ShaderMaterial:
		var sh := m as ShaderMaterial
		for p in sh.shader.get_shader_uniform_list():
			if p["type"] == TYPE_OBJECT:
				var v = sh.get_shader_parameter(p["name"])
				if v is Texture2D:
					_add_tex(v, seen)

func _add_tex(t: Texture2D, seen: Dictionary) -> void:
	var key := str(t.get_instance_id())
	if seen.has(key):
		return
	seen[key] = int(t.get_width() * t.get_height() * 4 * 1.33)  # RGBA + mips

func _process(delta: float) -> void:
	if _warmup < 10:
		_warmup += 1
		return
	_frames += 1
	_time_acc += delta
	_draw_calls = maxi(_draw_calls, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	if _shot_path != "" and not _shot_done and _frames >= 40:
		_shot_done = true
		var img := get_viewport().get_texture().get_image()
		img.save_png(_shot_path)
		print("[MEDICAO] captura salva: ", _shot_path)
	if _frames >= 120:
		_report()
		get_tree().quit()

func _report() -> void:
	var lines: Array[String] = []
	var avg_ms := _time_acc / _frames * 1000.0
	var ps := _collect_patch_stats()
	var tm := _texture_memory()
	lines.append("[MEDICAO] ===== cena de medicao A4 FINAL (GLBs reais) =====")
	var slot_tris := 0
	for slot in ["hero", "cluster", "patch", "brush", "rock"]:
		var s: Dictionary = _slots[slot]
		slot_tris += s["tris_total"]
		lines.append("[MEDICAO] slot %s: instancias=%d tris_total=%d | %s" % [
			slot, s["count"], s["tris_total"], ", ".join(s["detail"])])
	lines.append("[MEDICAO] patch (chao+agua+slabs+edges+curb, sem vegetacao): instancias_mesh=%d superficies=%d tris=%d" % [ps["instances"], ps["surfaces"], ps["tris"]])
	lines.append("[MEDICAO] TOTAL tris (slots reais + patch): %d" % (slot_tris + ps["tris"]))
	lines.append("[MEDICAO] draw calls: monitor=%d | estrutural=%d (superficies slots=%d + superficies patch=%d; monitor inclui passes de sombra)" % [
		_draw_calls, _slot_surfaces + ps["surfaces"], _slot_surfaces, ps["surfaces"]])
	lines.append("[MEDICAO] texturas: %d unicas | memoria bruta c/ mips=%.1f MB | estimada comprimida=%.1f MB (RGBA+mips /6)" % [
		tm["textures"], tm["raw_bytes"] / 1048576.0, tm["compressed_est_bytes"] / 1048576.0])
	lines.append("[MEDICAO] frame time medio (120 frames): %.2f ms — renderizacao por software (llvmpipe/headless): valor RELATIVO, nao e FPS do moto g04s" % avg_ms)
	# ---- clustering com tris medidos ----
	lines.append("[MEDICAO] ===== clustering (antes/depois, tris medidos dos GLBs) =====")
	var filler_tris := 20  # ladrilho 1x1 medido (ext_cha_lad_003_filler)
	lines.append("[MEDICAO] rua+praca como SLABS: instancias=%d superficies=%d tris=%d" % [ps["slab_count"], ps["slab_surfaces"], ps["slab_tris"]])
	lines.append("[MEDICAO] rua+praca como LADRILHOS INDIVIDUAIS: instancias=%d draw calls=%d tris~%d (ladrilho plano 20 tris, sem detalhe de dano)" % [40, 40, 40 * filler_tris])
	var tuft_count := 0
	var grass_detail: Array = _slots["patch"]["detail"]
	for dstr in grass_detail:
		for asset in TUFTS_PER_PATCH:
			if dstr.begins_with(asset):
				var n := int(dstr.split(" x")[1].split(" ")[0])
				tuft_count += n * TUFTS_PER_PATCH[asset]
	lines.append("[MEDICAO] grama como PATCHES: instancias=%d tris=%d draw calls=%d (3 MultiMesh GRA-001/002/003)" % [
		_slots["patch"]["count"], _slots["patch"]["tris_total"], 3])
	lines.append("[MEDICAO] grama como TUFOS: instancias=%d tris~%d (16 tris/tufo) draw calls=1 (MultiMesh)" % [tuft_count, tuft_count * TUFT_TRIS])
	var hero_tris_each := 3536
	lines.append("[MEDICAO] floresta 6 clusters: instancias=%d tris=%d (cobertura ~%d m2)" % [6, _slots["cluster"]["tris_total"], 6 * 64])
	lines.append("[MEDICAO] mesma cobertura em HEROES: instancias=%d tris=%d (7 heroes/cluster)" % [
		6 * HEROES_PER_CLUSTER, 6 * HEROES_PER_CLUSTER * hero_tris_each])
	lines.append("[MEDICAO] mato como PATCHES: instancias=%d tris=%d | como arbustos individuais (~281 tris, 4/patch): instancias~%d tris~%d" % [
		_slots["brush"]["count"], _slots["brush"]["tris_total"], _slots["brush"]["count"] * 4, _slots["brush"]["count"] * 4 * 281])
	lines.append("[MEDICAO] rochas como GRUPOS: instancias=%d tris=%d | como pedras individuais (5/grupo, ROC-001 320 tris): instancias=%d tris=%d" % [
		_slots["rock"]["count"], _slots["rock"]["tris_total"], _slots["rock"]["count"] * 5, _slots["rock"]["count"] * 5 * 320])
	lines.append("[MEDICAO] ===== fim =====")
	for l in lines:
		print(l)
	var out := FileAccess.open(OS.get_environment("HOME") + "/workspace/olime-road/a4-piloto/medicao_final.txt", FileAccess.WRITE)
	if out:
		out.store_string("\n".join(lines) + "\n")
		out.close()
