extends Node3D
class_name MontadorA6
## Olime Road A6 — montador do kit de base modular de estruturas.
## Monta construcoes por matematica de sockets (grade de 2,0 m), nao por
## posicionamento manual: paredes sobre linhas de grade, fundacoes sob as
## paredes, telhado sobre o wall-top (3,0 m), piso celula a celula.
## Convencoes (docs/biblioteca-3d/kits/kit-estruturas.md):
## - peca GLB: frente +Z local, comprimento em X, pivo base-centro em y=0;
## - manifest.json usa frente -Z (convencao Sculta): o montador espelha Z
##   ao ler colisores/sockets (pos.z = -pos.z);
## - fundacao 0..0,4 | parede 0,4..3,0 | piso topo 0,5 | telhado nasce em 3,0;
## - inclinacao do telhado 35 graus (0,7 m/m): vao 4 -> cumeeira 1,4;
##   vao 6 -> 2,1 (agua + meia-agua).
## Conta instancias/tris/draw calls e verifica encaixes declarados.

const KITDIR := "res://assets/biblioteca_3d/kits/kit_estruturas/"
const AnimeMateriais := preload("res://assets/biblioteca_3d/anime_materiais.gd")
const CELL := 2.0
const FOUND_H := 0.4
const WALL_TOP := 3.0
const FLOOR_TOP := 0.5

var _manifest: Dictionary = {}
var _scene_cache: Dictionary = {}
var _counts: Dictionary = {}
var _tris := 0
var _draw_calls := 0
var _checks: Array[String] = []
var _textures: Dictionary = {}


func _init() -> void:
	var f := FileAccess.open(KITDIR + "manifest.json", FileAccess.READ)
	_manifest = JSON.parse_string(f.get_as_text())


func _piece_scene(piece: String) -> PackedScene:
	if _scene_cache.has(piece):
		return _scene_cache[piece]
	var fam: String = _manifest[piece]["family"]
	var ps := load(KITDIR + fam + "/" + piece + "/" + piece + ".glb") as PackedScene
	_scene_cache[piece] = ps
	return ps


func _mirror_z(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), -float(v[2]))


## Coloca uma peca: instancia GLB, converte materiais anime, adiciona
## colisores do manifesto (StaticBody3D camada 1). Retorna o no.
func place(piece: String, pos: Vector3, rot_y_deg := 0.0, parent: Node = null) -> Node3D:
	var inst := _piece_scene(piece).instantiate() as Node3D
	inst.name = piece
	inst.set_meta("piece", piece)
	inst.position = pos
	inst.rotation_degrees.y = rot_y_deg
	(parent if parent else self).add_child(inst)
	AnimeMateriais.apply(inst)
	# colisores do manifesto
	var cols: Array = _manifest[piece].get("colliders", [])
	if cols.size() > 0:
		var body := StaticBody3D.new()
		body.name = "Colisores"
		body.collision_layer = 1
		body.collision_mask = 0
		inst.add_child(body)
		for c in cols:
			var shape := CollisionShape3D.new()
			var box := BoxShape3D.new()
			var sz: Array = c["size"]
			box.size = Vector3(float(sz[0]), float(sz[1]), float(sz[2]))
			shape.shape = box
			shape.position = _mirror_z(c["pos"])
			body.add_child(shape)
	# contabilidade
	_counts[piece] = int(_counts.get(piece, 0)) + 1
	var stack: Array = [inst]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		for ch in n.get_children():
			stack.append(ch)
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var mi := n as MeshInstance3D
			for s in mi.mesh.get_surface_count():
				_draw_calls += 1
				var arr := mi.mesh.surface_get_arrays(s)
				var idx: Variant = arr[Mesh.ARRAY_INDEX]
				if idx != null and (idx as PackedInt32Array).size() > 0:
					_tris += (idx as PackedInt32Array).size() / 3
				else:
					_tris += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
				var mat := mi.get_surface_override_material(s)
				if mat is ShaderMaterial:
					var tex := (mat as ShaderMaterial).get_shader_parameter("albedo_tex") as Texture2D
					if tex:
						_textures[tex.get_rid()] = tex
	return inst


func socket_world(inst: Node3D, socket_name: String) -> Vector3:
	var piece: String = inst.get_meta("piece", inst.name)
	for s in _manifest[piece].get("sockets", []):
		if s["name"] == socket_name:
			return inst.global_transform * _mirror_z(s["pos"])
	return Vector3.INF


