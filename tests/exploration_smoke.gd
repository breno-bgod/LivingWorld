extends SceneTree
## Fase 11: smoke test da exploracao (so dados/funcoes puras de
## exploration_zones.gd + quests.gd — nao carrega cena nem cria no,
## exceto o terreno falso minimo para find_dry_point).
## Rodar: godot --headless -s res://tests/exploration_smoke.gd
## Imprime "EXPLORATION_SMOKE: N failures" e sai 0 (ok) ou 1.

const Zones = preload("res://scripts/exploration_zones.gd")
const Quests = preload("res://scripts/quests.gd")
const Regions = preload("res://scripts/regions.gd")

var failures := 0


class FakeTerrain:
	extends RefCounted
	var wet_x := -1000.0
	func depth(x: float, _z: float) -> float:
		return 2.0 if absf(x - wet_x) < 3.0 else 0.0


func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		print("FAIL: ", label)


func _init() -> void:
	# Gradiente: spawn seguro, norte perigoso e com recompensa maior.
	var home := Zones.zone_at(512.0, 533.0)
	check(String(home["region"]) == "central", "spawn cai na zona central")
	check(int(home["danger"]) == 0, "spawn tem perigo 0")
	check(float(home["drain"]) == 1.0, "spawn nao desgasta extra")
	var north := Zones.zone_at(450.0, 150.0)
	check(int(north["danger"]) == 3, "norte tem perigo 3")
	check(int(north["reward"]) > int(home["reward"]), "norte recompensa mais que o spawn")
	check(float(north["temp_offset"]) < 0.0, "norte e frio")
	check(int(north["level"]) > int(home["level"]), "norte pede nivel maior")
	# Toda regiao tem linha na tabela, com achados e equipamento.
	for region_id in Regions.REGIONS:
		var zone := Zones.zone_for_region(region_id)
		check(not zone.is_empty(), "zona existe: " + region_id)
		check(not zone.get("finds", []).is_empty(), "zona tem achados: " + region_id)
		check(String(zone.get("gear", "")) != "", "zona recomenda equipamento: " + region_id)
	# Recursos por bioma e achado extra (funcao pura).
	check("Sal" in Zones.resources_for_biome("shore"), "costa entrega Sal")
	check("Ferramentas" in Zones.resources_for_biome("mountain"), "montanha entrega Ferramentas")
	check(Zones.bonus_for_biome("shore", 0.1) == "Sal", "bonus da costa e Sal")
	check(Zones.bonus_for_biome("shore", 0.9) == "", "costa sem bonus com roll alto")
	check(Zones.bonus_for_biome("mountain", 0.05) == "Ferramentas", "bonus raro da montanha")
	check(Zones.bonus_for_biome("mountain", 0.3) == "Pedra", "bonus comum da montanha")
	check(Zones.bonus_for_biome("water", 0.0) == "", "agua nao da bonus de colheita")
	# Fauna por perigo: sem lobo no spawn, mais lobo no fundo, sem tigre.
	var safe := Zones.creature_counts_at(512.0, 533.0)
	check(int(safe["wolf"]) == 0, "sem lobo na zona segura")
	check(int(safe["rabbit"]) > 0, "presa fraca perto do spawn")
	var deep := Zones.creature_counts_at(450.0, 150.0)
	check(int(deep["wolf"]) > int(safe["wolf"]), "mais lobos no norte")
	check(not deep.has("tiger"), "tigre nunca entra na tabela de fauna")
	# Pressao do ambiente: noite perigosa e agua funda avisam.
	var calm := Zones.pressure(home, false, 0.0)
	check(String(calm["warning"]) == "", "zona segura de dia nao avisa")
	var night := Zones.pressure(Zones.zone_at(682.0, 423.0), true, 0.0)
	check(String(night["warning"]) != "", "noite na mata avisa")
	check(float(night["drain"]) > 1.0, "noite na mata desgasta mais")
	var deep_water := Zones.pressure(home, false, 2.5)
	check(String(deep_water["warning"]) != "", "agua funda avisa")
	# Lugares: 6, ids unicos, posicao deterministica pela seed.
	check(Zones.POIS.size() == 6, "seis lugares descobriveis")
	var ids := {}
	for poi in Zones.POIS:
		check(not ids.has(String(poi["id"])), "id unico: " + String(poi["id"]))
		ids[String(poi["id"])] = true
		check(not poi.get("loot", {}).is_empty(), "lugar tem loot: " + String(poi["id"]))
		check(String(poi.get("lore", "")) != "", "lugar tem lore: " + String(poi["id"]))
		var a := Zones.poi_point(poi, 7241)
		var b := Zones.poi_point(poi, 7241)
		check(a == b, "posicao deterministica: " + String(poi["id"]))
		check(a.x >= 10.0 and a.x <= 1014.0 and a.y >= 10.0 and a.y <= 1014.0, "posicao dentro do mapa: " + String(poi["id"]))
	check(not Zones.poi_by_id("gruta_fria").is_empty(), "gruta existe")
	check(Zones.poi_by_id("nao_existe").is_empty(), "lugar desconhecido e vazio")
	# find_dry_point foge da agua e desiste sem terra seca.
	var terrain := FakeTerrain.new()
	terrain.wet_x = 100.0
	var dry := Zones.find_dry_point(terrain, Vector2(100.0, 100.0))
	check(dry.is_finite() and absf(dry.x - 100.0) >= 3.0, "procura terra seca ao redor")
	terrain.wet_x = 500.0
	check(Zones.find_dry_point(terrain, Vector2(100.0, 100.0)) == Vector2(100.0, 100.0), "ponto seco fica onde esta")
	# Descoberta, diario, loot uma vez so, recurso raro.
	var state := Zones.initial_state()
	check(Zones.valid(state), "estado inicial valido")
	check(Zones.take_loot(state, "gruta_fria").is_empty(), "sem loot antes de descobrir")
	check(Zones.discover(state, "gruta_fria"), "descobrir gruta na primeira vez")
	check(not Zones.discover(state, "gruta_fria"), "descobrir de novo nao repete")
	check(Zones.is_discovered(state, "gruta_fria"), "gruta consta descoberta")
	check(state["journal"].size() == 1, "lore foi para o diario")
	var loot := Zones.take_loot(state, "gruta_fria")
	check(int(loot.get("Ferramentas", 0)) == 1, "loot da gruta tem Ferramentas")
	check(bool(state["carrying_rare"]), "carregando recurso raro")
	check(Zones.take_loot(state, "gruta_fria").is_empty(), "loot nao repete")
	check(not Zones.discover(state, "nao_existe"), "lugar invalido nao descobre")
	check(Zones.valid(state.duplicate(true)), "estado guardado e valido")
	check(not Zones.valid({"discovered": ["nao_existe"]}), "lugar desconhecido invalida o estado")
	check(not Zones.valid("exploracao"), "estado que nao e Dictionary e invalido")
	# Missoes de exploracao ligadas em quests.gd.
	var quests := Quests.initial_state()
	check(Quests.record(quests, "poi", 3) == ["discover_pois"], "descobrir 3 lugares conclui a missao")
	check(Quests.record(quests, "mountain") == ["reach_mountain"], "chegar a montanha conclui")
	check(Quests.record(quests, "cave") == ["enter_cave"], "achar a gruta conclui")
	check(Quests.record(quests, "rare_return") == ["rare_return"], "voltar com recurso raro conclui")
	check(Quests.valid(quests), "missoes com exploracao sao validas no save")
	print("EXPLORATION_SMOKE: ", failures, " failures")
	quit(1 if failures > 0 else 0)
