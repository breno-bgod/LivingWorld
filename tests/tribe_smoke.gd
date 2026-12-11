extends SceneTree

## Smoke test da Fase 7: 7 tribos, 40 NPCs cada, nomes e identidade.
## Só dados — não carrega cena nem cria nó. Rodar no editor/CLI:
##   godot --headless -s res://tests/tribe_smoke.gd
## Segue o padrão de tests/knowledge_smoke.gd: conta falhas, imprime
## "TRIBE_SMOKE: N failures" e sai com 0 (ok) ou 1 (falha).

const TribeManager = preload("res://scripts/life/tribe_manager.gd")

var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error("TEST FAILED: " + label)


func has_digit(text: String) -> bool:
	for i in range(text.length()):
		var c: String = text[i]
		if c >= "0" and c <= "9":
			return true
	return false


func run() -> void:
	# 7 tribos, na ordem do plano.
	var tribes: Array = TribeManager.all_tribes()
	check(tribes.size() == 7, "7 tribos")
	check(tribes[0] == "central" and tribes[1] == "floresta", "central e floresta primeiro")
	check(tribes[6] == "norte", "norte por ultimo")

	# Identidade: sobrenome, profissão, bioma, festa e comida por tribo.
	var forest: Dictionary = TribeManager.tribe_identity("floresta")
	check(String(forest.get("tribe", "")) == "Silvas", "tribo da floresta e Silvas")
	check(String(forest.get("surname", "")) == "Silva", "sobrenome da floresta e Silva")
	check(String(forest.get("profession", "")) == "lenhador", "profissao da floresta e lenhador")
	check(String(forest.get("biome", "")) == "floresta", "bioma da floresta e floresta")
	check(not String(forest.get("festival", "")).is_empty(), "floresta tem festa")
	check(not String(forest.get("food", "")).is_empty(), "floresta tem comida tipica")
	check(TribeManager.tribe_identity("nao_existe").is_empty(), "tribo inexistente devolve vazio")

	# Plano de spawn: 40 por tribo, 280 no total.
	check(TribeManager.total_npcs() == 280, "40 x 7 = 280 moradores")
	check(TribeManager.total_npcs(25) == 175, "25 x 7 = 175 moradores")
	var plan: Array = TribeManager.spawn_plan("floresta", 40, 1000)
	check(plan.size() == 40, "plano da floresta tem 40")
	for person in plan:
		var full_name: String = String(person.get("name", ""))
		check(full_name.split(" ").size() >= 2, "nome tem nome e sobrenome: " + full_name)
		check(not has_digit(full_name), "nome sem numero: " + full_name)
		check(String(person.get("surname", "")) == "Silva", "sobrenome Silva na floresta")
		check(String(person.get("career", "")) == "lenhador", "profissao lenhador na floresta")
		check(String(person.get("region_id", "")) == "floresta", "region_id floresta")
		check(float(person.get("age", 0.0)) >= 1.0 and float(person.get("age", 0.0)) <= 70.0, "idade entre 1 e 70")
	# Mesmo seed, mesmo plano (determinístico).
	var again: Array = TribeManager.spawn_plan("floresta", 40, 1000)
	check(String(again[0].get("name", "")) == String(plan[0].get("name", "")), "plano deterministico por seed")

	# Todas as tribos juntas.
	var all: Dictionary = TribeManager.all_tribes_plan(40, 1000)
	check(all.size() == 7, "plano das 7 tribos")
	check((all["praia"] as Array).size() == 40, "praia tem 40")
	check(String((all["praia"] as Array)[0].get("career", "")) == "pescador", "praia e pescador")

	# Região por ponto do mapa.
	check(TribeManager.region_at(512.0, 533.0) == "central", "centro do mapa e central")
	check(TribeManager.region_at(682.0, 423.0) == "floresta", "centro da 2a vila e floresta")

	# O passo para 80 por tribo está pendente de teste de FPS — não é feito aqui.
	check(TribeManager.SCALE_TO_80_PENDING, "escala para 80 pendente de FPS")
	check(TribeManager.TRIBES_FINAL_SCALE == 80, "escala final e 80 por tribo")

	print("TRIBE_SMOKE: ", failures, " failures")
	quit(0 if failures == 0 else 1)