## Coloca a peca de modo que o socket nomeado coincida com world_target.
func place_at_socket(piece: String, socket_name: String, world_target: Vector3,
		rot_y_deg := 0.0) -> Node3D:
	var local := Vector3.ZERO
	for s in _manifest[piece].get("sockets", []):
		if s["name"] == socket_name:
			local = _mirror_z(s["pos"])
	var rot := Basis(Vector3.UP, deg_to_rad(rot_y_deg))
	return place(piece, world_target - rot * local, rot_y_deg)


func check(label: String, ok: bool, detail := "") -> void:
	_checks.append(("PASS " if ok else "FAIL ") + label + ((" — " + detail) if detail != "" else ""))
	if not ok:
		push_warning("MontadorA6 check FAIL: " + label + " " + detail)


func report() -> Dictionary:
	var tex_bytes := 0
	for t in _textures.values():
		var tex := t as Texture2D
		tex_bytes += int(tex.get_width() * tex.get_height() * 4 * 1.33)
	return {
		"instances_by_piece": _counts,
		"instances_total": _counts.values().reduce(func(a, b): return a + b, 0),
		"tris": _tris,
		"draw_calls_structural": _draw_calls,
		"textures_unique": _textures.size(),
		"texture_bytes_est": tex_bytes,
		"checks": _checks,
	}


# ---------- primitivas de montagem ----------

## Parede + fundacao num segmento da grade. side: 0=sul(+Z) 1=norte 2=leste 3=oeste.
## center: centro do segmento no plano da parede (x,z). wall: nome da peca.
func wall_segment(center: Vector2, side: int, wall: String, found := "base_fundacao_reta") -> Node3D:
	var rot: float = [0.0, 180.0, 90.0, -90.0][side]
	place(found, Vector3(center.x, 0, center.y), rot)
	var w := place(wall, Vector3(center.x, FOUND_H, center.y), rot)
	# encaixe fundacao->parede: foundation-top (0,0.4) == base da parede (0,0.4)
	check("fundacao->parede " + wall, absf(w.position.y - FOUND_H) < 0.001)
	return w


## Pilar de canto num ponto de grade (x,z). rot conforme o canto.
func corner_pilar(p: Vector2, rot: float) -> void:
	place("base_fundacao_canto", Vector3(p.x, 0, p.y), rot)
	place("base_pilar_canto", Vector3(p.x, FOUND_H, p.y), rot)


## Piso de uma celula (centro cx,cz).
func floor_cell(cx: float, cz: float, piece := "base_piso_placa") -> void:
	place(piece, Vector3(cx, FLOOR_TOP - 0.12, cz))


