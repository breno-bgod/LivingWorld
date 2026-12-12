extends SceneTree
## Fase 10: smoke test do tutorial (so dados/funcoes puras de
## tutorial.gd — nao carrega cena nem cria no).
## Rodar: godot --headless -s res://tests/tutorial_smoke.gd
## Imprime "TUTORIAL_SMOKE: N failures" e sai 0 (ok) ou 1.

const Tutorial = preload("res://scripts/tutorial.gd")

var failures := 0


func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		print("FAIL: ", label)


func _init() -> void:
	# Ordem dos passos: comeca em mover, termina na entrega.
	var state := Tutorial.initial_state()
	check(Tutorial.is_active(state), "tutorial novo esta ativo")
	check(String(Tutorial.current_step(state).get("id", "")) == "move", "primeiro passo e mover")
	check(Tutorial.current_index(state) == 0, "indice inicial e 0")
	check(String(Tutorial.STEPS[Tutorial.STEPS.size() - 1]["id"]) == "handoff", "ultimo passo e a entrega")
	# Andar conta por distancia acumulada.
	check(Tutorial.record_move(state, 1.0).is_empty(), "1 m ainda nao conclui mover")
	check(String(Tutorial.current_step(state).get("id", "")) == "move", "ainda no passo mover")
	check(Tutorial.record_move(state, 1.5) == ["move"], "2,5 m conclui mover")
	check(String(Tutorial.current_step(state).get("id", "")) == "objectives", "depois de mover vem objetivos")
	# Evento repetido/desconhecido nao faz nada.
	check(Tutorial.record(state, "move").is_empty(), "repetir mover nao conclui de novo")
	check(Tutorial.record(state, "voar").is_empty(), "evento desconhecido e ignorado")
	# Fora de ordem conta, sem travar o passo atual.
	check(Tutorial.record(state, "dodge") == ["dodge"], "esquiva fora de ordem conta")
	check(String(Tutorial.current_step(state).get("id", "")) == "objectives", "passo atual continua objetivos")
	# Prompt por dispositivo.
	var light := Tutorial.step_by_id("light")
	check(Tutorial.prompt_for(light, "desktop").contains("mouse"), "prompt desktop fala do mouse")
	check(Tutorial.prompt_for(light, "touch").contains("Leve"), "prompt toque fala do botao Leve")
	check(Tutorial.prompt_for(light, "gamepad").contains("RB"), "prompt controle fala do RB")
	check(Tutorial.prompt_for(light, "outro") == Tutorial.prompt_for(light, "desktop"), "dispositivo desconhecido cai no desktop")
	# Completar todos os passos fecha o tutorial.
	for step in Tutorial.STEPS:
		Tutorial.record(state, String(step["id"]))
	check(not Tutorial.is_active(state), "tutorial completo nao esta ativo")
	check(bool(state.get("finished", false)), "tutorial completo marca finished")
	check(Tutorial.current_step(state).is_empty(), "sem passo atual depois de completar")
	# Pular fecha sem completar os passos.
	var skipped := Tutorial.initial_state()
	Tutorial.skip(skipped)
	check(not Tutorial.is_active(skipped), "tutorial pulado nao esta ativo")
	check(Tutorial.record(skipped, "move").is_empty(), "depois de pular nada regista")
	# Save antigo (sem campo) nao mostra o tutorial no load.
	var old_save := Tutorial.completed_state()
	check(not Tutorial.is_active(old_save), "save antigo nao reabre o tutorial")
	# Validacao e round-trip do estado (save/load como Dictionary).
	var saved := Tutorial.initial_state()
	Tutorial.record_move(saved, 3.0)
	Tutorial.record(saved, "objectives")
	var restored: Dictionary = saved.duplicate(true)
	check(Tutorial.valid(restored), "estado guardado e valido")
	check(String(Tutorial.current_step(restored).get("id", "")) == "light", "load retoma no passo certo")
	check(not Tutorial.valid({"done": ["voar"]}), "passo desconhecido invalida o estado")
	check(not Tutorial.valid({"done": "move"}), "done que nao e lista invalida o estado")
	check(not Tutorial.valid("tutorial"), "estado que nao e Dictionary e invalido")
	print("TUTORIAL_SMOKE: ", failures, " failures")
	quit(1 if failures > 0 else 0)
