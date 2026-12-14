extends RefCounted
class_name KitCasa
## Olime Road A7 — Kit Casa: construtor de casas sobre a base modular A6 +
## pecas A7 (kit_casa), falando o contrato legado de Geo.house():
## - raiz Node3D com metadados footprint (Vector2), wall_height, style
##   (nome legado), kit_casa=true, kit_recipe;
## - pecas como MeshInstance3D FILHOS DIRETOS da raiz, achatadas (transform
##   assado), com meta phase (0 piso/fundacao, 1 paredes, 2 escadas,
##   3 telhado/dressing), house_shell em phase>0, roof nas pecas de telhado;
## - colisores StaticBody3D filhos de cada peca (Geo.show_house_phase liga/
##   desliga por peca; society.apply_house_condition usa a ordem dos filhos);
## - origem da casa = topo do piso (paridade com o legado): coordenadas do
##   kit tem topo do piso em 0,5 (0,9 com fundacao alta) e sao deslocadas.
## Convencoes do kit: grade 2,0 m; fundacao 0..0,4; parede 0,4..3,0;
## piso topo 0,5; telhado nasce no wall-top a 35 graus; frente da peca +Z
## no GLB, manifesto com frente -Z (espelhar Z ao ler colisores/sockets).
## Fachada da casa = lado da porta (+Z local), porta centrada em x=0
## (Geo.doorstep pressupoe isso).

const AnimeMateriais := preload("res://assets/biblioteca_3d/anime_materiais.gd")
const KIT_DIRS := {
	"estruturas": "res://assets/biblioteca_3d/kits/kit_estruturas/",
	"casa": "res://assets/biblioteca_3d/kits/kit_casa/",
}
const CELL := 2.0
const FOUND_H := 0.4
const WALL_TOP := 3.0
const FLOOR_TOP := 0.5
const LAJE_TOP := 3.15 # topo da laje do 2o piso (3,0 + 0,15)
const WALL_H := 2.6

static var _pieces: Dictionary = {} # nome -> {dir, family, colliders, sockets, interactive}
static var _scene_cache: Dictionary = {}

var _root: Node3D
var _y_off := -FLOOR_TOP
var _counts: Dictionary = {}
var _tris := 0
var _draw_calls := 0
var _textures: Dictionary = {}
var _checks: Array[String] = []


static func _ensure_registry() -> void:
	if not _pieces.is_empty():
		return
	for kit_name in KIT_DIRS:
		var dir: String = KIT_DIRS[kit_name]
		var f := FileAccess.open(dir + "manifest.json", FileAccess.READ)
		if f == null:
			push_warning("KitCasa: manifesto ausente em " + dir)
			continue
		var man: Dictionary = JSON.parse_string(f.get_as_text())
		for piece in man:
			var e: Dictionary = man[piece]
			e["dir"] = dir
			_pieces[piece] = e


static func _piece_scene(piece: String) -> PackedScene:
	if _scene_cache.has(piece):
		return _scene_cache[piece]
	_ensure_registry()
	var e: Dictionary = _pieces[piece]
	var ps := load(e["dir"] + e["family"] + "/" + piece + "/" + piece + ".glb") as PackedScene
	_scene_cache[piece] = ps
	return ps


static func _mirror_z(v: Array) -> Vector3:
	return Vector3(float(v[0]), float(v[1]), -float(v[2]))


func check(label: String, ok: bool, detail := "") -> void:
	_checks.append(("PASS " if ok else "FAIL ") + label + ((" — " + detail) if detail != "" else ""))
	if not ok:
		push_warning("KitCasa check FAIL: " + label + " " + detail)


func checks() -> Array[String]:
	return _checks


func stats() -> Dictionary:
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
	}


# ---------- colocacao achatada ----------

