extends SceneTree

## Smoke test da Fase 9: aventura — quests, combate com animais, tigre
## com corpo, loop de decisão dos animais e zonas de perigo.
## Só dados — não carrega cena nem cria nó. Rodar no editor/CLI:
##   godot --headless -s res://tests/adventure_smoke.gd
## Segue o padrão de tests/animal_smoke.gd: conta falhas, imprime
## "ADVENTURE_SMOKE: N failures" e sai com 0 (ok) ou 1 (falha).

const Quests = preload("res://scripts/quests.gd")
const Combat = preload("res://scripts/ecosystem/combat.gd")
const Tiger = preload("res://scripts/ecosystem/tiger.gd")
const Species = preload("res://scripts/ecosystem/species.gd")
const Regions = preload("res://scripts/regions.gd")
const Visuals = preload("res://scripts/ecosystem/visuals.gd")
const AnimalArt = preload("res://scripts/ecosystem/animal_art.gd")

var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error("TEST FAILED: " + label)


func run() -> void:
	# 5 objetivos iniciais, em ordem, com eventos distintos.
	check(Quests.OBJECTIVES.size() == 16, "sao 16 objetivos (Fases 9, 11, 12, 13 e 14)")
	var state: Dictionary = Quests.initial_state()
	check(not Quests.is_complete(state), "nada feito no inicio")
	var done: Array = Quests.record(state, "chop")
	check(done == ["cut_tree"], "cortar 1 arvore conclui o 1o objetivo")
	check(Quests.record(state, "chop").is_empty(), "objetivo feito nao conclui 2x")
	done = Quests.record(state, "gather", 2)
	check(done.is_empty(), "colher 2 de 3 nao conclui")
	done = Quests.record(state, "gather", 5)
	check(done == ["gather_food"], "progresso corta no teto e conclui")
	check(int(state["progress"]["gather_food"]) == 3, "progresso nao passa do need")
	done = Quests.record(state, "fish")
	check(done == ["catch_fish"], "pescar conclui o 3o objetivo")
	done = Quests.record(state, "hunt")
	check(done == ["hunt_prey"], "cacar conclui o 4o objetivo")
	done = Quests.record(state, "tiger")
	check(done == ["tiger_hide"], "pele do tigre conclui o 5o objetivo")
	check(not Quests.is_complete(state), "5 feitos ainda nao completam as 16 missoes")
	# Fases 11-14: exploracao, doma, racas e gruta fecham o arco.
	Quests.record(state, "tame")
	Quests.record(state, "poi", 3)
	Quests.record(state, "mountain")
	Quests.record(state, "cave")
	check(Quests.record(state, "cave_deep") == ["cave_deep"], "fundo da gruta conclui a missao da Fase 14")
	check(Quests.record(state, "cave_return") == ["cave_return"], "voltar com o Cristal conclui a missao da Fase 14")
	Quests.record(state, "rare_return")
	Quests.record(state, "mount_poi")
	Quests.record(state, "mount_return")
	Quests.record(state, "meet_race")
	Quests.record(state, "learn_race")
	check(Quests.is_complete(state), "16 feitos = aventura completa")
	check(Quests.next_objectives(state).is_empty(), "nada pendente no fim")
	var fresh: Dictionary = Quests.initial_state()
	check(Quests.next_objectives(fresh).size() == 2, "painel mostra as 2 proximas")
	check(Quests.valid(fresh), "estado inicial e valido")
	var bad: Dictionary = {"progress": {"inventada": 1}, "done": []}
	check(not Quests.valid(bad), "objetivo inventado invalida o save")

	# Combate: soco < espada, tigre mais resistente que coelho.
	check(Combat.hit_damage(false) < Combat.hit_damage(true), "espada bate mais que soco")
	check(Combat.max_health("tiger") > Combat.max_health("rabbit"), "tigre aguenta mais que coelho")
	var rabbit: Dictionary = Species.create(1, "rabbit", 200, 0, false, Vector2(10, 10), 5)
	check(not Combat.hit_animal(rabbit, Combat.hit_damage(false)), "1 soco nao mata o coelho")
	check(Combat.hit_animal(rabbit, Combat.hit_damage(true)), "soco + espada matam o coelho")
	var tiger: Dictionary = Species.create(2, "tiger", 1000, 0, false, Vector2(20, 20), 5)
	check(not Combat.hit_animal(tiger, Combat.hit_damage(true)), "1 golpe de espada nao mata o tigre")
	check(Combat.attack_damage("tiger") > Combat.attack_damage("wolf"), "tigre morde mais que lobo")
	check(Combat.attack_damage("rabbit") == 0.0, "presa nao ataca o jogador")

	# Loot: carne conforme species.gd, couro e pele de tigre.
	var loot: Dictionary = Combat.loot_for("rabbit")
	check(int(loot.get("Carne", 0)) == 1, "coelho rende 1 carne")
	check(not loot.has("Couro"), "coelho nao rende couro")
	loot = Combat.loot_for("deer")
	check(int(loot.get("Carne", 0)) == 4 and int(loot.get("Couro", 0)) == 1, "cervo rende 4 carnes e 1 couro")
	loot = Combat.loot_for("tiger")
	check(int(loot.get("Carne", 0)) == 8, "tigre rende 8 carnes")
	check(int(loot.get("Pele de tigre", 0)) == 1, "tigre rende 1 pele de tigre")

	# Tigre: arte e tabelas existem — visuals.tick() nao quebra com ele.
	check(Visuals.SIZE.has("tiger"), "visuals tem SIZE do tigre")
	check(Visuals.RESPONSE.has("tiger"), "visuals tem RESPONSE do tigre")
	check(Visuals.STRIDE.has("tiger"), "visuals tem STRIDE do tigre")
	check(AnimalArt.PALETTE.has("tiger"), "animal_art tem paleta do tigre")
	var texture: Texture2D = AnimalArt.texture("tiger", 0, 2, "walk")
	check(texture != null, "textura do tigre gera sem erro")
	texture = AnimalArt.texture("tiger", 0, 1, "idle")
	check(texture != null, "textura do tigre em outro angulo gera sem erro")
	check(Species.DATA.has("tiger") and int(Species.DATA["tiger"]["cap"]) == 1, "teto do tigre continua 1")
	check(not Species.WILD.has("tiger"), "tigre nao e sorteado como selvagem comum")

	# Tigre: visita agenda spawn, morte/saida fecha o ciclo.
	var tiger_state: Dictionary = Tiger.initial_state()
	check(Tiger.should_visit(tiger_state, 30), "tigre deve visitar no dia 30")
	tiger_state["spawn_pending"] = true
	var closed: Dictionary = Tiger.record_attack(tiger_state, 30, true)
	check(int(closed.get("visit", 0)) == 1, "morte do tigre fecha a visita 1")
	check(not Tiger.should_visit(tiger_state, 31), "tigre nao volta no dia seguinte")

	# Zonas de perigo: vila segura, norte muito perigoso.
	check(Regions.danger_at(512.0, 533.0) == 0, "vila inicial e segura")
	check(Regions.danger_at(450.0, 150.0) == 3, "norte e muito perigoso")
	check(Regions.danger_at(682.0, 423.0) == 2, "floresta e perigosa")
	check(String(Regions.danger_label(3)) != "", "nivel 3 tem rotulo")

	print("ADVENTURE_SMOKE: ", failures, " failures")
	quit(0 if failures == 0 else 1)
