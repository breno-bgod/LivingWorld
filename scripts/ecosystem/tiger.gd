extends RefCounted
## LivingWorld — O tigre: ameaça que volta e empurra a vila a aprender (Fase 5).
##
## O tigre ainda não existe como animal no jogo (species.gd só tem coelho,
## cervo, lobo, cabra e galinha). Este módulo é o agendador da escalada:
## ele diz QUANDO o tigre volta e O QUE a vila precisa ter aprendido até lá.
## A vila guarda o estado num dicionário simples:
##   {"tiger_visits": int, "last_tiger_day": int, "weapons_level": int,
##    "survived_attacks": int}
##
## Escalada (plano, seção 8):
##   visita 1: mãos e paus ......... desbloqueia Armas Brancas nível 0
##   visita 2: espadas ............. Armas Brancas nível 2
##   visita 3: escudos ............. Armas Brancas nível 3
##   visita 4+: arma de fogo/magia . Armas Brancas nível 4
## Cada visita é um capítulo da história daquela vila — nenhuma outra vila
## vive a mesma escalada, porque nenhuma passou pelos mesmos gatilhos.

const VISIT_INTERVAL_DAYS := 30
const STAGE_NAMES: Array[String] = [
	"mãos e paus",
	"espadas",
	"escudos",
	"arma de fogo ou magia",
]
const STAGE_WEAPON_LEVELS: Array[int] = [0, 2, 3, 4]


## Estado inicial da vila em relação ao tigre.
static func initial_state() -> Dictionary:
	return {"tiger_visits": 0, "last_tiger_day": 0, "weapons_level": 0, "survived_attacks": 0}


## Já passou tempo bastante para o tigre voltar? (30 dias desde a última visita.)
static func should_visit(state: Dictionary, day: int) -> bool:
	return day - maxi(0, int(state.get("last_tiger_day", 0))) >= VISIT_INTERVAL_DAYS


## Nível de defesa que a vila precisa ter na visita número visit_count (1 = primeira).
static func stage_for_visit(visit_count: int) -> int:
	return mini(visit_count - 1, STAGE_NAMES.size() - 1)


static func stage_name(stage: int) -> String:
	return STAGE_NAMES[clampi(stage, 0, STAGE_NAMES.size() - 1)]


static func weapon_level_for_stage(stage: int) -> int:
	return STAGE_WEAPON_LEVELS[clampi(stage, 0, STAGE_WEAPON_LEVELS.size() - 1)]


## Registra um ataque. survived = a vila sobreviveu. Devolve o que a visita
## desbloqueia para a vila: {"visit": n, "stage": n, "stage_name": "...",
## "unlock_library": "armas_brancas", "unlock_level": n, "survived": bool}.
static func record_attack(state: Dictionary, day: int, survived: bool) -> Dictionary:
	var visits: int = int(state.get("tiger_visits", 0)) + 1
	state["tiger_visits"] = visits
	state["last_tiger_day"] = day
	if survived:
		state["survived_attacks"] = int(state.get("survived_attacks", 0)) + 1
	var stage: int = stage_for_visit(visits)
	state["weapons_level"] = maxi(int(state.get("weapons_level", 0)), weapon_level_for_stage(stage))
	return {
		"visit": visits,
		"stage": stage,
		"stage_name": stage_name(stage),
		"unlock_library": "armas_brancas",
		"unlock_level": weapon_level_for_stage(stage),
		"survived": survived,
	}


## A vila está preparada para a próxima visita? Compara o nível de armas
## da vila com o nível exigido pela próxima visita.
static func is_prepared(state: Dictionary) -> bool:
	var next_visit: int = int(state.get("tiger_visits", 0)) + 1
	var needed: int = weapon_level_for_stage(stage_for_visit(next_visit))
	return int(state.get("survived_attacks", 0)) > 0 and int(state.get("weapons_level", 0)) >= needed
