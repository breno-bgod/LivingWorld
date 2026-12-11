extends SceneTree

## Smoke test da Fase 3: conhecimento, gatilhos e filtro de decisão.
## Só dados — não carrega cena nem cria nó. Rodar no editor/CLI:
##   godot --headless -s res://tests/knowledge_smoke.gd
## Segue o padrão dos outros testes (tests/integration.gd): conta falhas,
## imprime "KNOWLEDGE_SMOKE: N failures" e sai com 0 (ok) ou 1 (falha).

const Knowledge = preload("res://scripts/life/knowledge.gd")
const DecisionFilter = preload("res://scripts/life/decision_filter.gd")
const ActionLibrary = preload("res://scripts/life/action_library.gd")

var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error("TEST FAILED: " + label)


func make_person() -> Dictionary:
	return {
		"id": 0, "name": "Ana Ribeiro", "age": 25.0, "hunger": 80.0,
		"career": "morador", "partner": -1, "ill": false,
		"home": Vector3.ZERO,
		"life": {
			"biography": [], "known": {},
			"traits": {"courage": 0.5}, "skills": {}, "goals": [],
		},
	}


func run() -> void:
	var person := make_person()
	Knowledge.ensure_knowledge(person)
	check(Knowledge.is_unlocked(person, "sobrevivencia"), "sobrevivencia comeca aberta")
	check(Knowledge.is_unlocked(person, "trabalho"), "trabalho comeca aberto")
	check(not Knowledge.is_unlocked(person, "armas_brancas"), "armas_brancas comeca trancada")

	var available: Array = DecisionFilter.available_action_ids(person)
	check(available.has("comer"), "comer disponivel no nivel 0")
	check(not available.has("pescar"), "pescar exige sobrevivencia nivel 2")
	check(not available.has("fugir"), "fugir exige armas_brancas desbloqueada")

	var trigger := DecisionFilter.apply_trigger(person, "foi_roubado", 10)
	check(bool(trigger.get("applied", false)), "foi_roubado desbloqueia defesa")
	check(String(trigger.get("library", "")) == "armas_brancas", "foi_roubado abre armas_brancas")
	check(Knowledge.is_unlocked(person, "armas_brancas"), "armas_brancas aberta apos gatilho")
	var again := DecisionFilter.apply_trigger(person, "foi_roubado", 11)
	check(not bool(again.get("applied", false)), "gatilho repetido nao reaplica")
	available = DecisionFilter.available_action_ids(person)
	check(available.has("fugir"), "fugir disponivel apos desbloqueio")

	var not_wired := DecisionFilter.apply_trigger(person, "ficou_rico", 12)
	check(not bool(not_wired.get("applied", false)), "ficou_rico ainda nao cabeado na Fase 3")
	check(String(not_wired.get("reason", "")) == "gatilho_nao_cabeado_fase3", "motivo do gatilho nao cabeado")

	var filtered: Array = DecisionFilter.filter_actions(person, ["comer", "pescar", "fugir"])
	check(filtered.has("comer") and filtered.has("fugir"), "filtro mantem acoes permitidas")
	check(not filtered.has("pescar"), "filtro remove acao de nivel insuficiente")

	var first := Knowledge.learn_skill(person, "beber_agua")
	check(bool(first.get("ok", false)), "aprender beber_agua")
	var second := Knowledge.learn_skill(person, "comer")
	check(bool(second.get("ok", false)), "aprender comer")
	var third := Knowledge.learn_skill(person, "colher_fruta")
	check(bool(third.get("ok", false)), "aprender colher_fruta")
	check(bool(third.get("master", false)), "3 habilidades de sobrevivencia viram mestre")
	check(Knowledge.title_of(person) == "Mestre Sobrevivente", "titulo de mestre de sobrevivencia")
	check(Knowledge.is_unlocked(person, "ensinar"), "mestre desbloqueia ensinar")
	var fourth := Knowledge.learn_skill(person, "descansar")
	check(not bool(fourth.get("ok", false)), "teto de 3 habilidades bloqueia a 4a")
	check(String(fourth.get("reason", "")) == "teto_de_conhecimento", "motivo do teto")

	var elder := {"elder": false}
	for i in range(10):
		elder = Knowledge.record_student(person)
	check(bool(elder.get("elder", false)), "ensinar 10 vira anciao")
	check(Knowledge.title_of(person) == "Ancião", "titulo de anciao")

	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var chosen: Dictionary = DecisionFilter.choose_weighted(rng, [{"action": "comer", "score": 10.0}])
	check(String(chosen.get("action", "")) == "comer", "sorteio com 1 opcao devolve ela")
	var none: Dictionary = DecisionFilter.choose_weighted(rng, [])
	check(none.is_empty(), "sorteio vazio devolve vazio")
	var weight := DecisionFilter.weight_for(person, "comer", 10.0)
	check(weight > 10.0, "fome aumenta o peso de comer")
	check(is_equal_approx(DecisionFilter.weight_for(person, "acao_que_nao_existe", 7.0), 7.0), "acao desconhecida mantem score base")

	print("KNOWLEDGE_SMOKE: ", failures, " failures")
	quit(0 if failures == 0 else 1)
