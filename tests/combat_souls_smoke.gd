extends SceneTree
## Fase 9.1: smoke test do combate estilo Souls (so dados/funcoes
## puras de combat.gd — nao carrega cena nem cria no).
## Rodar: godot --headless -s res://tests/combat_souls_smoke.gd
## Imprime "COMBAT_SOULS_SMOKE: N failures" e sai 0 (ok) ou 1.

const Combat = preload("res://scripts/ecosystem/combat.gd")

var failures := 0


func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		print("FAIL: ", label)


func _init() -> void:
	# Stamina: leve < pesado, esquiva custa, verbo livre nao custa.
	check(Combat.stamina_cost("light") < Combat.stamina_cost("heavy"), "leve custa menos que pesado")
	check(Combat.stamina_cost("dodge") > 0.0, "esquiva custa stamina")
	check(Combat.stamina_cost("lock_on") == 0.0, "mira nao custa stamina")
	# Dano: pesado > leve, espada > punho, riposte multiplica.
	check(Combat.player_attack_damage("heavy", true) > Combat.player_attack_damage("light", true), "pesado bate mais que leve")
	check(Combat.player_attack_damage("light", true) > Combat.player_attack_damage("light", false), "espada bate mais que punho")
	check(Combat.player_attack_damage("light", true, true) > Combat.player_attack_damage("light", true), "riposte aumenta o dano")
	# Timing: pesado tem wind-up maior.
	check(float(Combat.attack_timing("heavy").contact) > float(Combat.attack_timing("light").contact), "pesado tem wind-up maior")
	# I-frames so no meio do rolamento.
	check(not Combat.dodge_has_iframes(0.0), "sem i-frames no inicio da esquiva")
	check(Combat.dodge_has_iframes(0.2), "i-frames no meio da esquiva")
	check(not Combat.dodge_has_iframes(Combat.DODGE_DURATION), "sem i-frames no fim da esquiva")
	# Regen respeita o atraso e o teto.
	check(Combat.regen_stamina(50.0, 1.0, 0.5) == 50.0, "sem regen durante o atraso")
	check(Combat.regen_stamina(50.0, 1.0, 0.0) > 50.0, "regen depois do atraso")
	check(Combat.regen_stamina(99.0, 10.0, 0.0) == Combat.STAMINA_MAX, "regen para no teto")
	# Golpe recebido: esquiva/parry anulam, bloqueio reduz, sem
	# stamina o bloqueio quebra, sem defesa o dano e cheio.
	var evaded := Combat.resolve_incoming(12.0, {"iframes": true, "parry": false, "blocking": false, "stamina": 100.0})
	check(float(evaded.damage) == 0.0 and String(evaded.outcome) == "evaded", "esquiva anula o dano")
	var parried := Combat.resolve_incoming(12.0, {"iframes": false, "parry": true, "blocking": true, "stamina": 100.0})
	check(float(parried.damage) == 0.0 and String(parried.outcome) == "parried", "parry anula o dano")
	var blocked := Combat.resolve_incoming(12.0, {"iframes": false, "parry": false, "blocking": true, "stamina": 100.0})
	check(float(blocked.damage) < 12.0 and float(blocked.stamina_cost) > 0.0, "bloqueio reduz e drena stamina")
	var broken := Combat.resolve_incoming(12.0, {"iframes": false, "parry": false, "blocking": true, "stamina": 5.0})
	check(String(broken.outcome) == "guard_break" and float(broken.damage) == 12.0, "sem stamina o bloqueio quebra")
	var hit := Combat.resolve_incoming(12.0, {"iframes": false, "parry": false, "blocking": false, "stamina": 100.0})
	check(float(hit.damage) == 12.0 and String(hit.outcome) == "hit", "sem defesa o dano e cheio")
	print("COMBAT_SOULS_SMOKE: ", failures, " failures")
	quit(1 if failures > 0 else 0)