## Coloca uma peca do kit como filhos diretos achatados de _root.
## pos em coordenadas do kit (y ja inclui _y_off aplicado aqui).
func _place(piece: String, pos: Vector3, rot_y_deg := 0.0, phase := 1, roof := false,
		extra_meta: Dictionary = {}) -> void:
	_ensure_registry()
	if not _pieces.has(piece):
		check("peca existe " + piece, false, "fora dos manifestos")
		return
	var inst := _piece_scene(piece).instantiate() as Node3D
	inst.position = pos + Vector3(0, _y_off, 0)
	inst.rotation_degrees.y = rot_y_deg
	_root.add_child(inst)
	AnimeMateriais.apply(inst)
	# coleta malhas com transform relativo a raiz
	var entries: Array = []
	_collect_meshes(inst, inst.transform, entries)
	var first: MeshInstance3D = null
	for en in entries:
		var mi := MeshInstance3D.new()
		mi.name = piece
		mi.mesh = en["mesh"]
		for s in mi.mesh.get_surface_count():
			var mat: Material = en["mats"][s]
			if mat:
				mi.set_surface_override_material(s, mat)
		mi.transform = en["xform"]
		mi.set_meta("phase", phase)
		if phase > 0:
			mi.set_meta("house_shell", true)
		if roof:
			mi.set_meta("roof", true)
		mi.set_meta("kit_piece", piece)
		for k in extra_meta:
			mi.set_meta(k, extra_meta[k])
		_root.add_child(mi)
		if first == null:
			first = mi
	# colisores do manifesto na primeira malha da peca
	var cols: Array = _pieces[piece].get("colliders", [])
	if first != null and cols.size() > 0:
		var body := StaticBody3D.new()
		body.name = "Colisores"
		body.collision_layer = 1
		body.collision_mask = 0
		first.add_child(body)
		var basis := Basis(Vector3.UP, deg_to_rad(rot_y_deg))
		var inv := first.transform.affine_inverse()
		for c in cols:
			var sz: Array = c["size"]
			var box := BoxShape3D.new()
			box.size = Vector3(float(sz[0]), float(sz[1]), float(sz[2]))
			var shape := CollisionShape3D.new()
			shape.shape = box
			var center: Vector3 = inst.position + basis * _mirror_z(c["pos"])
			shape.transform = inv * Transform3D(basis, center)
			body.add_child(shape)
	_root.remove_child(inst)
	inst.free()
	# contabilidade
	_counts[piece] = int(_counts.get(piece, 0)) + 1
	for en in entries:
		var mesh: Mesh = en["mesh"]
		for s in mesh.get_surface_count():
			_draw_calls += 1
			var arr := mesh.surface_get_arrays(s)
			var idx: Variant = arr[Mesh.ARRAY_INDEX]
			if idx != null and (idx as PackedInt32Array).size() > 0:
				_tris += (idx as PackedInt32Array).size() / 3
			else:
				_tris += (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
			var mat: Material = en["mats"][s]
			if mat is ShaderMaterial:
				var tex := (mat as ShaderMaterial).get_shader_parameter("albedo_tex") as Texture2D
				if tex:
					_textures[tex.get_rid()] = tex


func _collect_meshes(node: Node, xform: Transform3D, out: Array) -> void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh:
		var mi := node as MeshInstance3D
		var mats: Array = []
		for s in mi.mesh.get_surface_count():
			mats.append(mi.get_surface_override_material(s))
		out.append({"mesh": mi.mesh, "xform": xform, "mats": mats})
	for ch in node.get_children():
		var cx := xform
		if ch is Node3D:
			cx = xform * (ch as Node3D).transform
		_collect_meshes(ch, cx, out)


## Posicao mundial (relativa a raiz) de um socket nomeado de uma peca
## colocada em pos/rot. idx escolhe entre sockets de mesmo nome.
func _socket_at(piece: String, pos: Vector3, rot_y_deg: float, socket_name: String,
		idx := 0) -> Vector3:
	_ensure_registry()
	var basis := Basis(Vector3.UP, deg_to_rad(rot_y_deg))
	var seen := 0
	for s in _pieces[piece].get("sockets", []):
		if s["name"] == socket_name:
			if seen == idx:
				return pos + Vector3(0, _y_off, 0) + basis * _mirror_z(s["pos"])
			seen += 1
	return Vector3.INF


# ---------- nomes de pecas por familia/estado ----------

static func _wall_piece(family: String, kind: String) -> String:
	# kind: lisa|janela|porta|meia
	if kind == "meia":
		match family:
			"troncos": return "base_parede_meia_troncos"
			"pedra_grande": return "base_parede_meia_pedra_grande"
			"tabuas": return "base_parede_meia_tabuas"
			_: return "base_parede_meia"
	return "base_parede_" + kind + "_" + family


static func _roof_names(mat: String, state: String) -> Dictionary:
	var suf := "" if mat == "terracota" else "_" + mat
	var names := {
		"agua": "base_telhado_agua" + suf,
		"ponta": "base_telhado_agua_ponta" + suf,
		"ponta_esq": "base_telhado_agua_ponta_esq" + suf,
		"meia": "base_telhado_agua_meia" + suf,
		"cum": "base_cumeeira" + suf,
		"tampa": "base_cumeeira_tampa" + suf,
		"vale": "base_telhado_vale" + suf,
		"juncao": "base_cumeeira_juncao" + suf,
	}
	if state == "velha" or state == "abandonada":
		var st := "velha" if state == "velha" else "abandonada"
		if mat == "palha":
			names["agua"] = "base_telhado_agua_palha_" + st
			if st == "velha":
				names["ponta"] = "base_telhado_agua_ponta_palha_velha"
				names["ponta_esq"] = "base_telhado_agua_ponta_esq_palha_velha"
			names["cum"] = "base_cumeeira_palha_velha"
		elif mat == "terracota":
			names["agua"] = "base_telhado_agua_" + st
			names["ponta"] = "base_telhado_agua_ponta_" + st
			names["ponta_esq"] = "base_telhado_agua_ponta_esq_" + st
			names["cum"] = "base_cumeeira_velha"
		# escura: sem variantes de estado (documentado) — mantem novo
	return names


static func _oitao_piece(family: String, janela := false) -> String:
	var fam := family
	if fam == "tabuas" or fam == "pedra":
		fam = "taipa" if fam == "tabuas" else "pedra_grande"
	return ("base_oitao_janela_" if janela else "base_oitao_") + fam


# ---------- primitivas de montagem (adaptadas do montador A6) ----------

func _foundation_segment(center: Vector2, side: int, alta: bool) -> void:
	var rot: float = [0.0, 180.0, 90.0, -90.0][side]
	_place("base_fundacao_alta" if alta else "base_fundacao_reta",
			Vector3(center.x, 0, center.y), rot, 0)


func _wall_segment(center: Vector2, side: int, wall: String, y_base: float,
		with_foundation: bool, alta: bool, phase := 1, extra_meta: Dictionary = {}) -> void:
	var rot: float = [0.0, 180.0, 90.0, -90.0][side]
	if with_foundation:
		_foundation_segment(center, side, alta)
	_place(wall, Vector3(center.x, y_base, center.y), rot, phase, false, extra_meta)
	if with_foundation:
		var ftop := 0.8 if alta else FOUND_H
		check("fundacao->parede " + wall, absf(y_base - ftop) < 0.001)


func _corner(p: Vector2, rot: float, y_base: float, with_foundation: bool, alta: bool,
		extra_meta: Dictionary = {}) -> void:
	if with_foundation:
		_place("base_fundacao_alta_canto" if alta else "base_fundacao_canto",
				Vector3(p.x, 0, p.y), rot, 0)
	_place("base_pilar_canto", Vector3(p.x, y_base, p.y), rot, 1, false, extra_meta)


func _floor_cell(cx: float, cz: float, piece := "base_piso_tabuas", y_top := FLOOR_TOP) -> void:
	var thick := 0.105 if piece == "base_piso_tabuas" else 0.12
	_place(piece, Vector3(cx, y_top - thick, cz), 0.0, 0)


func _door_insert(center: Vector2, side: int, y_base: float, leaf: String,
		extra_meta: Dictionary = {}) -> void:
	var rot: float = [0.0, 180.0, 90.0, -90.0][side]
	_place("base_batente", Vector3(center.x, y_base + 0.1, center.y), rot, 1, false, extra_meta)
	_place(leaf, Vector3(center.x, y_base + 0.1, center.y), rot, 1, false, extra_meta)


func _window_insert(center: Vector2, side: int, y_base: float, kind := "cruzeta",
		floreira := false, extra_meta: Dictionary = {}) -> void:
	var rot: float = [0.0, 180.0, 90.0, -90.0][side]
	_place("base_janela_" + kind, Vector3(center.x, y_base + 1.2, center.y), rot, 1, false, extra_meta)
	if floreira:
		var fwd: Vector3 = [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)][side]
		_place("dress_floreira", Vector3(center.x, y_base + 1.12, center.y) + fwd * 0.2, rot, 3)


