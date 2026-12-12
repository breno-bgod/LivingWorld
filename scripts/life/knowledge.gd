extends RefCounted
## LivingWorld — Conhecimento do NPC: bibliotecas, XP, teto e mestre (Fase 3).
##
## Tudo por gatilho, ninguém nasce sabendo tudo. A ficha do NPC ganha:
##   life["unlocked_libraries"]: Array[String] — bibliotecas abertas.
##   life["library_levels"]: Dictionary {biblioteca: nível 0-5}.
##   life["library_xp"]: Dictionary {biblioteca: xp para o próximo nível}.
##   life["skills_learned"]: Array[String] — ids de ações da
##     action_library.gd que o NPC aprendeu (ex.: "pescar", "fugir").
##   life["title"]: String — "" ou "Mestre em Artes Marciais", "Ancião"...
##   life["students_taught"]: int — quantos NPCs este NPC já ensinou.
##
## Regras (plano, seções 4-6):
##   - Começa só com sobrevivência, trabalho e social (ActionLibrary).
##   - Teto: 3 habilidades. Para aprender a 4ª, precisa abandonar uma
##     (vira memória) ou virar mestre.
##   - 3 habilidades numa mesma biblioteca desbloqueiam Ensinar + título
##     de Mestre. Ensinar 10 NPCs dá o título de Ancião.
## Este módulo só opera sobre person["life"] — não cria nó, não decide
## tarefa. A ligação com resident_mind.decide é o hook da Fase 3
## (docs/livingworld-fase3-gatilhos.md).

const ActionLibrary = preload("res://scripts/life/action_library.gd")
const Triggers = preload("res://scripts/life/triggers.gd")
const Races = preload("res://scripts/life/races.gd")

const MAX_SKILLS := 3
const XP_PER_LEVEL := 25
const TEACH_SKILLS_REQUIRED := 3
const TEACH_STUDENTS_FOR_ELDER := 10


static func ensure_knowledge(person: Dictionary) -> void:
	if not person.has("life"):
		person["life"] = {}
	var life: Dictionary = person["life"]
	if not life.has("unlocked_libraries"):
		life["unlocked_libraries"] = ActionLibrary.START_UNLOCKED.duplicate()
		# Fase 13: a raça dá UMA biblioteca inicial no nível 0.
		# O resto continua trancado até o gatilho — ninguém nasce
		# sabendo tudo, e o teto de 3 habilidades não muda.
		var starting: String = Races.starting_library(Races.race_of_person(person))
		if starting != "" and not life["unlocked_libraries"].has(starting):
			life["unlocked_libraries"].append(starting)
	if not life.has("library_levels"):
		var levels := {}
		for library in life["unlocked_libraries"]:
			levels[library] = 0
		life["library_levels"] = levels
	if not life.has("library_xp"):
		life["library_xp"] = {}
	if not life.has("skills_learned"):
		life["skills_learned"] = []
	if not life.has("title"):
		life["title"] = ""
	if not life.has("students_taught"):
		life["students_taught"] = 0


static func is_unlocked(person: Dictionary, library: String) -> bool:
	ensure_knowledge(person)
	var unlocked: Array = person["life"]["unlocked_libraries"]
	return unlocked.has(library)


## Abre uma biblioteca no nível dado. Devolve false se já estava aberta.
static func unlock_library(person: Dictionary, library: String, level: int = 0) -> bool:
	ensure_knowledge(person)
	var life: Dictionary = person["life"]
	var unlocked: Array = life["unlocked_libraries"]
	if unlocked.has(library):
		return false
	unlocked.append(library)
	var levels: Dictionary = life["library_levels"]
	levels[library] = maxi(0, level)
	return true


## Soma XP numa biblioteca; a cada XP_PER_LEVEL sobe 1 nível.
## Devolve true se o nível subiu.
static func add_xp(person: Dictionary, library: String, amount: int) -> bool:
	ensure_knowledge(person)
	var life: Dictionary = person["life"]
	var xp: Dictionary = life["library_xp"]
	var levels: Dictionary = life["library_levels"]
	# Fase 13: afinidade racial acelera o XP em 1–2 bibliotecas.
	var gained: int = maxi(1, roundi(float(amount) * Races.xp_multiplier(person, library))) if amount > 0 else amount
	var total: int = int(xp.get(library, 0)) + gained
	var leveled := false
	while total >= XP_PER_LEVEL:
		total -= XP_PER_LEVEL
		levels[library] = int(levels.get(library, 0)) + 1
		leveled = true
	xp[library] = total
	return leveled


## Aprender uma habilidade (id de ação da action_library.gd).
## Respeita o teto de MAX_SKILLS. Devolve {"ok": bool, "reason": String,
## "master": bool, "title": String}.
static func learn_skill(person: Dictionary, skill_id: String) -> Dictionary:
	ensure_knowledge(person)
	var life: Dictionary = person["life"]
	var learned: Array = life["skills_learned"]
	if learned.has(skill_id):
		return {"ok": true, "reason": "ja_aprendida", "master": false, "title": String(life["title"])}
	if learned.size() >= MAX_SKILLS:
		return {"ok": false, "reason": "teto_de_conhecimento", "master": false, "title": String(life["title"])}
	var action: Dictionary = ActionLibrary.get_action(skill_id)
	if action.is_empty():
		return {"ok": false, "reason": "acao_desconhecida", "master": false, "title": String(life["title"])}
	var library: String = String(action.get("library", ""))
	if not is_unlocked(person, library):
		return {"ok": false, "reason": "biblioteca_trancada", "master": false, "title": String(life["title"])}
	learned.append(skill_id)
	add_xp(person, library, XP_PER_LEVEL)
	var master: Dictionary = check_master(person)
	return {"ok": true, "reason": "aprendida", "master": bool(master.get("master", false)), "title": String(life["title"])}


## 3 habilidades numa mesma biblioteca = Mestre: desbloqueia Ensinar
## (fora do teto) e grava o título. Devolve {"master": bool, ...}.
static func check_master(person: Dictionary) -> Dictionary:
	ensure_knowledge(person)
	var life: Dictionary = person["life"]
	var learned: Array = life["skills_learned"]
	var counts := {}
	for skill_id in learned:
		var action: Dictionary = ActionLibrary.get_action(String(skill_id))
		if action.is_empty():
			continue
		var library: String = String(action.get("library", ""))
		counts[library] = int(counts.get(library, 0)) + 1
	for library in counts.keys():
		if int(counts[library]) < TEACH_SKILLS_REQUIRED:
			continue
		if is_unlocked(person, "ensinar"):
			return {"master": false, "reason": "ja_e_mestre"}
		unlock_library(person, "ensinar", 0)
		life["title"] = Triggers.master_title(library)
		return {"master": true, "library": library, "title": String(life["title"])}
	return {"master": false}


## O mestre ensinou mais um NPC. Com 10 alunos, vira Ancião.
static func record_student(person: Dictionary) -> Dictionary:
	ensure_knowledge(person)
	var life: Dictionary = person["life"]
	life["students_taught"] = int(life.get("students_taught", 0)) + 1
	if int(life["students_taught"]) >= TEACH_STUDENTS_FOR_ELDER and String(life["title"]) != "Ancião":
		life["title"] = "Ancião"
		return {"elder": true, "title": "Ancião"}
	return {"elder": false, "title": String(life["title"])}


static func title_of(person: Dictionary) -> String:
	ensure_knowledge(person)
	return String(person["life"].get("title", ""))
