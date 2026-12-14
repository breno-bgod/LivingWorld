extends Node3D
## Olime Road A7 — capturas do Kit Casa: rua das 10 residencias, interiores
## (cenas separadas), estados de telhado, prova de integracao Geo.house
## (fases/cutaway/ruina), teste de contorno e previas por peca.
## Camera ortografica A3/A4 (offset 16,20,19.5; interiores 10,26,14).
## Saidas em ~/workspace/olime-road/a7-kit-casa/ + <peca>_preview.png.

const OUT := "/workspace/olime-road/a7-kit-casa/"
const MATDIR := "res://assets/biblioteca_3d/materiais/"
const KitCasa := preload("res://scripts/kit_casa.gd")
const Geo := preload("res://scripts/geometry.gd")
const AnimeMateriais := preload("res://assets/biblioteca_3d/anime_materiais.gd")

var _cam: Camera3D
var _home := OS.get_environment("HOME")
var _medicao: Dictionary = {}
var _all_checks: Array[String] = []


func _shoot(path: String) -> void:
	for i in 6:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("[CAPTURE] ", path, " ", img.get_width(), "x", img.get_height())


func _frame(target: Vector3, size: float, steep := false, off_override := Vector3.ZERO) -> void:
	_cam.size = size
	var off := Vector3(10, 26, 14) if steep else Vector3(16, 20, 19.5)
	if off_override != Vector3.ZERO:
		off = off_override
	_cam.global_position = target + off.normalized() * 60.0
	_cam.look_at(target, Vector3.UP)


func _build_env() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.74, 0.92)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.80, 0.92)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -32, 0)
	sun.light_color = Color(1.0, 0.93, 0.80)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(160, 160)
	ground.mesh = pm
	ground.material_override = load(MATDIR + "grama/grama.tres")
	ground.position.y = -0.01
	add_child(ground)


func _plane(cx: float, cz: float, sx: float, sz: float, mat: String, y := 0.005) -> void:
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(sx, sz)
	g.mesh = pm
	g.material_override = load(MATDIR + mat)
	g.position = Vector3(cx, y, cz)
	add_child(g)


func _collect(kc) -> void:
	for c in kc.checks():
		_all_checks.append(c)