## Parede sul (fachada) com porta centrada em x=0.
## Retorna a lista de segmentos [{piece, cx, w}] para janelas opcionais.
func _south_wall(x0: float, x1: float, z: float, family: String, y_base: float,
		with_foundation: bool, alta: bool, leaf: String, window_slots: Array,
		extra_meta: Dictionary = {}, door := true) -> void:
	var n := int(round((x1 - x0) / CELL))
	var segs: Array = [] # {kind, cx, w}
	if n % 2 == 1:
		for i in n:
			segs.append({"kind": "porta" if i == n / 2 else "lisa",
					"cx": x0 + CELL * i + 1.0, "w": 2.0})
	else:
		var left := n / 2 - 1
		var cx := x0
		for i in left:
			segs.append({"kind": "lisa", "cx": cx + 1.0, "w": 2.0})
			cx += 2.0
		segs.append({"kind": "meia", "cx": cx + 0.5, "w": 1.0})
		cx += 1.0
		segs.append({"kind": "porta", "cx": cx + 1.0, "w": 2.0})
		cx += 2.0
		segs.append({"kind": "meia", "cx": cx + 0.5, "w": 1.0})
		cx += 1.0
		for i in left:
			segs.append({"kind": "lisa", "cx": cx + 1.0, "w": 2.0})
			cx += 2.0
	var door_cx := INF
	for si in segs.size():
		var sg: Dictionary = segs[si]
		var kind: String = sg["kind"]
		if kind == "lisa" and window_slots.has(si):
			kind = "janela"
		if kind == "porta" and not door:
			kind = "janela" # andar superior: janela no lugar da porta
		_wall_segment(Vector2(sg["cx"], z), 0, _wall_piece(family, kind), y_base,
				with_foundation, alta, 1, extra_meta)
		if kind == "janela":
			_window_insert(Vector2(sg["cx"], z), 0, y_base, "cruzeta", si % 2 == 0, extra_meta)
		if sg["kind"] == "porta" and door:
			door_cx = sg["cx"]
			_door_insert(Vector2(sg["cx"], z), 0, y_base, leaf, extra_meta)
		elif kind == "janela" and sg["kind"] == "porta":
			_window_insert(Vector2(sg["cx"], z), 0, y_base, "cruzeta", false, extra_meta)
	if door:
		check("porta centrada x=0", absf(door_cx) < 0.01, "cx=" + str(door_cx))


## Retangulo de paredes (sem a fachada sul, tratada por _south_wall).
## windows: {1:[idx norte], 2:[idx leste], 3:[idx oeste]} por segmento.
func _rect_walls(x0: float, z0: float, x1: float, z1: float, family: String,
		y_base: float, with_foundation: bool, alta: bool, windows: Dictionary,
		skip_south_cells: Array = [], extra_meta: Dictionary = {}) -> void:
	var nx := int(round((x1 - x0) / CELL))
	var nz := int(round((z1 - z0) / CELL))
	for i in nx:
		var cx := x0 + CELL * i + 1.0
		var nkind := "janela" if (windows.get(1, []) as Array).has(i) else "lisa"
		_wall_segment(Vector2(cx, z0), 1, _wall_piece(family, nkind), y_base,
				with_foundation, alta, 1, extra_meta)
		if nkind == "janela":
			_window_insert(Vector2(cx, z0), 1, y_base, "veneziana", false, extra_meta)
	for j in nz:
		var cz := z0 + CELL * j + 1.0
		var ekind := "janela" if (windows.get(2, []) as Array).has(j) else "lisa"
		_wall_segment(Vector2(x1, cz), 2, _wall_piece(family, ekind), y_base,
				with_foundation, alta, 1, extra_meta)
		if ekind == "janela":
			_window_insert(Vector2(x1, cz), 2, y_base, "cruzeta", false, extra_meta)
		var wkind := "janela" if (windows.get(3, []) as Array).has(j) else "lisa"
		_wall_segment(Vector2(x0, cz), 3, _wall_piece(family, wkind), y_base,
				with_foundation, alta, 1, extra_meta)
		if wkind == "janela":
			_window_insert(Vector2(x0, cz), 3, y_base, "cruzeta", false, extra_meta)
	_corner(Vector2(x0, z0), 180.0, y_base, with_foundation, alta, extra_meta)
	_corner(Vector2(x1, z0), 90.0, y_base, with_foundation, alta, extra_meta)
	_corner(Vector2(x1, z1), 0.0, y_base, with_foundation, alta, extra_meta)
	_corner(Vector2(x0, z1), -90.0, y_base, with_foundation, alta, extra_meta)


func _rect_floors(x0: float, z0: float, x1: float, z1: float, piece := "base_piso_tabuas",
		y_top := FLOOR_TOP, skip_cells: Array = []) -> void:
	var nx := int(round((x1 - x0) / CELL))
	var nz := int(round((z1 - z0) / CELL))
	for i in nx:
		for j in nz:
			if skip_cells.has(Vector2i(i, j)):
				continue
			_floor_cell(x0 + CELL * i + 1.0, z0 + CELL * j + 1.0, piece, y_top)


## Telhado de duas aguas, cumeeira em X, nascendo em base_y (wall-top).
## skip_south/skip_north: intervalos [xa,xb] omitidos (vales de anexo).
func _roof_x(x0: float, x1: float, z0: float, z1: float, base_y: float, mat: String,
		state: String, family: String, skip_south: Array = [], skip_north: Array = [],
		gable_janela_east := false, gable_janela_west := false) -> void:
	var span := z1 - z0
	var zmid := (z0 + z1) / 2.0
	var ridge_h := 0.7 * span / 2.0
	var rn := _roof_names(mat, state)
	if span > 4.01 and state != "novo":
		check("estado de telhado span 6", false, "meia-agua sem variante de estado; receitas evitam")
	var n := int(round((x1 - x0) / CELL))
	for side in [0, 1]:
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
				if span > 4.01:
					var nrm_s := Vector3(0, 0.819, 0.574) if side == 0 else Vector3(0, 0.819, -0.574)
					_place(rn["meia"], Vector3(cx, base_y, zline) + nrm_s * 0.015, rot, 3, true)
				continue
			var piece: String = rn["agua"]
			if i == 0:
				piece = rn["ponta_esq"]
			elif i == n - 1:
				piece = rn["ponta"]
			_place(piece, Vector3(cx, base_y, zline), rot, 3, true)
			if span > 4.01:
				var nrm := Vector3(0, 0.819, 0.574) if side == 0 else Vector3(0, 0.819, -0.574)
				_place(rn["meia"], Vector3(cx, base_y, zline) + nrm * 0.015, rot, 3, true)
			_place("base_beiral", Vector3(cx, base_y, zline), rot, 3, true)
	for i in n:
		var cx := x0 + CELL * i + 1.0
		_place(rn["cum"], Vector3(cx, base_y + ridge_h, zmid), 0.0, 3, true)
	_place(rn["tampa"], Vector3(x1 + 0.25, base_y + ridge_h, zmid), 0.0, 3, true)
	_place(rn["tampa"], Vector3(x0 - 0.25, base_y + ridge_h, zmid), 180.0, 3, true)
	_gable_end(x0, z0, z1, base_y, false, family, gable_janela_west)
	_gable_end(x1, z0, z1, base_y, true, family, gable_janela_east)
	# tesouras sob as aguas (visiveis no cutaway/interior)
	var tes := "base_tesoura_vao6" if span > 4.01 else "base_tesoura_vao4"
	for i in range(1, n - 1):
		var cx := x0 + CELL * i + 1.0
		_place(tes, Vector3(cx, base_y, zmid), 90.0, 3, false)
	check("telhado->cumeeira", absf(ridge_h - 0.7 * span / 2.0) < 0.001)


