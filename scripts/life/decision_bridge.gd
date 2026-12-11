extends RefCounted
## LivingWorld — Ponte entre resident_mind.decide() e as bibliotecas (Fase 4).
##
## O decide() atual (scripts/resident_mind.gd, 111 linhas, verificado)
## devolve UMA única melhor oferta: {"task", "score", "reason", "target"}.
## Ele não sabe nada de bibliotecas. Esta ponte roda DEPOIS dele:
##   1. descobre a biblioteca da tarefa vencedora (tabela abaixo);
##   2. se a biblioteca está trancada para este NPC, a tarefa é vetada e
##      o NPC volta a vagar — nunca faz algo que não aprendeu;
##   3. se o NPC é mestre, oferece a tarefa "teach" (ver teaching.gd).
##
## A tarefa "teach" ainda não existe em society.act() — o hook da Fase 4
## (docs/livingworld-fase4-mestre-ensinar.md) adiciona o caso "teach" lá.
## Até o hook ser aplicado, teach_offer() só é usada pelo teste e por
## quem chamar a ponte explicitamente.

const Knowledge = preload("res://scripts/life/knowledge.gd")
const DecisionFilter = preload("res://scripts/life/decision_filter.gd")

# Tarefa do decide() -> biblioteca que a permite. Tarefas de trabalho e
# de sobrevivência usam as bibliotecas que já começam abertas, então o
# filtro quase nunca veta o jogo atual — ele só passa a valer quando
# entram tarefas de bibliotecas trancadas (ex.: lutar, cozinhar, curar).
const TASK_LIBRARY: Dictionary = {
	"wander": "sobrevivencia",
	"rest": "sobrevivencia",
	"eat": "sobrevivencia",
	"shelter": "sobrevivencia",
	"fish": "sobrevivencia",
	"wood": "trabalho",
	"haul_logs": "trabalho",
	"haul_food": "trabalho",
	"saw": "trabalho",
	"site": "trabalho",
	"farm": "agricultura",
	"family": "social",
	"visit_family": "social",
	"leisure": "social",
	"study": "social",
	"socialize": "social",
	"care_child": "social",
	"play": "social",
	"lesson": "social",
	"thank_player": "social",
	"avoid_player": "armas_brancas",
	"teach": "ensinar",
}


static func library_for_task(task: String) -> String:
	return String(TASK_LIBRARY.get(task, "sobrevivencia"))


## A tarefa vencedora é permitida para este NPC?
static func task_allowed(person: Dictionary, task: String) -> bool:
	return Knowledge.is_unlocked(person, library_for_task(task))


## Roda o decide() e veta o resultado se a biblioteca estiver trancada.
## mind = a instância de ResidentMind (tem o método decide()).
## Devolve o resultado do decide(), ou um "wander" de segurança.
static func filtered_decide(mind, person: Dictionary, village, hour: float, observer: Vector3, storm: float, sawyer: int) -> Dictionary:
	var result: Dictionary = mind.decide(person, village, hour, observer, storm, sawyer)
	if task_allowed(person, String(result.get("task", "wander"))):
		return result
	return {
		"task": "wander",
		"score": 10.0,
		"reason": "Ainda não aprendi a fazer isso.",
		"target": -1,
	}


## Oferta de ensino: o mestre ensina o aluno. Devolve {} se não der.
## student = dicionário do aluno; o chamador resolve o id para target.
static func teach_offer(teacher: Dictionary, student: Dictionary, student_id: int) -> Dictionary:
	var Teaching = load("res://scripts/life/teaching.gd")
	var skill: String = Teaching.choose_skill_to_teach(teacher, student)
	if skill.is_empty():
		return {}
	return {
		"task": "teach",
		"score": 60.0,
		"reason": "Vou ensinar " + skill + " para " + String(student.get("name", "um morador")) + ".",
		"target": student_id,
		"skill": skill,
	}