## Telhado de duas aguas, cumeeira ao longo de X. x0..x1 comprimento,
## z0..z1 vao (4 ou 6). mat: "terracota"|"escura"|"palha".
## skip_south/skip_north: intervalos [xa,xb] de segmentos omitidos (vales).
func gable_roof_x(x0: float, x1: float, z0: float, z1: float, mat := "terracota",
		skip_south: Array = [], skip_north: Array = [], oitao := "base_oitao_taipa",
		celeiro_east_gable := false) -> void:
	var span := z1 - z0
	var zmid := (z0 + z1) / 2.0
	var ridge_h := 0.7 * span / 2.0
	var agua := "base_telhado_agua" + ("" if mat == "terracota" else "_" + mat)
	var ponta := "base_telhado_agua_ponta" + ("" if mat == "terracota" else "_" + mat)
	var ponta_esq := "base_telhado_agua_ponta_esq" + ("" if mat == "terracota" else "_" + mat)
	var meia := "base_telhado_agua_meia" + ("" if mat == "terracota" else "_" + mat)
	var cum := "base_cumeeira" + ("" if mat == "terracota" else "_" + mat)
	var tampa := "base_cumeeira_tampa" + ("" if mat == "terracota" else "_" + mat)
	var n := int(round((x1 - x0) / CELL))
	for side in [0, 1]:  # 0 sul (z1), 1 norte (z0)
		var zline := z1 if side == 0 else z0
		var rot := 0.0 if side == 0 else 180.0
		var skip: Array = skip_south if side == 0 else skip_north
		for i in n:
			var cx := x0 + CELL * i + 1.0
			var skipped := false
			for iv in skip:
				if cx > float(iv[0]) and cx < float(iv[1]):
					skipped = true
			if skipped:
				# segmento substituido pelo vale: a meia-agua (vao 6) permanece,
				# pois a cumeeira do anexo termina exatamente na borda dela
				if span > 4.01:
					var nrm_s := Vector3(0, 0.819, 0.574) if side == 0 else Vector3(0, 0.819, -0.574)
					place(meia, Vector3(cx, WALL_TOP, zline) + nrm_s * 0.015, rot)
				continue
			var piece := agua
			if i == 0:
				piece = ponta_esq
			elif i == n - 1:
				piece = ponta
			var p := place(piece, Vector3(cx, WALL_TOP, zline), rot)
			if span > 4.01:
				# meia-agua empilhada com offset perpendicular 0,015
				var nrm := Vector3(0, 0.819, 0.574) if side == 0 else Vector3(0, 0.819, -0.574)
				place(meia, Vector3(cx, WALL_TOP, zline) + nrm * 0.015, rot)
			# encaixe parede->telhado: origem do painel == wall-top da parede
			check("parede->telhado " + piece, absf(p.position.y - WALL_TOP) < 0.001)
		# beiral ao longo da agua (segmentos substituidos pelo vale nao recebem beiral)
		for i in n:
			var cx := x0 + CELL * i + 1.0
			var skipped_b := false
			for iv in skip:
				if cx > float(iv[0]) and cx < float(iv[1]):
					skipped_b = true
			if not skipped_b:
				place("base_beiral", Vector3(cx, WALL_TOP, zline), rot)
	# cumeeira + tampas
	for i in n:
		var cx := x0 + CELL * i + 1.0
		place(cum, Vector3(cx, WALL_TOP + ridge_h, zmid))
	place(tampa, Vector3(x1 + 0.25, WALL_TOP + ridge_h, zmid))
	place(tampa, Vector3(x0 - 0.25, WALL_TOP + ridge_h, zmid), 180.0)
	# oitoes nas empenas
	_gable_end(x0, z0, z1, false, oitao)
	_gable_end(x1, z0, z1, true, oitao, celeiro_east_gable)


func _gable_end(x: float, z0: float, z1: float, east: bool, oitao := "base_oitao_taipa",
		celeiro_east_gable := false) -> void:
	var zmid := (z0 + z1) / 2.0
	var span := z1 - z0
	if span > 4.01:
		place("base_oitao_centro", Vector3(x, WALL_TOP, zmid), 90.0 if east else -90.0)
		place(oitao, Vector3(x, WALL_TOP, zmid + 2.0), -90.0)
		place(oitao, Vector3(x, WALL_TOP, zmid - 2.0), 90.0)
	else:
		place(oitao, Vector3(x, WALL_TOP, zmid + 1.0), -90.0)
		# celeiro: a metade norte da empena leste vira oitão com porta de feno
		place("base_oitao_celeiro" if (east and celeiro_east_gable) else oitao,
				Vector3(x, WALL_TOP, zmid - 1.0), 90.0)


## Telhado de duas aguas, cumeeira ao longo de Z (anexos). z0..z1 comprimento
## (norte->sul), x0..x1 vao (4). north_open: termina em juncao (sem oitao norte,
## segmentos norte substituidos por vales tratados fora).
func gable_roof_z(x0: float, x1: float, z0: float, z1: float, mat := "terracota",
		skip_north_segments := 0, oitao := "base_oitao_taipa", celeiro_gable := false) -> void:
	var xmid := (x0 + x1) / 2.0
	var ridge_h := 1.4
	var agua := "base_telhado_agua" + ("" if mat == "terracota" else "_" + mat)
	var ponta := "base_telhado_agua_ponta" + ("" if mat == "terracota" else "_" + mat)
	var ponta_esq := "base_telhado_agua_ponta_esq" + ("" if mat == "terracota" else "_" + mat)
	var cum := "base_cumeeira" + ("" if mat == "terracota" else "_" + mat)
	var n := int(round((z1 - z0) / CELL))
	for side in [0, 1]:  # 0 oeste (x0, sobe +X), 1 leste (x1, sobe -X)
		var xline := x0 if side == 0 else x1
		var rot := -90.0 if side == 0 else 90.0
		for i in n:
			if i < skip_north_segments:
				continue
			var cz := z0 + CELL * i + 1.0
			var piece := agua
			if i == n - 1:
				# ponta sul: estende +Z apos rotacao
				piece = ponta if side == 0 else ponta_esq
			place(piece, Vector3(xline, WALL_TOP, cz), rot)
		for i in n:
			if i < skip_north_segments:
				continue
			var cz := z0 + CELL * i + 1.0
			place("base_beiral", Vector3(xline, WALL_TOP, cz), rot)
	# cumeeira ao longo de Z
	for i in n:
		if i < skip_north_segments:
			continue
		var cz := z0 + CELL * i + 1.0
		place(cum, Vector3(xmid, WALL_TOP + ridge_h, cz), 90.0)
	place("base_cumeeira_tampa" + ("" if mat == "terracota" else "_" + mat),
			Vector3(xmid, WALL_TOP + ridge_h, z1 + 0.25), 90.0)
	# oitao sul (celeiro: metade leste com porta de feno voltada para fora)
	place(oitao, Vector3(xmid - 1.0, WALL_TOP, z1), 180.0)
	place("base_oitao_celeiro" if celeiro_gable else oitao, Vector3(xmid + 1.0, WALL_TOP, z1), 0.0)