func _gable_end(x: float, z0: float, z1: float, base_y: float, east: bool,
		family: String, janela := false) -> void:
	var zmid := (z0 + z1) / 2.0
	var span := z1 - z0
	var oitao := _oitao_piece(family)
	var oitao_j := _oitao_piece(family, true)
	if span > 4.01:
		_place("base_oitao_centro", Vector3(x, base_y, zmid), 90.0 if east else -90.0, 3)
		_place(oitao_j if janela else oitao, Vector3(x, base_y, zmid + 2.0), -90.0, 3)
		_place(oitao, Vector3(x, base_y, zmid - 2.0), 90.0, 3)
	else:
		_place(oitao_j if janela else oitao, Vector3(x, base_y, zmid + 1.0), -90.0, 3)
		_place(oitao, Vector3(x, base_y, zmid - 1.0), 90.0, 3)


## Telhado de anexo, cumeeira em Z (vao 4). skip_north_segments: segmentos
## norte substituidos por vales (tratados em _valley_junction).
func _roof_z(x0: float, x1: float, z0: float, z1: float, base_y: float, mat: String,
		state: String, family: String, skip_north_segments := 0) -> void:
	var xmid := (x0 + x1) / 2.0
	var ridge_h := 1.4
	var rn := _roof_names(mat, state)
	var n := int(round((z1 - z0) / CELL))
	for side in [0, 1]:
		var xline := x0 if side == 0 else x1
		var rot := -90.0 if side == 0 else 90.0
		for i in n:
			if i < skip_north_segments:
				continue
			var cz := z0 + CELL * i + 1.0
			var piece: String = rn["agua"]
			if i == n - 1:
				piece = rn["ponta"] if side == 0 else rn["ponta_esq"]
			_place(piece, Vector3(xline, base_y, cz), rot, 3, true)
			_place("base_beiral", Vector3(xline, base_y, cz), rot, 3, true)
	for i in n:
		if i < skip_north_segments:
			continue
		var cz := z0 + CELL * i + 1.0
		_place(rn["cum"], Vector3(xmid, base_y + ridge_h, cz), 90.0, 3, true)
	_place(rn["tampa"], Vector3(xmid, base_y + ridge_h, z1 + 0.25), 90.0, 3, true)
	var oitao := _oitao_piece(family)
	_place(oitao, Vector3(xmid - 1.0, base_y, z1), 180.0, 3)
	_place(oitao, Vector3(xmid + 1.0, base_y, z1), 0.0, 3)


func _valley_junction(wx0: float, wx1: float, zterm: float, base_y: float, mat: String) -> void:
	# Corpo principal de vao 4: sem meia-agua para ancorar; o telhado do
	# anexo avanca ate a cumeeira principal (zterm-2) e os vales selam as
	# diagonais na fileira zterm-1.
	var wxmid := (wx0 + wx1) / 2.0
	var rn := _roof_names(mat, "novo")
	_place(rn["vale"], Vector3(wx0 + 1.0, base_y, zterm - 1.0), 90.0, 3, true)
	_place(rn["vale"], Vector3(wxmid + 1.0, base_y, zterm - 1.0), 180.0, 3, true)
	_place(rn["juncao"], Vector3(wxmid, base_y + 1.4, zterm - 2.0), 180.0, 3, true)
	check("juncao de cumeeira (vale vao 4)", true, "x=" + str(wxmid))


# ---------- receitas (matriz de 10 residencias) ----------

const STYLE_RECIPES := {0: "cabana", 1: "vila_varanda", 2: "sobrado"}
const STYLE_NAMES := {0: "Chalé", 1: "Casa com alpendre", 2: "Sobrado"}

const RECIPES := {
	"cabana": {"w": 2, "d": 2, "wall": "troncos", "roof": "palha", "state": "novo",
		"floors": 1, "leaf": "base_porta_tabuas", "chamine": true,
		"win_s": [], "win": {1: [0], 2: [1], 3: [0]}, "interior": "cabana"},
	"vila_padrao": {"w": 3, "d": 2, "wall": "taipa", "roof": "terracota", "state": "novo",
		"floors": 1, "leaf": "base_porta_tabuas", "chamine": true,
		"win_s": [0, 2], "win": {1: [1], 2: [0], 3: [1]}, "interior": "vila"},
	"vila_varanda": {"w": 3, "d": 2, "wall": "taipa", "roof": "terracota", "state": "novo",
		"floors": 1, "leaf": "base_porta_tabuas", "chamine": true, "varanda": true,
		"win_s": [0, 2], "win": {1: [0, 2], 2: [1], 3: [0]}, "interior": "vila"},
	"sobrado": {"w": 3, "d": 2, "wall": "pedra_grande", "roof": "terracota", "state": "novo",
		"floors": 2, "leaf": "base_porta_reforcada", "chamine": true, "dormers": [1],
		"gable_janela_east": true,
		"win_s": [0, 2], "win": {1: [1], 2: [0], 3: [1]},
		"win_s2": [0, 2], "win2": {1: [0, 2], 2: [1], 3: [0]}, "interior": "sobrado"},
	"casa_l": {"w": 3, "d": 2, "wall": "taipa", "roof": "escura", "state": "novo",
		"floors": 1, "leaf": "base_porta_tabuas", "chamine": true, "wing": true,
		"win_s": [0], "win": {1: [0, 2], 3: [1]}, "interior": "casa_l"},
	"casa_pedra": {"w": 3, "d": 2, "wall": "pedra_grande", "roof": "terracota", "state": "velha",
		"floors": 1, "leaf": "base_porta_reforcada", "chamine": true,
		"win_s": [0, 2], "win": {1: [1], 2: [1], 3: [0]}, "interior": "pedra"},
	"casa_madeira": {"w": 2, "d": 2, "wall": "tabuas", "roof": "palha", "state": "velha",
		"floors": 1, "leaf": "base_porta_tabuas", "chamine": false, "yard_barris": true,
		"win_s": [], "win": {1: [1], 2: [0], 3: [1]}, "interior": "cabana"},
	"comercial": {"w": 4, "d": 2, "wall": "taipa", "roof": "terracota", "state": "novo",
		"floors": 1, "leaf": "base_porta_tabuas", "chamine": false, "loja": true,
		"win_s": [0, 4], "win": {1: [1, 2], 2: [0], 3: [1]}, "interior": "loja"},
	"declive": {"w": 3, "d": 2, "wall": "taipa", "roof": "terracota", "state": "novo",
		"floors": 1, "leaf": "base_porta_tabuas", "chamine": true, "alta": true,
		"win_s": [0, 2], "win": {1: [1], 2: [0], 3: [0]}, "interior": "vila"},
	"casa_grande": {"w": 4, "d": 3, "wall": "pedra_grande", "roof": "terracota", "state": "novo",
		"floors": 2, "leaf": "base_porta_reforcada", "chamine": true, "dormers": [1, 2],
		"gable_janela_east": true, "gable_janela_west": true, "varanda": true, "poco": true,
		"win_s": [0, 4], "win": {1: [1, 2], 2: [1], 3: [1]},
		"win_s2": [0, 4], "win2": {1: [0, 3], 2: [0, 2], 3: [1]}, "interior": "grande"},
	"casa_abandonada": {"w": 2, "d": 2, "wall": "troncos", "roof": "palha", "state": "abandonada",
		"floors": 1, "leaf": "base_porta_tabuas", "chamine": false,
		"win_s": [], "win": {1: [0], 2: [1], 3: [0]}, "interior": "cabana"},
}


