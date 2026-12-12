extends RefCounted
## LivingWorld — Migração da ficha do NPC v1 -> v2 (Fase 4).
##
## Problema (verificado em scripts/life/profile.gd): Profile.ensure()
## retorna cedo quando person.life.version == 1, então um NPC de um save
## antigo nunca ganharia os campos de conhecimento da Fase 3
## (unlocked_libraries, library_levels, skills_learned, title...).
##
## Solução: rodar migrate_person() DEPOIS de Profile.ensure() — no
## register() de scripts/life/engine.gd (Fase 8). Antes, ensure()
## recriava a ficha do zero quando version != 1 e apagava a migração;
## e ensure() agora retorna cedo também para version >= 2, então
## registrar de novo não apaga os campos de conhecimento. A migração
## só ADICIONA os campos que faltam e sobe version para 2. Nada do
## que já existe (traits, region_id, goals, biography, contacts,
## skills) é apagado ou sobrescrito.

const Knowledge = preload("res://scripts/life/knowledge.gd")
const Races = preload("res://scripts/life/races.gd")

const CURRENT_VERSION := 3


## Migra uma pessoa. Devolve {"migrated": bool, "from_version": int}.
static func migrate_person(person: Dictionary) -> Dictionary:
	if not person.has("life") or not (person["life"] is Dictionary):
		person["life"] = {"version": 1}
	var life: Dictionary = person["life"]
	var from_version: int = int(life.get("version", 0))
	if from_version >= CURRENT_VERSION:
		Knowledge.ensure_knowledge(person)
		return {"migrated": false, "from_version": from_version}
	# Fase 13 (v2 -> v3): raça saneada (ausente/desconhecida = humano)
	# e biblioteca inicial da raça aberta no nível 0, se ainda não.
	person["race_id"] = Races.sanitize(person.get("race_id", "human"))
	# Garante os campos de conhecimento sem tocar no resto da ficha.
	Knowledge.ensure_knowledge(person)
	Knowledge.unlock_library(person, Races.starting_library(person["race_id"]), 0)
	life["version"] = CURRENT_VERSION
	return {"migrated": true, "from_version": from_version}


## Migra todos os moradores de uma vila. Devolve {"migrated": int, "total": int}.
static func migrate_people(people: Array) -> Dictionary:
	var migrated := 0
	for person in people:
		if person is Dictionary:
			if bool(migrate_person(person).get("migrated", false)):
				migrated += 1
	return {"migrated": migrated, "total": people.size()}


## Versão da ficha de uma pessoa (0 = sem ficha, 1 = antiga, 2 = conhecimento, 3 = raças).
static func version_of(person: Dictionary) -> int:
	if not person.has("life") or not (person["life"] is Dictionary):
		return 0
	return int(person["life"].get("version", 0))
