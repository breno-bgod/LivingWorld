extends SceneTree

## Smoke test da Fase 5: gatilhos dos animais e escalada do tigre.
## Só dados — não carrega cena nem cria nó. Rodar no editor/CLI:
##   godot --headless -s res://tests/animal_smoke.gd
## Segue o padrão de tests/knowledge_smoke.gd: conta falhas, imprime
## "ANIMAL_SMOKE: N failures" e sai com 0 (ok) ou 1 (falha).

const AnimalTriggers = preload("res://scripts/ecosystem/animal_triggers.gd")
const Tiger = preload("res://scripts/ecosystem/tiger.gd")

var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error("TEST FAILED: " + label)


func run() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7

	# Presa foge com predador perto, pasta sem ameaça.
	var rabbit := {"kind": "rabbit", "escapes": 0}
	AnimalTriggers.ensure_animal_fields(rabbit)
	var flee: Dictionary = AnimalTriggers.decide_animal(rabbit, 10.0, INF, rng)
	check(String(flee.get("action", "")) == "flee", "coelho foge com predador a 10 m")
	var graze: Dictionary = AnimalTriggers.decide_animal(rabbit, INF, INF, rng)
	check(String(graze.get("action", "")) in ["graze", "rest"], "coelho pasta/descansa sem ameaca")
	check(AnimalTriggers.is_prey("rabbit"), "coelho e presa")
	check(not AnimalTriggers.is_predator("rabbit"), "coelho nao e predador")

	# 3 fugas -> rota de fuga melhorada; depois ele se esconde em vez de fugir.
	check(not AnimalTriggers.record_escape(rabbit), "1a fuga nao melhora ainda")
	check(not AnimalTriggers.record_escape(rabbit), "2a fuga nao melhora ainda")
	check(AnimalTriggers.record_escape(rabbit), "3a fuga desbloqueia fuga melhorada")
	var hide: Dictionary = AnimalTriggers.decide_animal(rabbit, 10.0, INF, rng)
	check(String(hide.get("action", "")) == "hide", "presa experiente se esconde")

	# Predador caça com presa perto, espera sem presa.
	var wolf := {"kind": "wolf", "hunts_failed": 0}
	AnimalTriggers.ensure_animal_fields(wolf)
	var hunt: Dictionary = AnimalTriggers.decide_animal(wolf, INF, 5.0, rng)
	check(String(hunt.get("action", "")) == "hunt", "lobo caca com presa a 5 m")
	var wait: Dictionary = AnimalTriggers.decide_animal(wolf, INF, INF, rng)
	check(String(wait.get("action", "")) == "rest", "lobo espera sem presa")
	check(AnimalTriggers.is_predator("wolf"), "lobo e predador")
	check(not AnimalTriggers.record_failed_hunt(wolf), "1a falha nao adapta ainda")
	check(not AnimalTriggers.record_failed_hunt(wolf), "2a falha nao adapta ainda")
	check(AnimalTriggers.record_failed_hunt(wolf), "3a falha adapta a caca")

	# Tetos das espécies vêm de species.gd.
	check(AnimalTriggers.cap_for("rabbit") == 32, "teto do coelho e 32")
	check(AnimalTriggers.cap_for("wolf") == 6, "teto do lobo e 6")

	# Tigre: escalada 0 -> 3 ao longo das visitas.
	var state: Dictionary = Tiger.initial_state()
	check(not Tiger.should_visit(state, 10), "tigre nao volta antes de 30 dias")
	check(Tiger.should_visit(state, 30), "tigre volta apos 30 dias")
	var first: Dictionary = Tiger.record_attack(state, 30, true)
	check(int(first.get("visit", 0)) == 1, "primeira visita e a 1")
	check(String(first.get("stage_name", "")) == "mãos e paus", "1a visita: maos e paus")
	check(int(first.get("unlock_level", -1)) == 0, "1a visita desbloqueia armas nivel 0")
	var second: Dictionary = Tiger.record_attack(state, 60, true)
	check(String(second.get("stage_name", "")) == "espadas", "2a visita: espadas")
	var third: Dictionary = Tiger.record_attack(state, 90, true)
	check(String(third.get("stage_name", "")) == "escudos", "3a visita: escudos")
	var fourth: Dictionary = Tiger.record_attack(state, 120, true)
	check(String(fourth.get("stage_name", "")) == "arma de fogo ou magia", "4a visita: arma de fogo ou magia")
	check(Tiger.is_prepared(state), "vila preparada apos 4 ataques sobrevividos")
	var fresh: Dictionary = Tiger.initial_state()
	check(not Tiger.is_prepared(fresh), "vila nova nao esta preparada")
	check(Tiger.stage_for_visit(99) == 3, "estagio trava no maximo")

	print("ANIMAL_SMOKE: ", failures, " failures")
	quit(0 if failures == 0 else 1)