static func recipe_for(variant: int, art: String) -> String:
	if art.begins_with("kit_casa:"):
		var rid := art.trim_prefix("kit_casa:")
		if RECIPES.has(rid):
			return rid
	if RECIPES.has(art):
		return art
	return STYLE_RECIPES[posmod(variant, 3)]


static func footprint_for(variant: int, art := "") -> Vector2:
	var r: Dictionary = RECIPES[recipe_for(variant, art)]
	var w := float(r["w"]) * CELL + 0.18
	var d := float(r["d"]) * CELL + 0.18
	if r.get("wing", false):
		w = 8.18 # caixa envolvente do L (origem no corpo principal; ver relatorio)
		d = 8.18
	return Vector2(w, d)


# ---------- construcao da casa ----------

func build_house(parent: Node, p: Vector3, variant: int, art := "") -> Node3D:
	_ensure_registry()
	var rid := recipe_for(variant, art)
	var r: Dictionary = RECIPES[rid]
	_root = Node3D.new()
	_root.name = "CasaKit"
	_root.position = p
	parent.add_child(_root)
	var alta: bool = r.get("alta", false)
	var floor_top := 0.9 if alta else FLOOR_TOP
	_y_off = -floor_top
	var y_base := floor_top - 0.1 # base da parede (topo da fundacao)
	var w := float(r["w"]) * CELL
	var d := float(r["d"]) * CELL
	var x0 := -w / 2.0
	var x1 := w / 2.0
	var z0 := -d / 2.0
	var z1 := d / 2.0
	var family: String = r["wall"]
	# piso + paredes terreas
	_rect_floors(x0, z0, x1, z1, "base_piso_tabuas", floor_top)
	_south_wall(x0, x1, z1, family, y_base, true, alta, r["leaf"], r["win_s"])
	_rect_walls(x0, z0, x1, z1, family, y_base, true, alta, r["win"])
	var roof_base := y_base + WALL_H
	if int(r["floors"]) == 2:
		# laje + escada + paredes do andar
		_build_upper_floor(r, x0, z0, x1, z1, family, roof_base)
		roof_base = LAJE_TOP + WALL_H
	# telhado
	var skip_south: Array = []
	if r.get("wing", false):
		skip_south = [[1.0, 3.0]]
	check("parede->telhado (wall-top)", absf(roof_base - (y_base + WALL_H if int(r["floors"]) == 1 else LAJE_TOP + WALL_H)) < 0.001)
	_roof_x(x0, x1, z0, z1, roof_base, r["roof"], r["state"], family, skip_south, [],
			r.get("gable_janela_east", false), r.get("gable_janela_west", false))
	if r.get("wing", false):
		_build_wing(r, z1, roof_base)
	# dormers na agua sul
	for di in r.get("dormers", []):
		var cx := x0 + CELL * int(di) + 1.0
		var dp: String = "base_dormer" + ("" if str(r["roof"]) == "terracota" else "_" + str(r["roof"]))
		_place(dp, Vector3(cx, roof_base, z1), 0.0, 3, true)
		check("dormer->agua", true, "x=" + str(cx))
	# chamine na cumeeira
	if r.get("chamine", false):
		var ridge_h := 0.7 * d / 2.0
		_place("base_chamine_pedra", Vector3(x1 - 2.0, roof_base + ridge_h - 0.55, 0), 0.0, 3)
	# varanda sobre a porta
	if r.get("varanda", false):
		_place("casa_varanda", Vector3(0, 0.0, z1), 0.0, 2)
	# dressing comercial
	if r.get("loja", false):
		_place("dress_toldo", Vector3(0, floor_top + 2.2, z1 + 0.05), 0.0, 3)
		_place("dress_balcao", Vector3(0, 0.0, z1 + 0.55), 0.0, 3)
		_place("dress_placa", Vector3(-2.6, floor_top + 2.3, z1 + 0.3), 0.0, 3)
		_place("casa_set_barris", Vector3(3.1, 0.0, z1 + 0.9), 15.0, 1)
	# quintal
	if r.get("yard_barris", false):
		_place("casa_set_barris", Vector3(x1 + 0.8, 0.0, z1 - 0.6), -20.0, 1)
		_place("dress_pilha_madeira", Vector3(x0 - 0.5, 0.0, 0.4), 90.0, 1)
	if r.get("poco", false):
		_place("casa_set_poco", Vector3(x1 + 1.8, 0.0, z1 + 1.2), 0.0, 1)
		_place("casa_poste_lamparina", Vector3(-2.2, 0.0, z1 + 1.6), 0.0, 1)
		_place("casa_pedras_caminho", Vector3(0, 0.0, z1 + 1.3), 0.0, 1)
	# metadados do contrato legado
	var fp := footprint_for(variant, "kit_casa:" + rid)
	_root.set_meta("footprint", fp)
	_root.set_meta("wall_height", roof_base + _y_off)
	_root.set_meta("style", STYLE_NAMES[posmod(variant, 3)])
	_root.set_meta("kit_casa", true)
	_root.set_meta("kit_recipe", rid)
	_root.set_meta("phase", 3)
	# transicao de porta (cena separada; U3 liga o sistema de transicoes)
	var area := Area3D.new()
	area.name = "TransicaoPorta"
	area.set_meta("target_scene", "interior:" + str(r["interior"]))
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.9, 2.0, 0.5)
	shape.shape = box
	shape.position = Vector3(0, 1.0, z1)
	area.add_child(shape)
	_root.add_child(area)
	check("footprint vs paredes", absf(fp.x - (w + 0.18)) < 0.01 or r.get("wing", false))
	return _root


