extends SceneTree
## Olime Road A7: smoke do Kit Casa sobre o contrato Geo.house().
## Prova: metadados/fases/colisores/cutaway/ruina/doorstep com a flag ligada,
## checks de encaixe das 11 receitas, round-trip de save (flag ligada e
## desligada) e saves antigos carregando nos dois modos.
## Rodar: godot --headless -s res://tests/kit_casa_smoke.gd
## Imprime "KIT_CASA_SMOKE: N failures" e sai 0 (ok) ou 1.

const Geo := preload("res://scripts/geometry.gd")
const KitCasa := preload("res://scripts/kit_casa.gd")
const Save := preload("res://scripts/world_save.gd")
const BuildingArt := preload("res://scripts/illustrated_buildings.gd")

var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		print("FAIL: ", label)


func _pieces(house: Node3D) -> Array:
	var out: Array = []
	for ch in house.get_children():
		if ch is MeshInstance3D:
			out.append(ch)
	return out


func _run_unit() -> void:
	Geo.kit_casa_enabled = true
	var holder := Node3D.new()
	root.add_child(holder)
	# --- 3 estilos via Geo.house + foundation ---
	for v in [0, 1, 2]:
		var house: Node3D = Geo.house(holder, Vector3(v * 30.0, 0.5, 0), v)
		Geo.foundation(house, 0.0, -0.4, 2.0)
		BuildingArt.attach_house(house, v, "")
		check(house.get_meta("kit_casa", false), "estilo %d kit_casa" % v)
		var fp: Vector2 = house.get_meta("footprint")
		check(fp == KitCasa.footprint_for(v), "estilo %d footprint" % v)
		check(str(house.get_meta("style")) == Geo.HOUSE_STYLES[v], "estilo %d nome legado" % v)
		check(str(house.get_meta("building_art", "")).begins_with("kit_casa:"), "estilo %d building_art" % v)
		var pieces := _pieces(house)
		check(pieces.size() > 40, "estilo %d pecas achatadas (%d)" % [v, pieces.size()])
		var phases := {}
		var roofs := 0
		var bodies := 0
		var stairs := 0
		for pc in pieces:
			phases[int(pc.get_meta("phase", -1))] = true
			if pc.get_meta("roof", false):
				roofs += 1
			if str(pc.get_meta("kit_piece", "")) == "base_escada":
				stairs += 1
			for ch in pc.get_children():
				if ch is StaticBody3D:
					bodies += 1
		for ph in [0, 1, 2, 3]:
			check(phases.has(ph), "estilo %d fase %d presente" % [v, ph])
		check(roofs > 5, "estilo %d pecas de telhado" % v)
		check(bodies > 10, "estilo %d colisores" % v)
		check(stairs >= 2, "estilo %d escadas de entrada do kit" % v)
		# doorstep: porta centrada em x=0
		var ds := Geo.doorstep(house)
		check(absf(ds.x - house.position.x) < 0.01, "estilo %d doorstep centrado" % v)
		check(ds.z > house.position.z + fp.y * 0.5, "estilo %d doorstep a frente" % v)
		# fases: visibilidade e colisores
		Geo.show_house_phase(house, 0)
		await process_frame
		await process_frame
		var bad := 0
		for pc in pieces:
			if int(pc.get_meta("phase", 1)) > 0 and pc.visible:
				bad += 1
		check(bad == 0, "estilo %d fase 0 esconde casca" % v)
		Geo.show_house_phase(house, 3)
		await process_frame
		var hidden := 0
		for pc in pieces:
			if not pc.visible and not pc.get_meta("foundation_collision", false):
				hidden += 1
		check(hidden == 0, "estilo %d fase 3 mostra tudo" % v)
		# cutaway
		Geo.update_house_occlusion(house, house.position + Vector3(0, 0.1, 0))
		check(house.get_meta("viewer_inside", false), "estilo %d observador dentro" % v)
		var south_roof_hidden := false
		for pc in pieces:
			if pc.get_meta("roof", false) and pc.position.z > 0.5 and not pc.visible:
				south_roof_hidden = true
		check(south_roof_hidden, "estilo %d cutaway esconde agua sul" % v)
		Geo.update_house_occlusion(house, house.position + Vector3(40, 0.1, 40))
		check(not house.get_meta("viewer_inside", false), "estilo %d observador fora" % v)
	# sobrado: observador no andar superior conta como dentro
	var sob: Node3D = Geo.house(holder, Vector3(0, 0.5, 40), 2)
	Geo.foundation(sob, 0.0, 0.0, 1.2)
	Geo.show_house_phase(sob, 3)
	Geo.update_house_occlusion(sob, sob.position + Vector3(0, 3.2, 0))
	check(sob.get_meta("viewer_inside", false), "sobrado andar superior dentro (cap=beiral)")
	# ruina: replica exata de society.apply_house_condition
	var intact: Array = []
	for pc in _pieces(sob):
		intact.append(pc.transform)
	sob.set_meta("intact_transforms", intact)
	sob.set_meta("integrity", 40.0)
	sob.set_meta("ruined", false)
	_apply_condition_replica(sob, true)
	var roof_checked := false
	var idx := 0
	for pc in _pieces(sob):
		var t0: Transform3D = intact[idx]
		idx += 1
		if pc.get_meta("roof", false) and not roof_checked:
			var expected_y: float = (t0.origin.y - 0.6 * 0.72) * 0.25
			check(absf(pc.transform.origin.y - expected_y) < 0.001, "ruina: agua cede e achata")
			roof_checked = true
	check(roof_checked, "ruina: peca de telhado encontrada")
	# --- checks de encaixe das receitas ---
	for rid in KitCasa.RECIPES:
		var kc = KitCasa.new()
		var h: Node3D = kc.build_house(holder, Vector3(0, 0.5, 80), 1, "kit_casa:" + rid)
		var fails := 0
		for c in kc.checks():
			if c.begins_with("FAIL"):
				fails += 1
				print("FAIL: receita ", rid, " ", c)
		check(fails == 0, "receita %s encaixes 0 FAIL" % rid)
		check(int(kc.stats()["tris"]) > 0, "receita %s tris > 0" % rid)
		holder.remove_child(h)
		h.queue_free()
	# --- interiores ---
	for iid in ["cabana", "vila", "pedra", "sobrado", "casa_l", "loja", "grande"]:
		var kc = KitCasa.new()
		var interior: Node3D = kc.build_interior(holder, iid)
		var fails := 0
		for c in kc.checks():
			if c.begins_with("FAIL"):
				fails += 1
				print("FAIL: interior ", iid, " ", c)
		check(fails == 0, "interior %s encaixes 0 FAIL" % iid)
		var has_area := false
		var props := 0
		for ch in interior.get_children():
			if ch is Area3D and str(ch.get_meta("target_scene", "")) == "exterior":
				has_area = true
			if ch is MeshInstance3D and str(ch.get_meta("kit_piece", "")).begins_with("prop_"):
				props += 1
		check(has_area, "interior %s transicao de porta" % iid)
		check(props >= 2, "interior %s props em mounts (%d)" % [iid, props])
		holder.remove_child(interior)
		interior.queue_free()
	# --- registro de save (unidade) ---
	var rec := {
		"position": Vector3(3, 0.5, 4), "yaw": 0.3,
		"style": Geo.HOUSE_STYLES.find("Sobrado"),
		"building_art": "kit_casa:casa_pedra", "grade": {}, "under_construction": false,
		"phase": 3, "integrity": 100.0, "ruined": false, "build_quality": 70.0,
	}
	var decoded: Dictionary = bytes_to_var(var_to_bytes(rec))
	check(int(decoded["style"]) >= -1 and int(decoded["style"]) < Geo.HOUSE_STYLES.size(),
			"registro: style na faixa do validador")
	var rebuilt: Node3D = Geo.house(holder, decoded["position"], int(decoded["style"]),
			str(decoded["building_art"]))
	check(str(rebuilt.get_meta("kit_recipe")) == "casa_pedra",
			"registro: receita restaurada via building_art (passo de convergencia)")
	# save antigo (arte legada) com flag ligada: cai na receita do estilo
	var legacy_art := BuildingArt.house_choice(0)
	var old_house: Node3D = Geo.house(holder, Vector3(0, 0.5, 120), 1, legacy_art)
	check(str(old_house.get_meta("kit_recipe")) == "vila_varanda",
			"save antigo: arte legada -> receita do estilo")
	holder.queue_free()
	await process_frame


