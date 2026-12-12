extends SceneTree

## Smoke test da Fase 14: interior da Gruta Fria — layout
## determinístico pela seed, tabela de câmaras/perigo, matemática
## da luz da tocha, loot uma vez só e validação do save.
## Só dados — não carrega cena nem cria nó. Rodar no editor/CLI:
##   godot --headless -s res://tests/cave_smoke.gd
## Segue o padrão dos outros smoke tests: conta falhas, imprime
## "CAVE_SMOKE: N failures" e sai com 0 (ok) ou 1 (falha).

const Cave = preload("res://scripts/cave.gd")
const Quests = preload("res://scripts/quests.gd")

var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error("TEST FAILED: " + label)


func run() -> void:
	# Layout determinístico: mesma seed, mesmos pontos; seed de
	# paridade diferente espelha o leste/oeste.
	var a := Cave.decor_points(7241, "fundo", 5, 13.0)
	var b := Cave.decor_points(7241, "fundo", 5, 13.0)
	check(a == b, "mesma seed gera os mesmos pontos de decoracao")
	check(Cave.mirrored(7241) != Cave.mirrored(7242), "paridade da seed decide o espelho")
	var center := Vector2(500, 200)
	var east := Cave.local_to_world(center, Vector2(10, 0), 7242)
	var west := Cave.local_to_world(center, Vector2(10, 0), 7241)
	check(east.x == center.x + 10.0 and west.x == center.x - 10.0, "espelho inverte o x local")
	check(Cave.world_to_local(center, east, 7242) == Vector2(10, 0), "ida e volta local/mundo fecha")
	for point in a:
		check(Cave.chamber_at(point) == "fundo", "decoracao do fundo nasce dentro do fundo")

	# Câmaras: cada centro cai na sua câmara; fora é "".
	check(Cave.chamber_at(Cave.SPAWN_INSIDE) == "entrada", "spawn interno fica na entrada")
	check(Cave.chamber_at(Cave.DEN_POINT) == "covil", "covil dos lobos fica na camara do covil")
	check(Cave.chamber_at(Vector2(15, -11)) == "fundo", "cache de cristal fica no fundo")
	check(Cave.chamber_at(Vector2(10, 1)) == "passagem", "passagem leste e reconhecida")
	check(Cave.chamber_at(Vector2(60, 60)) == "", "fora da gruta nao e camara")

	# Perigo e pressão crescem com a profundidade.
	var entrada := Cave.pressure_for("entrada")
	var covil := Cave.pressure_for("covil")
	var fundo := Cave.pressure_for("fundo")
	check(float(fundo["drain"]) > float(covil["drain"]) and float(covil["drain"]) > float(entrada["drain"]), "desgaste cresce com a profundidade")
	check(float(fundo["temp_offset"]) < float(entrada["temp_offset"]), "fundo e mais frio que a entrada")
	check(int(Cave.chamber_data("fundo")["danger"]) == 3, "fundo e perigo 3")
	check(int(Cave.chamber_data("entrada")["danger"]) == 1, "entrada e perigo 1")
	check(Cave.pressure_for("inventada")["drain"] == 1.0, "camara inventada nao quebra a pressao")

	# Luz: tocha enxerga longe; sem tocha, só os pés.
	check(Cave.light_radius(true) == 6.0, "tocha acesa alcanca 6 m")
	check(Cave.can_see(3.0, true), "com tocha ve a 3 m")
	check(not Cave.can_see(3.0, false), "sem tocha nao ve a 3 m")
	check(Cave.can_see(1.0, false), "sem tocha ve os pes a 1 m")
	check(Cave.light_falloff(0.0, true) == 1.0, "luz cheia colado na tocha")
	check(Cave.light_falloff(6.0, true) == 0.0, "luz zero no limite do raio")
	check(Cave.light_falloff(3.0, true) > Cave.light_falloff(5.0, true), "luz cai com a distancia")

	# Loot: uma vez só; Cristal marca carrying_crystal.
	var state: Dictionary = Cave.initial_state()
	check(Cave.valid(state), "estado inicial da gruta e valido")
	var loot := Cave.take_loot(state, "fundo")
	check(int(loot.get("Cristal", 0)) == 2, "fundo rende 2 Cristais")
	check(bool(state["carrying_crystal"]), "pegar o Cristal marca carrying_crystal")
	check(Cave.take_loot(state, "fundo").is_empty(), "loot do fundo nao repete")
	check(Cave.take_loot(state, "passagem").is_empty(), "passagem nao tem loot")
	check(int(Cave.take_loot(state, "entrada").get("Erva", 0)) == 2, "entrada rende ervas")
	check(not Cave.valid({"looted": ["camara_inventada"]}), "camara inventada invalida o save")
	check(not Cave.valid({"inside": "sim"}), "inside nao-booleano invalida o save")
	check(Cave.valid({}), "save antigo sem campos da gruta e valido")

	# Missões da gruta existem e fecham pelos eventos certos.
	check(Quests.OBJECTIVES.size() == 16, "sao 16 objetivos com as 2 da gruta")
	var quest_state: Dictionary = Quests.initial_state()
	check(Quests.record(quest_state, "cave_deep") == ["cave_deep"], "chegar ao fundo conclui cave_deep")
	check(Quests.record(quest_state, "cave_return") == ["cave_return"], "voltar com o Cristal conclui cave_return")

	print("CAVE_SMOKE: %d failures" % failures)
	quit(0 if failures == 0 else 1)