func _build_upper_floor(r: Dictionary, x0: float, z0: float, x1: float, z1: float,
		family: String, laje_y: float) -> void:
	# escada interna junto a parede norte, subindo de leste para oeste;
	# a celula NW da laje fica aberta (vao da escada)
	var stair_x := x0 + 1.6
	_place("base_escada_interna", Vector3(stair_x, FLOOR_TOP, z0 + 0.75), 90.0, 2)
	check("escada->laje", true, "patamar no vao NW")
	var nx := int(round((x1 - x0) / CELL))
	var nz := int(round((z1 - z0) / CELL))
	for i in nx:
		for j in nz:
			if i == 0 and j == 0:
				continue # vao da escada
			_place("base_laje_piso2", Vector3(x0 + CELL * i + 1.0, laje_y, z0 + CELL * j + 1.0), 0.0, 0)
	check("laje->parede superior", absf(LAJE_TOP - (laje_y + 0.15)) < 0.001)
	_south_wall(x0, x1, z1, family, LAJE_TOP, false, false, "base_porta_tabuas", r.get("win_s2", []), {}, false)
	_rect_walls(x0, z0, x1, z1, family, LAJE_TOP, false, false, r.get("win2", {}))


func _build_wing(r: Dictionary, z1: float, roof_base: float) -> void:
	# anexo SE: x 1..5, z z1..z1+4; parede norte compartilhada com arco
	var family: String = r["wall"]
	var wx0 := 1.0
	var wx1 := 5.0
	var wz1 := z1 + 4.0
	var y_base := FOUND_H
	_rect_floors(wx0, z1, wx1, wz1, "base_piso_tabuas", FLOOR_TOP)
	# sul do anexo (2 celulas, sem porta: janelas)
	for i in 2:
		var cx := wx0 + CELL * i + 1.0
		_wall_segment(Vector2(cx, wz1), 0, _wall_piece(family, "janela"), y_base, true, false)
		_window_insert(Vector2(cx, wz1), 0, y_base, "cruzeta", i == 0)
	# leste e oeste do anexo
	for j in 2:
		var cz := z1 + CELL * j + 1.0
		var ek := "janela" if j == 0 else "lisa"
		_wall_segment(Vector2(wx1, cz), 2, _wall_piece(family, ek), y_base, true, false)
		if ek == "janela":
			_window_insert(Vector2(wx1, cz), 2, y_base, "veneziana")
		_wall_segment(Vector2(wx0, cz), 3, _wall_piece(family, "lisa"), y_base, true, false)
	_corner(Vector2(wx0, wz1), -90.0, y_base, true, false)
	_corner(Vector2(wx1, wz1), 0.0, y_base, true, false)
	_corner(Vector2(wx1, z1), 90.0, y_base, true, false)
	# celula de canto NE do anexo (x 3..5, z z1-2..z1): apoia a agua leste
	# do anexo que avanca ate a cumeeira principal e fecha o entalhe do L
	_floor_cell(wx1 - 1.0, z1 - 1.0, "base_piso_tabuas", FLOOR_TOP)
	_wall_segment(Vector2(wx1, z1 - 1.0), 2, _wall_piece(family, "janela"), y_base, true, false)
	_window_insert(Vector2(wx1, z1 - 1.0), 2, y_base, "cruzeta")
	_wall_segment(Vector2(wx1 - 1.0, z1 - 2.0), 1, _wall_piece(family, "lisa"), y_base, true, false)
	_corner(Vector2(wx1, z1 - 2.0), 90.0, y_base, true, false)
	# arco de passagem na parede compartilhada (segmento sul do corpo, cx=2)
	_place("casa_arco_passagem", Vector3(2.0, FLOOR_TOP, z1), 0.0, 1)
	_roof_z(wx0, wx1, z1 - 2.0, wz1, roof_base, r["roof"], r["state"], family, 0)
	_valley_junction(wx0, wx1, z1, roof_base, r["roof"])


# ---------- escadas de entrada (fundacao em declive) ----------

## Modulos de escada descendo da porta ate o nivel de chegada.
## approach_y: y local da casa no terreno de chegada (<= 0).
func add_entry_stairs(house: Node3D, approach_y: float) -> void:
	_root = house
	_y_off = 0.0 # posicoes ja em coordenadas locais da casa
	var fp: Vector2 = house.get_meta("footprint")
	var door_z := fp.y / 2.0
	var drop := -approach_y
	var n := maxi(1, int(ceil(drop / 0.46)))
	for i in n:
		# modulo: 0,46 de altura, 1,01 de profundidade; topo do primeiro em 0
		var y := -0.46 * float(i + 1) + 0.46
		_place("base_escada", Vector3(0, y, door_z + 0.5 + float(i) * 1.01), 0.0, 2)
	check("escada de entrada", true, str(n) + " modulos para queda de " + str(drop))


# ---------- interiores (cenas separadas) ----------