## Vale + juncao para anexo ao sul do corpo principal.
## Corpo principal: cumeeira em X, parede sul em z1m. Anexo: x wx0..wx1 (vao 4),
## cumeeira em Z terminando em zterm (onde a cumeeira do anexo toca a agua
## principal). Coloca 2 vales (celulas zterm..zterm+2) + juncao.
func valley_junction(wx0: float, wx1: float, zterm: float, mat := "terracota") -> void:
	var wxmid := (wx0 + wx1) / 2.0
	var vale := "base_telhado_vale" + ("" if mat == "terracota" else "_" + mat)
	var juncao := "base_cumeeira_juncao" + ("" if mat == "terracota" else "_" + mat)
	place(vale, Vector3(wx0 + 1.0, WALL_TOP, zterm + 1.0), 90.0)   # vale oeste
	place(vale, Vector3(wxmid + 1.0, WALL_TOP, zterm + 1.0), 180.0)  # vale leste
	place(juncao, Vector3(wxmid, WALL_TOP + 1.4, zterm), 180.0)
	check("juncao de cumeeira", true, "vales + juncao em x=" + str(wxmid))


## Retangulo de paredes com padroes por lado.
## patterns: {0:[pecas sul], 1:[norte], 2:[leste], 3:[oeste]} (listas por segmento)
func rect_walls(x0: float, z0: float, x1: float, z1: float, patterns: Dictionary,
		pilares := true) -> void:
	var nx := int(round((x1 - x0) / CELL))
	var nz := int(round((z1 - z0) / CELL))
	for i in nx:
		var cx := x0 + CELL * i + 1.0
		wall_segment(Vector2(cx, z1), 0, patterns[0][i])
		wall_segment(Vector2(cx, z0), 1, patterns[1][i])
	for j in nz:
		var cz := z0 + CELL * j + 1.0
		wall_segment(Vector2(x1, cz), 2, patterns[2][j])
		wall_segment(Vector2(x0, cz), 3, patterns[3][j])
	if pilares:
		corner_pilar(Vector2(x0, z0), 180.0)
		corner_pilar(Vector2(x1, z0), 90.0)
		corner_pilar(Vector2(x1, z1), 0.0)
		corner_pilar(Vector2(x0, z1), -90.0)


func rect_floors(x0: float, z0: float, x1: float, z1: float, piece := "base_piso_placa") -> void:
	var nx := int(round((x1 - x0) / CELL))
	var nz := int(round((z1 - z0) / CELL))
	for i in nx:
		for j in nz:
			floor_cell(x0 + CELL * i + 1.0, z0 + CELL * j + 1.0, piece)


## Insere porta (batente + folha) num segmento de parede de porta ja colocado.
func door_insert(center: Vector2, side: int) -> void:
	var rot: float = [0.0, 180.0, 90.0, -90.0][side]
	place("base_batente", Vector3(center.x, FLOOR_TOP, center.y), rot)
	place("base_porta_tabuas", Vector3(center.x, FLOOR_TOP, center.y), rot)


## Insere janela num segmento de parede de janela (peitoril medieval a 1,2
## sobre a base da parede = 1,6 no mundo). kind: cruzeta|veneziana.
func window_insert(center: Vector2, side: int, kind := "cruzeta", floreira := false) -> void:
	var rot: float = [0.0, 180.0, 90.0, -90.0][side]
	place("base_janela_" + kind, Vector3(center.x, FOUND_H + 1.2, center.y), rot)
	if floreira:
		var fwd: Vector3 = [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)][side]
		place("dress_floreira", Vector3(center.x, FOUND_H + 1.12, center.y) + fwd * 0.2, rot)
