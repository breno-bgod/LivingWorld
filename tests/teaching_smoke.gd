extends SceneTree

## Smoke test da Fase 4: migração v1->v2, ensinar, mestre e ponte de decisão.
## Só dados — não carrega cena nem cria nó. Rodar no editor/CLI:
##   godot --headless -s res://tests/teaching_smoke.gd
## Segue o padrão de tests/knowledge_smoke.gd: conta falhas, imprime
## "TEACHING_SMOKE: N failures" e sai com 0 (ok) ou 1 (falha).

const Knowledge = preload("res://scripts/life/knowledge.gd")
const Teaching = preload("res://scripts/life/teaching.gd")
const Migration = preload("res://scripts/life/profile_migration.gd")
const Bridge = preload("res://scripts/life/decision_bridge.gd")
const DecisionFilter = preload("res://scripts/life/decision_filter.gd")

var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error("TEST FAILED: " + label)


func make_person(person_id: int, person_name: String) -> Dictionary:
	return {
		"id": person_id, "name": person_name, "age": 30.0, "hunger": 10.0,
		"career": "morador", "partner": -1, "ill": false, "alive": true,
		"home": Vector3.ZERO,
		"life": {
			"version": 1, "biography": [], "known": {},
			"traits": {"courage": 0.5, "curiosity": 0.5}, "skills": {},
			"goals": [], "region_id": "central",
		},
	}


func make_master() -> Dictionary:
	var master := make_person(0, "Ana Ribeiro")
	Knowledge.ensure_knowledge(master)
	Knowledge.learn_skill(master, "beber_agua")
	Knowledge.learn_skill(master, "comer")
	Knowledge.learn_skill(master, "colher_fruta")
	return master


func run() -> void:
	# Migração v1 -> v2 preserva tudo e só adiciona os campos novos.
	var old := make_person(1, "Bento Silva")
	old["life"]["traits"]["ambition"] = 0.7
	var migrated: Dictionary = Migration.migrate_person(old)
	check(bool(migrated.get("migrated", false)), "v1 migra para v3")
	check(int(migrated.get("from_version", 0)) == 1, "migracao parte da v1")
	check(Migration.version_of(old) == 3, "versao vira 3 apos migrar (Fase 13)")
	check(float(old["life"]["traits"]["ambition"]) == 0.7, "migracao preserva traits")
	check(String(old["life"]["region_id"]) == "central", "migracao preserva region_id")
	check(Knowledge.is_unlocked(old, "sobrevivencia"), "migrado tem sobrevivencia aberta")
	var again: Dictionary = Migration.migrate_person(old)
	check(not bool(again.get("migrated", false)), "v3 nao migra de novo")

	# Ensinar: mestre ensina, aluno aprende, professor soma aluno.
	var master := make_master()
	check(Knowledge.title_of(master) == "Mestre Sobrevivente", "mestre de sobrevivencia")
	check(Knowledge.is_unlocked(master, "ensinar"), "mestre desbloqueia ensinar")
	var student := make_person(2, "Clara Costa")
	var cant := Teaching.can_teach(student, master, "comer")
	check(not bool(cant.get("ok", false)), "aluno nao pode ensinar o mestre")
	var session: Dictionary = Teaching.teach_session(master, student, "comer", 20)
	check(bool(session.get("ok", false)), "sessao de ensino funciona")
	check(student["life"]["skills_learned"].has("comer"), "aluno aprendeu comer")
	check(int(master["life"]["students_taught"]) == 1, "professor soma 1 aluno")
	var skill := Teaching.choose_skill_to_teach(master, student)
	check(skill == "beber_agua" or skill == "colher_fruta", "professor escolhe outra habilidade para o mesmo aluno")
	var repeat: Dictionary = Teaching.teach_session(master, student, "comer", 21)
	check(not bool(repeat.get("ok", false)), "nao ensina a mesma habilidade duas vezes")

	# Ancião: ensinar 10 alunos.
	var elder_master := make_master()
	for i in range(10):
		var pupil := make_person(100 + i, "Aluno " + str(i))
		Teaching.teach_session(elder_master, pupil, "comer", 30 + i)
	check(Knowledge.title_of(elder_master) == "Ancião", "ensinar 10 vira anciao")

	# Ponte de decisão: tarefa de biblioteca trancada é vetada.
	var person := make_person(3, "Davi Lago")
	Knowledge.ensure_knowledge(person)
	check(not Bridge.task_allowed(person, "avoid_player"), "fugir vetado com armas_brancas trancada")
	check(Bridge.task_allowed(person, "eat"), "comer permitido com sobrevivencia aberta")
	check(Bridge.library_for_task("farm") == "agricultura", "farm mapeia para agricultura")
	check(Bridge.library_for_task("teach") == "ensinar", "teach mapeia para ensinar")
	DecisionFilter.apply_trigger(person, "foi_roubado", 5)
	check(Bridge.task_allowed(person, "avoid_player"), "fugir permitido apos gatilho")
	var offer: Dictionary = Bridge.teach_offer(master, person, 3)
	check(String(offer.get("task", "")) == "teach", "mestre oferece ensinar")
	check(int(offer.get("target", -1)) == 3, "oferta de ensino aponta para o aluno")

	print("TEACHING_SMOKE: ", failures, " failures")
	quit(0 if failures == 0 else 1)