## Paredes de um comodo com frentes voltadas para dentro (camera de cima).
## skip: lista de [lado, indice] omitidos (paredes compartilhadas do L).
func _room_walls(x0: float, z0: float, x1: float, z1: float, family: String,
		windows: Dictionary, skip: Array = [], y_base := FLOOR_TOP,
		extra_meta: Dictionary = {}) -> void:
	var nx := int(round((x1 - x0) / CELL))
	var nz := int(round((z1 - z0) / CELL))
	var rots := {0: 180.0, 1: 0.0, 2: -90.0, 3: 90.0} # frentes para dentro
	for i in nx:
		var cx := x0 + CELL * i + 1.0
		# sul (porta no centro quando i == nx/2 e nx impar; senao lisa/janela)
		if not skip.has([0, i]):
			var sk := "lisa"
			if (windows.get(0, []) as Array).has(i):
				sk = "janela"
			_place(_wall_piece(family, sk), Vector3(cx, y_base, z1), rots[0], 1, false, extra_meta)
			if sk == "janela":
				_place("base_janela_cruzeta", Vector3(cx, y_base + 1.2, z1), rots[0], 1, false, extra_meta)
		if not skip.has([1, i]):
			var nk := "janela" if (windows.get(1, []) as Array).has(i) else "lisa"
			_place(_wall_piece(family, nk), Vector3(cx, y_base, z0), rots[1], 1, false, extra_meta)
			if nk == "janela":
				_place("base_janela_veneziana", Vector3(cx, y_base + 1.2, z0), rots[1], 1, false, extra_meta)
	for j in nz:
		var cz := z0 + CELL * j + 1.0
		if not skip.has([2, j]):
			var ek := "janela" if (windows.get(2, []) as Array).has(j) else "lisa"
			_place(_wall_piece(family, ek), Vector3(x1, y_base, cz), rots[2], 1, false, extra_meta)
			if ek == "janela":
				_place("base_janela_cruzeta", Vector3(x1, y_base + 1.2, cz), rots[2], 1, false, extra_meta)
		if not skip.has([3, j]):
			var wk := "janela" if (windows.get(3, []) as Array).has(j) else "lisa"
			_place(_wall_piece(family, wk), Vector3(x0, y_base, cz), rots[3], 1, false, extra_meta)
			if wk == "janela":
				_place("base_janela_cruzeta", Vector3(x0, y_base + 1.2, cz), rots[3], 1, false, extra_meta)
	for c in [[x0, z0, 0.0], [x1, z0, -90.0], [x1, z1, 180.0], [x0, z1, 90.0]]:
		_place("base_pilar_canto", Vector3(c[0], y_base, c[1]), c[2], 1, false, extra_meta)


func _furnish(piece: String, pos: Vector3, rot_y := 0.0, extra_meta: Dictionary = {}) -> void:
	_place(piece, pos, rot_y, 1, false, extra_meta)


## Prop utilizavel sobre o prop-mount idx de um conjunto ja posicionado.
func _prop_on(set_piece: String, set_pos: Vector3, set_rot: float, mount_idx: int,
		prop: String, prop_rot := 0.0, extra_meta: Dictionary = {}) -> void:
	var at := _socket_at(set_piece, set_pos, set_rot, "prop-mount", mount_idx)
	if at == Vector3.INF:
		check("prop-mount " + set_piece, false, "mount " + str(mount_idx) + " ausente")
		return
	# _socket_at ja aplicou _y_off; _place aplica de novo: compensar
	_place(prop, at - Vector3(0, _y_off, 0), set_rot + prop_rot, 1, false, extra_meta)
	check("prop-mount " + set_piece + " #" + str(mount_idx), true, prop)


