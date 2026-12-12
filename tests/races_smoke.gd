extends SceneTree
## Fase 13: smoke test de raças (só dados/funções puras de races.gd,
## name_generator.gd, knowledge.gd, profile_migration.gd e quests.gd —
## não carrega cena nem cria nó).
## Rodar: godot --headless -s res://tests/races_smoke.gd
## Imprime "RACES_SMOKE: N failures" e sai 0 (ok) ou 1.

const Races = preload("res://scripts/life/races.gd")
const NameGenerator = preload("res://scripts/life/name_generator.gd")
const Knowledge = preload("res://scripts/life/knowledge.gd")
const ProfileMigration = preload("res://scripts/life/profile_migration.gd")
const PlayerProfile = preload("res://scripts/life/player_profile.gd")
const Quests = preload("res://scripts/quests.gd")

var failures := 0


func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		print("FAIL: ", label)


func _init() -> void:
	# Tabela: 3 raças, humano é o padrão e o save antigo cai nele.
	check(Races.IDS.size() == 3, "tres racas")
	check(Races.sanitize("elf") == "elf", "elfo conhecido")
	check(Races.sanitize("desconhecida") == "human", "raca desconhecida vira humano")
	check(Races.sanitize(null) == "human", "sem raca vira humano")
	check(not Races.is_known(""), "vazio nao e raca")
	# Equilíbrio: ninguém domina — cada raça ganha num eixo e perde noutro.
	check(Races.modifier("elf", "speed") > 1.0 and Races.modifier("elf", "damage_taken") > 1.0, "elfo rapido e fragil")
	check(Races.modifier("dwarf", "speed") < 1.0 and Races.modifier("dwarf", "damage_taken") < 1.0, "anao lento e resistente")
	check(Races.modifier("dwarf", "carry") > Races.modifier("elf", "carry"), "anao carrega mais que elfo")
	check(Races.modifier("human", "speed") == 1.0 and Races.modifier("human", "damage_taken") == 1.0, "humano e o meio-termo")
	for race_id in Races.IDS:
		for key in ["speed", "stamina", "carry", "health_regen", "damage_dealt", "damage_taken"]:
			var value := Races.modifier(race_id, key)
			check(value >= 0.8 and value <= 1.25, "modificador pequeno: %s/%s" % [race_id, key])
	# Proporções: elfo alto/esguio, anão baixo/largo.
	check(Races.modifier("elf", "height") > 1.0 and Races.modifier("elf", "width") < 1.0, "elfo alto e esguio")
	check(Races.modifier("dwarf", "height") < 1.0 and Races.modifier("dwarf", "width") > 1.0, "anao baixo e largo")
	check(String(Races.data_of("elf").get("feature", "")) == "ears", "elfo tem orelhas")
	check(String(Races.data_of("dwarf").get("feature", "")) == "beard", "anao tem barba")
	# Fôlego da raça sobre a base do combate Souls.
	check(Races.stamina_max("human", 100.0) == 100.0, "folego humano = base")
	check(Races.stamina_max("dwarf", 100.0) > 100.0, "folego anao maior")
	# Afinidade de zona.
	check(Races.zone_drain("elf", "floresta") < 1.0, "elfo rende na floresta")
	check(Races.zone_drain("elf", "central") == 1.0, "elfo sem bonus no centro")
	check(Races.zone_drain("dwarf", "montanha") < 1.0, "anao rende na montanha")
	# Conhecimento: uma biblioteca inicial por raça, resto trancado.
	for race_id in Races.IDS:
		var person := {"race_id": race_id, "life": {}}
		Knowledge.ensure_knowledge(person)
		check(Knowledge.is_unlocked(person, Races.starting_library(race_id)), "biblioteca inicial aberta: " + race_id)
		check(not Knowledge.is_unlocked(person, "ensinar"), "ensinar continua trancado: " + race_id)
		check(int(person["life"]["skills_learned"].size()) == 0, "ninguem nasce sabendo habilidade: " + race_id)
	# Afinidade de XP: elfo aprende agricultura mais rápido.
	var elf := {"race_id": "elf", "life": {}}
	Knowledge.ensure_knowledge(elf)
	check(Races.xp_multiplier(elf, "agricultura") > 1.0, "elfo tem afinidade com agricultura")
	check(Races.xp_multiplier(elf, "comercio") == 1.0, "elfo sem afinidade com comercio")
	var human := {"race_id": "human", "life": {}}
	Knowledge.ensure_knowledge(human)
	Knowledge.add_xp(elf, "agricultura", 20)
	Knowledge.add_xp(human, "agricultura", 20)
	var elf_progress: int = int(elf["life"]["library_levels"].get("agricultura", 0)) * Knowledge.XP_PER_LEVEL + int(elf["life"]["library_xp"]["agricultura"])
	var human_progress: int = int(human["life"]["library_levels"].get("agricultura", 0)) * Knowledge.XP_PER_LEVEL + int(human["life"]["library_xp"]["agricultura"])
	check(elf_progress > human_progress, "XP de afinidade rende mais")
	# Distribuição por região: floresta puxa elfo, montanha puxa anão.
	var rng := RandomNumberGenerator.new()
	rng.seed = 1234
	var forest_elves := 0
	var mountain_dwarves := 0
	var central_humans := 0
	for i in range(300):
		if Races.roll_for_region(rng, "floresta") == "elf":
			forest_elves += 1
		if Races.roll_for_region(rng, "montanha") == "dwarf":
			mountain_dwarves += 1
		if Races.roll_for_region(rng, "central") == "human":
			central_humans += 1
	check(forest_elves > 120, "floresta e maioria elfa")
	check(mountain_dwarves > 120, "montanha e maioria ana")
	check(central_humans > 120, "centro e maioria humano")
	# Herança: mesma raça dos pais; pais diferentes, um dos dois.
	check(Races.inherit(rng, ["elf", "elf"], "central") == "elf", "filho de elfos e elfo")
	var mixed_ok := true
	for i in range(50):
		if Races.inherit(rng, ["elf", "dwarf"], "central") not in ["elf", "dwarf"]:
			mixed_ok = false
	check(mixed_ok, "filho misto herda de um dos pais")
	check(Races.inherit(rng, [], "montanha") in Races.IDS, "sem pais sorteia pela regiao")
	# Nomes: sabor da raça, nome + sobrenome, sem número.
	for race_id in Races.IDS:
		var full := NameGenerator.full_name_race(rng, "central", race_id)
		check(full.contains(" ") and not full.right(1).is_valid_int(), "nome completo sem numero: " + race_id)
	check(NameGenerator.first_name_for_race(rng, "elf") in NameGenerator.FIRST_NAMES_BY_RACE["elf"], "nome elfo vem da lista elfa")
	check(NameGenerator.first_name_for_race(rng, "human") in NameGenerator.FIRST_NAMES, "nome humano vem da lista geral")
	# Migração v2 -> v3: raça saneada e biblioteca inicial aberta.
	var old := {"race_id": "elf", "life": {"version": 2, "unlocked_libraries": ["sobrevivencia", "trabalho", "social"], "library_levels": {"sobrevivencia": 0, "trabalho": 0, "social": 0}, "library_xp": {}, "skills_learned": [], "title": "", "students_taught": 0}}
	var migrated := ProfileMigration.migrate_person(old)
	check(bool(migrated["migrated"]) and int(old["life"]["version"]) == 3, "migra para v3")
	check(Knowledge.is_unlocked(old, "agricultura"), "migracao abre biblioteca da raca")
	var no_race := {"life": {"version": 2}}
	ProfileMigration.migrate_person(no_race)
	check(String(no_race["race_id"]) == "human", "save sem raca vira humano")
	var bad_race := {"race_id": "dragao", "life": {"version": 2}}
	ProfileMigration.migrate_person(bad_race)
	check(String(bad_race["race_id"]) == "human", "raca invalida vira humano")
	# Perfil do jogador: raça no criador, save antigo continua válido.
	var blank := PlayerProfile.blank()
	check(PlayerProfile.valid(blank), "perfil novo valido")
	check(PlayerProfile.race_id(blank) == "human", "perfil novo comeca humano")
	blank["race"] = 2
	check(PlayerProfile.valid(blank) and PlayerProfile.race_id(blank) == "dwarf", "perfil anao valido")
	var legacy := PlayerProfile.blank()
	legacy.erase("race")
	check(PlayerProfile.valid(legacy) and PlayerProfile.race_id(legacy) == "human", "perfil antigo sem raca valido")
	var invalid := PlayerProfile.blank()
	invalid["race"] = 9
	check(not PlayerProfile.valid(invalid), "raca fora da lista invalida")
	# Descrição honesta mostra números.
	check(Races.describe("elf").contains("+12%"), "descricao mostra velocidade do elfo")
	check(Races.describe("dwarf").contains("Armas brancas"), "descricao mostra biblioteca do anao")
	# Missões de raças: eventos fecham as duas novas (total 14).
	check(Quests.OBJECTIVES.size() == 16, "sao 16 objetivos")
	var qs := Quests.initial_state()
	Quests.record(qs, "meet_race", 1)
	Quests.record(qs, "learn_race", 1)
	check("meet_other_race" in qs["done"] and "learn_other_race" in qs["done"], "missoes de raca concluem")
	print("RACES_SMOKE: %d failures" % failures)
	quit(1 if failures > 0 else 0)