func _ready() -> void:
	get_tree().root.size = Vector2i(1600, 1200)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(_cam)
	_cam.current = true
	_build_env()
	await _street()
	await _interiors()
	await _roof_states()
	await _integration()
	await _outline_test()
	await _previews()
	_medicao["checks"] = _all_checks
	var f := FileAccess.open(_home + OUT + "medicao_a7.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(_medicao, "\t"))
	var fails := _all_checks.filter(func(c): return c.begins_with("FAIL"))
	print("[A7] checks: ", _all_checks.size(), " total, ", fails.size(), " FAIL")
	for c in fails:
		print("[A7] ", c)
	print("[A7] capturas concluidas")
	get_tree().quit()


# ---------- rua das 10 residencias ----------

func _street() -> void:
	var order := ["cabana", "vila_padrao", "vila_varanda", "sobrado", "casa_l",
			"casa_pedra", "casa_madeira", "comercial", "declive", "casa_grande"]
	var street := Node3D.new()
	street.name = "Rua10Casas"
	add_child(street)
	var x := -52.0
	var centers: Dictionary = {}
	var totals := {"tris": 0, "draw_calls_structural": 0, "instances_total": 0, "texture_bytes_est": 0}
	for rid in order:
		var kc = KitCasa.new()
		var variant: int = {"cabana": 0, "vila_varanda": 1, "sobrado": 2}.get(rid, 1)
		var fp: Vector2 = KitCasa.footprint_for(variant, "kit_casa:" + rid)
		var cx := x + fp.x / 2.0
		var hy := 0.5
		if rid == "declive":
			hy = 1.4 # lote elevado: fundacao alta + escadas de entrada
			var block := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(fp.x + 2.0, 0.9, fp.y + 2.0)
			block.mesh = bm
			block.material_override = load(MATDIR + "terra/terra.tres")
			block.position = Vector3(cx, 0.45, 0)
			street.add_child(block)
		var house: Node3D = kc.build_house(street, Vector3(cx, hy, 0), variant, "kit_casa:" + rid)
		if rid == "declive":
			Geo.foundation(house, 0.9, 0.0, 2.0)
		centers[rid] = Vector3(cx, hy, 0)
		_collect(kc)
		var st: Dictionary = kc.stats()
		_medicao["casa_" + rid] = st
		for k in totals:
			totals[k] += int(st[k])
		x += fp.x + 3.2
	# rua de ladrilhos a frente das fachadas (frentes voltadas para a rua)
	_plane((x - 52.0) / 2.0 - 26.0, 6.2, x + 56.0, 3.4, "ladrilho_novo/ladrilho_novo.tres")
	_plane((x - 52.0) / 2.0 - 26.0, 4.3, x + 56.0, 0.5, "terra/terra.tres")
	_medicao["rua_10_casas_totais"] = totals
	var mid := Vector3((x - 52.0) / 2.0 - 26.0, 1.5, 1.0)
	_frame(mid, 95.0)
	await _shoot(_home + OUT + "rua_10_casas_overview.png")
	_frame(centers["sobrado"] + Vector3(0, 2.0, 1.0), 20.0)
	await _shoot(_home + OUT + "rua_sobrado_varanda.png")
	_frame(centers["casa_l"] + Vector3(1.0, 2.0, 2.0), 20.0)
	await _shoot(_home + OUT + "rua_casa_l.png")
	_frame(centers["declive"] + Vector3(0, 1.0, 1.5), 18.0)
	await _shoot(_home + OUT + "rua_declive.png")
	# close-ups de junta/detalhe
	_frame(centers["sobrado"] + Vector3(1.0, 5.6, 2.1), 4.5)
	await _shoot(_home + OUT + "detalhe_junta_telhado.png")
	_frame(centers["sobrado"] + Vector3(0, 1.2, 2.2), 4.0)
	await _shoot(_home + OUT + "detalhe_porta_reforcada.png")
	_frame(centers["sobrado"] + Vector3(0, 5.9, 2.2), 4.0)
	await _shoot(_home + OUT + "detalhe_dormer.png")
	_frame(centers["casa_l"] + Vector3(3.0, 4.3, 2.0), 5.0)
	await _shoot(_home + OUT + "detalhe_vale_juncao.png")
	_frame(centers["vila_varanda"] + Vector3(0, 1.4, 2.8), 6.0)
	await _shoot(_home + OUT + "detalhe_varanda.png")
	_frame(centers["comercial"] + Vector3(0, 1.6, 2.8), 8.0)
	await _shoot(_home + OUT + "detalhe_comercial.png")
	remove_child(street)
	street.queue_free()
	await get_tree().process_frame


# ---------- interiores ----------

func _interiors() -> void:
	for iid in ["cabana", "vila", "loja"]:
		var kc = KitCasa.new()
		var root: Node3D = kc.build_interior(self, iid)
		_collect(kc)
		_medicao["interior_" + iid] = kc.stats()
		var size := 11.0 if iid == "cabana" else 15.0
		_frame(Vector3(0, 0.4, 0), size, true)
		await _shoot(_home + OUT + "interior_" + iid + ".png")
		remove_child(root)
		root.queue_free()
		await get_tree().process_frame
	# sobrado: terrio (oculta andar 2) e andar superior
	var kc2 = KitCasa.new()
	var sob: Node3D = kc2.build_interior(self, "sobrado")
	_collect(kc2)
	_medicao["interior_sobrado"] = kc2.stats()
	for ch in sob.get_children():
		if ch is MeshInstance3D and int(ch.get_meta("andar", 1)) == 2:
			ch.visible = false
	_frame(Vector3(0, 0.4, 0), 14.0, true)
	await _shoot(_home + OUT + "interior_sobrado_terreo.png")
	for ch in sob.get_children():
		if ch is MeshInstance3D:
			ch.visible = true
	_frame(Vector3(0, 3.4, 0), 14.0, true)
	await _shoot(_home + OUT + "interior_sobrado_andar.png")
	_frame(Vector3(-1.4, 1.6, -1.2), 6.0, true)
	await _shoot(_home + OUT + "interior_sobrado_escada.png")
	remove_child(sob)
	sob.queue_free()
	await get_tree().process_frame


# ---------- estados de telhado ----------

func _roof_states() -> void:
	var wrap := Node3D.new()
	add_child(wrap)
	var specs := [["vila_padrao", 1], ["casa_pedra", 1], ["casa_abandonada", 0]]
	var x := -11.0
	for sp in specs:
		var kc = KitCasa.new()
		kc.build_house(wrap, Vector3(x, 0.5, 0), sp[1], "kit_casa:" + sp[0])
		_collect(kc)
		x += 11.0
	_frame(Vector3(0, 2.6, 0.5), 30.0)
	await _shoot(_home + OUT + "estados_telhado.png")
	_frame(Vector3(0, 3.6, 1.2), 9.0)
	await _shoot(_home + OUT + "estado_velha_close.png")
	_frame(Vector3(11, 3.2, 1.2), 8.0)
	await _shoot(_home + OUT + "estado_abandonada_close.png")
	remove_child(wrap)
	wrap.queue_free()
	await get_tree().process_frame


# ---------- prova de integracao (Geo.house com flag) ----------

func _integration() -> void:
	Geo.kit_casa_enabled = true
	var wrap := Node3D.new()
	add_child(wrap)
	var house: Node3D = Geo.house(wrap, Vector3(0, 0.5, 0), 1, "kit_casa:vila_varanda")
	Geo.foundation(house, 0.5, -0.4, 2.0)
	for ph in [0, 1, 2, 3]:
		Geo.show_house_phase(house, ph)
		_frame(Vector3(0, 1.2, 0.8), 13.0)
		await _shoot(_home + OUT + "integracao_fase" + str(ph) + ".png")
	# cutaway: observador dentro do footprint
	Geo.update_house_occlusion(house, Vector3(0, 0.6, 0))
	_frame(Vector3(0, 1.2, 0.8), 13.0, true)
	await _shoot(_home + OUT + "integracao_cutaway.png")
	Geo.update_house_occlusion(house, Vector3(30, 0.6, 30))
	# ruina: replica da matematica de society.apply_house_condition
	house.set_meta("ruined", true)
	var intact: Array = []
	for ch in house.get_children():
		if ch is MeshInstance3D:
			intact.append(ch.transform)
	var idx := 0
	for ch in house.get_children():
		if ch is MeshInstance3D:
			var t: Transform3D = intact[idx]
			idx += 1
			if ch.get_meta("roof", false):
				t.origin.y -= 0.72
				t.basis = t.basis.rotated(Vector3.FORWARD, 0.26 if idx % 2 == 0 else -0.26)
			t.origin.y *= 0.25
			t.basis = t.basis.scaled(Vector3(1, 0.30, 1))
			ch.transform = t
	Geo.show_house_phase(house, 3)
	_frame(Vector3(0, 0.8, 0.8), 13.0)
	await _shoot(_home + OUT + "integracao_ruina.png")
	Geo.kit_casa_enabled = false
	remove_child(wrap)
	wrap.queue_free()
	await get_tree().process_frame


# ---------- teste de contorno em arquitetura dura ----------

func _outline_test() -> void:
	var wrap := Node3D.new()
	add_child(wrap)
	var kc = KitCasa.new()
	var house: Node3D = kc.build_house(wrap, Vector3(0, 0.5, 0), 2, "kit_casa:sobrado")
	_collect(kc)
	_frame(Vector3(0, 2.8, 0.8), 15.0)
	await _shoot(_home + OUT + "outline_desligado.png")
	AnimeMateriais.apply_outline(house, 0.03)
	_frame(Vector3(0, 2.8, 0.8), 15.0)
	await _shoot(_home + OUT + "outline_ligado.png")
	_frame(Vector3(2.2, 3.4, 2.2), 5.0)
	await _shoot(_home + OUT + "outline_close.png")
	remove_child(wrap)
	wrap.queue_free()
	await get_tree().process_frame


# ---------- previas por peca ----------

func _previews() -> void:
	var f := FileAccess.open("res://assets/biblioteca_3d/kits/kit_casa/manifest.json", FileAccess.READ)
	var man: Dictionary = JSON.parse_string(f.get_as_text())
	var wrap := Node3D.new()
	add_child(wrap)
	for piece in man:
		var kc = KitCasa.new()
		kc._root = wrap
		kc._y_off = 0.0
		kc._place(piece, Vector3.ZERO, 0.0, 1)
		var bb: Dictionary = man[piece].get("bbox_sculta", {})
		var size := Vector3(1, 1, 1)
		var center := Vector3(0, 0.5, 0)
		if not bb.is_empty():
			var sz: Array = bb["size"]
			size = Vector3(float(sz[0]), float(sz[2]), float(sz[1]))
			center = Vector3(0, size.y / 2.0, 0)
		_frame(center, maxf(size.x, maxf(size.y, size.z)) * 1.9 + 0.4)
		var path: String = man[piece]["dir"] if man[piece].has("dir") else ""
		var fam: String = man[piece]["family"]
		await _shoot(ProjectSettings.globalize_path(
				"res://assets/biblioteca_3d/kits/kit_casa/" + fam + "/" + piece + "/" + piece + "_preview.png"))
		for ch in wrap.get_children():
			wrap.remove_child(ch)
			ch.queue_free()
		await get_tree().process_frame
	remove_child(wrap)
	wrap.queue_free()