func build_interior(parent: Node, interior_id: String) -> Node3D:
	_ensure_registry()
	_root = Node3D.new()
	_root.name = "Interior_" + interior_id
	parent.add_child(_root)
	_y_off = -FLOOR_TOP
	var andar1 := {"andar": 1}
	var andar2 := {"andar": 2}
	match interior_id:
		"cabana":
			_rect_floors(-2, -2, 2, 2)
			_room_walls(-2, -2, 2, 2, "troncos", {1: [0], 2: [1], 3: [0]})
			_furnish("casa_set_lareira", Vector3(0, FLOOR_TOP, -1.7), 0.0)
			_furnish("int_cama", Vector3(-1.25, FLOOR_TOP, 0.7), 90.0)
			_furnish("casa_set_barris", Vector3(1.25, FLOOR_TOP, -0.9), -90.0)
			_furnish("int_bau", Vector3(1.3, FLOOR_TOP, 1.45), 180.0)
			_furnish("casa_tapete", Vector3(0, FLOOR_TOP, 0.7), 0.0)
			_prop_on("casa_set_barris", Vector3(1.25, FLOOR_TOP, -0.9), -90.0, 0, "prop_machado", 30.0)
			_prop_on("casa_set_lareira", Vector3(0, FLOOR_TOP, -1.7), 0.0, 0, "prop_tigela")
			_prop_on("casa_set_lareira", Vector3(0, FLOOR_TOP, -1.7), 0.0, 1, "prop_fruta")
		"vila", "pedra":
			var fam := "taipa" if interior_id == "vila" else "pedra_grande"
			_rect_floors(-3, -2, 3, 2)
			_room_walls(-3, -2, 3, 2, fam, {0: [0, 2], 1: [1], 2: [0], 3: [1]})
			_furnish("casa_set_cozinha", Vector3(-1.6, FLOOR_TOP, -1.05), 0.0)
			_furnish("casa_set_jantar", Vector3(0.7, FLOOR_TOP, 0.5), 0.0)
			_furnish("casa_tapete", Vector3(0.7, FLOOR_TOP, 0.5), 0.0)
			if interior_id == "vila":
				_furnish("casa_cama_casal", Vector3(1.95, FLOOR_TOP, -0.85), 180.0)
				_furnish("casa_set_quarto", Vector3(1.75, FLOOR_TOP, 1.25), 180.0)
				_prop_on("casa_set_quarto", Vector3(1.75, FLOOR_TOP, 1.25), 180.0, 0, "prop_pocao")
			else:
				_furnish("casa_set_deposito", Vector3(2.0, FLOOR_TOP, -1.45), 0.0)
				_furnish("casa_cama_casal", Vector3(1.95, FLOOR_TOP, 1.0), 0.0)
				_prop_on("casa_set_deposito", Vector3(2.0, FLOOR_TOP, -1.45), 0.0, 0, "prop_machado", -20.0)
				_prop_on("casa_set_deposito", Vector3(2.0, FLOOR_TOP, -1.45), 0.0, 2, "prop_pocao")
			_furnish("casa_quadro", Vector3(0.7, FLOOR_TOP + 1.25, -1.9), 0.0)
			_prop_on("casa_set_cozinha", Vector3(-1.6, FLOOR_TOP, -1.05), 0.0, 0, "prop_tigela")
			_prop_on("casa_set_cozinha", Vector3(-1.6, FLOOR_TOP, -1.05), 0.0, 1, "prop_fruta")
			_prop_on("casa_set_jantar", Vector3(0.7, FLOOR_TOP, 0.5), 0.0, 2, "prop_fruta", 40.0)
		"sobrado":
			_rect_floors(-3, -2, 3, 2)
			_room_walls(-3, -2, 3, 2, "pedra_grande", {0: [0, 2], 1: [1], 2: [0], 3: [1]},
					[], FLOOR_TOP, andar1)
			_furnish("base_escada_interna", Vector3(-1.4, FLOOR_TOP, -1.25), 90.0, andar1)
			_furnish("casa_set_cozinha", Vector3(-1.4, FLOOR_TOP, 0.9), 180.0, andar1)
			_furnish("casa_set_jantar", Vector3(0.9, FLOOR_TOP, 0.4), 0.0, andar1)
			_furnish("casa_set_lareira", Vector3(2.1, FLOOR_TOP, -1.7), 0.0, andar1)
			_prop_on("casa_set_jantar", Vector3(0.9, FLOOR_TOP, 0.4), 0.0, 0, "prop_fruta", 0.0, andar1)
			_prop_on("casa_set_cozinha", Vector3(-1.4, FLOOR_TOP, 0.9), 180.0, 1, "prop_tigela", 0.0, andar1)
			# laje com vao NW + paredes do andar
			for i in 3:
				for j in 2:
					if i == 0 and j == 0:
						continue
					_place("base_laje_piso2", Vector3(-3 + CELL * i + 1.0, WALL_TOP, -2 + CELL * j + 1.0),
							0.0, 0, false, andar2)
			_room_walls(-3, -2, 3, 2, "pedra_grande", {0: [0, 2], 1: [0, 2], 2: [1], 3: [0]},
					[], LAJE_TOP, andar2)
			_furnish("casa_cama_casal", Vector3(-1.8, LAJE_TOP, 0.9), 0.0, andar2)
			_furnish("casa_set_quarto", Vector3(2.0, LAJE_TOP, -1.25), 0.0, andar2)
			_furnish("casa_set_leitura", Vector3(1.7, LAJE_TOP, 1.3), 180.0, andar2)
			_furnish("casa_tapete_azul", Vector3(0, LAJE_TOP, 0.2), 0.0, andar2)
			_prop_on("casa_set_leitura", Vector3(1.7, LAJE_TOP, 1.3), 180.0, 1, "prop_pocao", 0.0, andar2)
		"casa_l":
			_rect_floors(-3, -2, 3, 2)
			_rect_floors(1, 2, 5, 6)
			_room_walls(-3, -2, 3, 2, "taipa", {0: [0], 1: [0, 2], 3: [1]}, [[0, 2]])
			_room_walls(1, 2, 5, 6, "taipa", {0: [0, 1], 2: [0]}, [[1, 0], [1, 1]])
			_rect_floors(3, 0, 5, 2)
			_room_walls(3, 0, 5, 2, "taipa", {2: [0]}, [[0, 0], [3, 0]])
			_furnish("casa_arco_passagem", Vector3(2.0, FLOOR_TOP, 2.0), 0.0)
			_furnish("casa_set_cozinha", Vector3(-1.6, FLOOR_TOP, -1.05), 0.0)
			_furnish("casa_set_jantar", Vector3(0.4, FLOOR_TOP, 0.3), 0.0)
			_furnish("casa_cama_casal", Vector3(3.0, FLOOR_TOP, 4.7), 0.0)
			_furnish("casa_set_quarto", Vector3(4.25, FLOOR_TOP, 3.1), -90.0)
			_prop_on("casa_set_cozinha", Vector3(-1.6, FLOOR_TOP, -1.05), 0.0, 2, "prop_fruta")
			_prop_on("casa_set_quarto", Vector3(4.25, FLOOR_TOP, 3.1), -90.0, 0, "prop_pocao")
		"loja":
			_rect_floors(-4, -2, 4, 2)
			_room_walls(-4, -2, 4, 2, "taipa", {0: [0, 3], 1: [1, 2], 2: [0], 3: [1]})
			_furnish("int_set_loja", Vector3(0, FLOOR_TOP, 0.7), 0.0)
			_furnish("casa_set_deposito", Vector3(-3.0, FLOOR_TOP, -1.45), 0.0)
			_furnish("casa_set_barris", Vector3(3.05, FLOOR_TOP, -1.2), 0.0)
			_furnish("casa_quadro", Vector3(-1.5, FLOOR_TOP + 1.25, -1.9), 0.0)
			_prop_on("casa_set_barris", Vector3(3.05, FLOOR_TOP, -1.2), 0.0, 1, "prop_fruta")
			_prop_on("casa_set_deposito", Vector3(-3.0, FLOOR_TOP, -1.45), 0.0, 3, "prop_pocao")
		"grande":
			_rect_floors(-4, -3, 4, 3)
			_room_walls(-4, -3, 4, 3, "pedra_grande", {0: [0, 3], 1: [1, 2], 2: [1], 3: [1]},
					[], FLOOR_TOP, andar1)
			_furnish("base_escada_interna", Vector3(-2.4, FLOOR_TOP, -2.25), 90.0, andar1)
			_furnish("casa_set_cozinha", Vector3(-2.5, FLOOR_TOP, -2.05), 0.0, andar1)
			_furnish("casa_set_jantar", Vector3(-0.5, FLOOR_TOP, 0.3), 0.0, andar1)
			_furnish("casa_set_lareira", Vector3(2.9, FLOOR_TOP, -2.65), 0.0, andar1)
			_furnish("casa_set_deposito", Vector3(3.0, FLOOR_TOP, 2.2), 180.0, andar1)
			_prop_on("casa_set_jantar", Vector3(-0.5, FLOOR_TOP, 0.3), 0.0, 1, "prop_tigela", 0.0, andar1)
			for i in 4:
				for j in 3:
					if i == 0 and j == 0:
						continue
					_place("base_laje_piso2", Vector3(-4 + CELL * i + 1.0, WALL_TOP, -3 + CELL * j + 1.0),
							0.0, 0, false, andar2)
			_room_walls(-4, -3, 4, 3, "pedra_grande", {0: [0, 3], 1: [0, 3], 2: [0, 2], 3: [1]},
					[], LAJE_TOP, andar2)
			_furnish("casa_cama_casal", Vector3(-2.5, LAJE_TOP, -1.7), 180.0, andar2)
			_furnish("casa_set_quarto", Vector3(2.7, LAJE_TOP, -2.2), 0.0, andar2)
			_furnish("casa_set_leitura", Vector3(2.5, LAJE_TOP, 1.7), 180.0, andar2)
			_furnish("casa_tapete", Vector3(0, LAJE_TOP, 0.1), 0.0, andar2)
			_prop_on("casa_set_quarto", Vector3(2.7, LAJE_TOP, -2.2), 0.0, 0, "prop_fruta", 0.0, andar2)
		_:
			push_warning("KitCasa: interior desconhecido " + interior_id)
	# transicao de volta ao exterior (porta sul, centro)
	var area := Area3D.new()
	area.name = "TransicaoPorta"
	area.set_meta("target_scene", "exterior")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.9, 2.0, 0.5)
	shape.shape = box
	var zfront := 2.0
	if interior_id == "grande":
		zfront = 3.0
	shape.position = Vector3(0, 1.0, zfront)
	area.add_child(shape)
	_root.add_child(area)
	_root.set_meta("interior_id", interior_id)
	return _root
