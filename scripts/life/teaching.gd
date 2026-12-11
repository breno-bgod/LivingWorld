extends RefCounted
## LivingWorld — Ensinar: o mestre ensina, o aluno aprende (Fase 4).
##
## Regra do plano (seções 5-6): 3 habilidades numa mesma biblioteca
## desbloqueiam Ensinar (fora do teto) + título de Mestre. Ensinar 10 NPCs
## dá o título de Ancião. Aprender com mestre é 2x mais rápido que
## aprender sozinho — aqui isso significa: o aluno aprende a habilidade
## na hora (1 sessão), e o professor ganha XP de ensino.
##
## Este módulo só opera sobre dicionários de pessoa. Não cria nó, não
## decide tarefa. O hook no jogo (docs/livingworld-fase4-mestre-ensinar.md)
## é: society.act() ganha o caso "teach", que chama teach_session() com
## o aluno em person.decision_target.

const Knowledge = preload("res://scripts/life/knowledge.gd")
const ActionLibrary = preload("res://scripts/life/action_library.gd")

## O professor pode ensinar esta habilidade a este aluno?
## Precisa: professor é mestre (tem "ensinar" desbloqueado), já aprendeu
## a habilidade, aluno ainda não a aprendeu e ainda cabe no teto dele.
static func can_teach(teacher: Dictionary, student: Dictionary, skill_id: String) -> Dictionary:
	Knowledge.ensure_knowledge(teacher)
	Knowledge.ensure_knowledge(student)
	if not Knowledge.is_unlocked(teacher, "ensinar"):
		return {"ok": false, "reason": "professor_nao_e_mestre"}
	var teacher_skills: Array = teacher["life"]["skills_learned"]
	if not teacher_skills.has(skill_id):
		return {"ok": false, "reason": "professor_nao_sabe"}
	var student_skills: Array = student["life"]["skills_learned"]
	if student_skills.has(skill_id):
		return {"ok": false, "reason": "aluno_ja_sabe"}
	if student_skills.size() >= Knowledge.MAX_SKILLS:
		return {"ok": false, "reason": "teto_de_conhecimento"}
	var action: Dictionary = ActionLibrary.get_action(skill_id)
	if action.is_empty():
		return {"ok": false, "reason": "acao_desconhecida"}
	return {"ok": true}


## Uma sessão de ensino. Devolve {"ok": bool, "reason": String,
## "elder": bool, "title": String}. Efeitos: aluno aprende a habilidade
## (a biblioteca dela abre para ele no nível 0, gatilho "foi_ensinado"),
## professor soma 1 aluno e pode virar Ancião.
static func teach_session(teacher: Dictionary, student: Dictionary, skill_id: String, day: int) -> Dictionary:
	var check: Dictionary = can_teach(teacher, student, skill_id)
	if not bool(check.get("ok", false)):
		return {"ok": false, "reason": String(check.get("reason", "")), "elder": false, "title": Knowledge.title_of(teacher)}
	var action: Dictionary = ActionLibrary.get_action(skill_id)
	var library: String = String(action.get("library", ""))
	# Gatilho "foi_ensinado": o aluno ganha acesso à biblioteca do professor.
	if not Knowledge.is_unlocked(student, library):
		Knowledge.unlock_library(student, library, 0)
	var learned: Dictionary = Knowledge.learn_skill(student, skill_id)
	if not bool(learned.get("ok", false)):
		return {"ok": false, "reason": String(learned.get("reason", "")), "elder": false, "title": Knowledge.title_of(teacher)}
	var elder_result: Dictionary = Knowledge.record_student(teacher)
	# Registra na crônica do aluno, se ele tiver biografia (mesmo padrão
	# usado por DecisionFilter.apply_trigger).
	if student.has("life") and student["life"].has("biography"):
		var Chronicle = load("res://scripts/life/chronicle.gd")
		Chronicle.record(student, day, "aula", "Aprendeu " + skill_id + " com " + String(teacher.get("name", "um mestre")) + ".")
	return {"ok": true, "reason": "aprendida", "elder": bool(elder_result.get("elder", false)), "title": Knowledge.title_of(teacher)}


## Primeira habilidade que este professor pode ensinar a este aluno.
## Devolve "" se não houver nenhuma.
static func choose_skill_to_teach(teacher: Dictionary, student: Dictionary) -> String:
	Knowledge.ensure_knowledge(teacher)
	Knowledge.ensure_knowledge(student)
	for skill_id in teacher["life"]["skills_learned"]:
		if bool(can_teach(teacher, student, String(skill_id)).get("ok", false)):
			return String(skill_id)
	return ""


## O professor tem alunos por perto? student_ids = ids de NPCs próximos.
## Devolve o id do primeiro aluno ensinável, ou -1.
static func find_student(teacher: Dictionary, people: Array, student_ids: Array) -> int:
	for student_id in student_ids:
		if int(student_id) < 0 or int(student_id) >= people.size():
			continue
		var student: Dictionary = people[int(student_id)]
		if not bool(student.get("alive", true)):
			continue
		if not choose_skill_to_teach(teacher, student).is_empty():
			return int(student_id)
	return -1