## Replica fiel de society.apply_house_condition (society.gd) para o teste
## unitario; o round-trip de mundo usa o codigo real.
func _apply_condition_replica(house: Node3D, ruined: bool) -> void:
	var integrity: float = house.get_meta("integrity", 100.0)
	var changed: bool = ruined != house.get_meta("ruined", false)
	house.set_meta("ruined", ruined)
	if changed:
		Geo.show_house_phase(house, int(house.get_meta("phase", 3)))
	var defaults: Array = house.get_meta("intact_transforms", [])
	var i := 0
	for child in house.get_children():
		if not child is MeshInstance3D:
			continue
		if i >= defaults.size():
			break
		var tr: Transform3D = defaults[i]
		var damage := 1.0 - integrity / 100.0
		if child.get_meta("roof", false):
			tr.origin.y -= damage * 0.72
			tr.basis = Basis(Vector3.FORWARD, damage * 0.26 * (1.0 if i % 2 == 0 else -1.0)) * tr.basis
		if ruined:
			tr.origin.y *= 0.25
			tr.basis = tr.basis.scaled(Vector3(1.0, 0.30, 1.0))
		child.transform = tr
		i += 1


func _world_roundtrip(flag_on: bool, restore_flag_on: bool, label: String) -> void:
	Geo.kit_casa_enabled = flag_on
	var world = (load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	await process_frame
	var village = world.society
	var n_houses: int = village.houses.size()
	check(n_houses > 0, label + ": vila com casas")
	var kit_count := 0
	for h in village.houses:
		if h.get_meta("kit_casa", false):
			kit_count += 1
	if flag_on:
		check(kit_count == n_houses, label + ": todas as casas do kit")
	else:
		check(kit_count == 0, label + ": nenhuma casa do kit")
	var snap: Dictionary = Save.snapshot(world)
	check(Save.valid(snap), label + ": snapshot valido")
	var saved: Dictionary = bytes_to_var(var_to_bytes(snap))
	world.free()
	await process_frame
	Geo.kit_casa_enabled = restore_flag_on
	Save.pending = {"data": saved, "backup": false}
	var resumed = (load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(resumed)
	resumed.set_physics_process(false)
	await process_frame
	var rv = resumed.society
	check(rv.houses.size() == n_houses, label + ": casas restauradas")
	var rkit := 0
	var arts_ok := true
	for h in rv.houses:
		if h.get_meta("kit_casa", false):
			rkit += 1
			if not str(h.get_meta("building_art", "")).begins_with("kit_casa:"):
				arts_ok = false
	if restore_flag_on:
		check(rkit == n_houses, label + ": restauradas como kit")
		check(arts_ok, label + ": building_art kit_casa: consistente")
	else:
		check(rkit == 0, label + ": restauradas como legado")
	resumed.free()
	await process_frame


func run() -> void:
	await _run_unit()
	await _world_roundtrip(true, true, "mundo flag ON -> ON")
	await _world_roundtrip(true, false, "mundo flag ON -> OFF (save novo no modo antigo)")
	await _world_roundtrip(false, true, "mundo flag OFF -> ON (save antigo no modo novo)")
	Geo.kit_casa_enabled = false
	print("KIT_CASA_SMOKE: ", failures, " failures")
	quit(1 if failures > 0 else 0)
