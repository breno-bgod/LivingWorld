extends SceneTree
## Fase 12: smoke test de doma/montaria (so dados/funcoes puras de
## taming.gd + quests.gd — nao carrega cena nem cria no).
## Rodar: godot --headless -s res://tests/taming_smoke.gd
## Imprime "TAMING_SMOKE: N failures" e sai 0 (ok) ou 1.

const Taming = preload("res://scripts/ecosystem/taming.gd")
const Quests = preload("res://scripts/quests.gd")

var failures := 0


func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		print("FAIL: ", label)


func _init() -> void:
	# Tabela: cabra/cervo montaveis, galinha/coelho so companhia,
	# predadores fora.
	check(Taming.is_tameable("goat") and Taming.is_mountable("goat"), "cabra domavel e montavel")
	check(Taming.is_tameable("deer") and Taming.is_mountable("deer"), "cervo domavel e montavel")
	check(Taming.is_tameable("hen") and not Taming.is_mountable("hen"), "galinha so companhia")
	check(Taming.is_tameable("rabbit") and not Taming.is_mountable("rabbit"), "coelho so companhia")
	check(not Taming.is_tameable("wolf"), "lobo nao domavel nesta fase")
	check(not Taming.is_tameable("tiger"), "tigre nao domavel nesta fase")
	for kind in ["goat", "deer", "hen", "rabbit"]:
		check(not Taming.foods_for(kind).is_empty(), "especie tem comida: " + kind)
		check(Taming.feeds_needed(kind) >= 2, "domar exige paciencia: " + kind)
	# Gatilho: domar abre depois de colher ou cacar.
	check(not Taming.taming_unlocked(Quests.initial_state()), "domar fechado no comeco")
	var qs := Quests.initial_state()
	Quests.record(qs, "gather", 3)
	check(Taming.taming_unlocked(qs), "colher abre a doma")
	var qs2 := Quests.initial_state()
	Quests.record(qs2, "hunt", 1)
	check(Taming.taming_unlocked(qs2), "cacar abre a doma")
	# Matematica da oferta: fuga perde 1, acerto soma, teto doma.
	check(Taming.flee_chance("deer", 0, false) > Taming.flee_chance("deer", 0, true), "correr espanta mais")
	check(Taming.flee_chance("deer", 3, true) < Taming.flee_chance("deer", 0, true), "confianca reduz fuga")
	var fled := Taming.offer_result("goat", 2, true, 0.0)
	check(String(fled["outcome"]) == "fled" and int(fled["feeds"]) == 1, "fuga perde 1 de progresso")
	var fed := Taming.offer_result("goat", 1, true, 0.99)
	check(String(fed["outcome"]) == "fed" and int(fed["feeds"]) == 2, "oferta certa soma progresso")
	var tamed := Taming.offer_result("goat", 2, true, 0.99)
	check(String(tamed["outcome"]) == "tamed", "terceira oferta doma a cabra")
	var fled_zero := Taming.offer_result("hen", 0, true, 0.0)
	check(int(fled_zero["feeds"]) == 0, "progresso nunca fica negativo")
	# Comida certa na mochila.
	check(Taming.food_in_bag("deer", {"Maçã": 2}) == "Maçã", "acha comida do cervo")
	check(Taming.food_in_bag("deer", {"Carne": 5}) == "", "carne nao doma cervo")
	check(Taming.food_in_bag("goat", {}) == "", "mochila vazia sem comida")
	# Domar marca a ficha: nome sem numero, domestic, montavel.
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var animal := {"kind": "goat", "age": 400, "domestic": false}
	check(Taming.can_offer(animal, 0), "cabra adulta selvagem aceita oferta")
	Taming.apply_tame(animal, rng)
	check(Taming.is_tamed(animal) and bool(animal["domestic"]), "domada vira domestic")
	check(String(animal["tame_name"]) != "" and not String(animal["tame_name"]).right(1).is_valid_int(), "nome sem numero")
	check(not Taming.can_offer(animal, 0), "domada nao recebe oferta de novo")
	var young := {"kind": "deer", "age": 10, "domestic": false}
	check(not Taming.can_offer(young, 0), "filhote nao e domavel nesta fase")
	# Montaria: velocidade, folego, queda por dano.
	var state := Taming.initial_state()
	check(Taming.can_mount(animal, state), "cabra domada pode montar")
	check(Taming.mount_speed("deer", false, 100.0) > 2.0, "trote mais rapido que andar a pe")
	check(Taming.mount_speed("deer", true, 100.0) > Taming.mount_speed("deer", false, 100.0), "galope mais rapido que trote")
	check(Taming.mount_speed("deer", true, 0.0) == Taming.mount_speed("deer", false, 0.0), "sem folego volta ao trote")
	check(Taming.advance_mount_stamina("deer", 50.0, true, 1.0) < 50.0, "galope drena folego")
	check(Taming.advance_mount_stamina("deer", 50.0, false, 1.0) > 50.0, "trote recupera folego")
	check(Taming.should_dismount(1.0) and not Taming.should_dismount(0.0), "dano derruba da montaria")
	state["mounted_id"] = 7
	check(not Taming.can_mount(animal, state), "nao monta em dois ao mesmo tempo")
	# Companhia: seguir, esperar, teleporte de coleira.
	var ft := Taming.follow_target(Vector2(0, 0), Vector2(10, 0), Vector2(-2.4, 0), "follow")
	check(not ft.is_empty() and not bool(ft["teleport"]), "segue a distancia normal")
	check(Taming.follow_target(Vector2(0, 0), Vector2(10, 0), Vector2(-2.4, 0), "wait").is_empty(), "esperar nao move")
	check(Taming.follow_target(Vector2(7.6, 0), Vector2(10, 0), Vector2(-2.4, 0), "follow").is_empty(), "perto o bastante fica")
	var far := Taming.follow_target(Vector2(0, 0), Vector2(80, 0), Vector2(-2.4, 0), "follow")
	check(bool(far.get("teleport", false)), "longe demais alcanca por coleira")
	# Save: estado valido, antigo sem campo, invalido rejeitado.
	check(Taming.valid(Taming.initial_state()), "estado inicial valido")
	check(not Taming.valid({"mounted_id": "x"}), "estado invalido rejeitado")
	check(not Taming.valid({"mounted_id": -1, "follow_mode": "voar", "mount_stamina": 50.0, "remount_cooldown": 0.0}), "modo invalido rejeitado")
	# Saneamento de ficha vinda do save.
	var broken := {"kind": "wolf", "tamed": true, "mounted": true}
	Taming.sanitize_animal(broken)
	check(not bool(broken["tamed"]) and not bool(broken["mounted"]), "lobo domado no save volta a selvagem")
	var good := {"kind": "deer", "tamed": true, "tame_name": 5, "mounted": "sim"}
	Taming.sanitize_animal(good)
	check(bool(good["tamed"]) and bool(good["domestic"]), "cervo domado saneado mantem doma")
	check(String(good["tame_name"]) == "" and not bool(good["mounted"]), "campos errados ganham padrao")
	# Missoes da fase existem e o total fecha em 12.
	check(Quests.OBJECTIVES.size() == 16, "total de missoes e 16")
	for quest_id in ["tame_first", "mount_poi", "mount_return"]:
		check(not Quests.objective_by_id(quest_id).is_empty(), "missao existe: " + quest_id)
	var qs3 := Quests.initial_state()
	check(Quests.record(qs3, "tame", 1).has("tame_first"), "evento tame fecha a missao")
	check(Quests.record(qs3, "mount_poi", 1).has("mount_poi"), "evento mount_poi fecha a missao")
	check(Quests.record(qs3, "mount_return", 1).has("mount_return"), "evento mount_return fecha a missao")
	print("TAMING_SMOKE: %d failures" % failures)
	quit(0 if failures == 0 else 1)
