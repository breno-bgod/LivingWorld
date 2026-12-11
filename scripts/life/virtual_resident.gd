extends RefCounted
## LivingWorld — Morador virtual: NPC longe da câmera é só ficha (Fase 2).
##
## Regra de ouro do plano: NPC longe é só dados. Só ganha corpo (Actor)
## quando entra na zona física da câmera (ver camera_observer.gd).
## Este módulo é a ficha mínima de um morador de outra vila: id, nome,
## região, casa, trabalho e posição plausível. Não cria nó, não anima,
## não colide — por isso é barato para 25, 80 ou 560 moradores.
##
## Quando a câmera chega, o hook da Fase 2 usa plausible_position() para
## colocar o morador num lugar que faz sentido para aquela hora do dia,
## e só então o Society cria o Actor dele (ver documento da Fase 2).

const CameraObserver = preload("res://scripts/camera_observer.gd")


static func make_record(person_id: int, full_name: String, region_id: String, home: Vector3, work: Vector3) -> Dictionary:
	return {
		"id": person_id,
		"name": full_name,
		"region_id": region_id,
		"home": home,
		"work": work,
		"position": home,
		"task": "idle",
		"days_virtual": 0,
	}


## Posição plausível para a hora do dia (acerto rápido ao chegar).
static func plausible_position(record: Dictionary, hour: float) -> Vector3:
	return CameraObserver.catch_up_position(record["home"], record["work"], hour)


## Avanço barato de um dia virtual: só posição e tarefa mudam.
## Idade, fome e saúde continuam no avanço diário que já existe
## (scripts/adaptive/hibernation.gd) — este módulo não duplica isso.
static func advance_day(record: Dictionary, hour: float) -> void:
	record["days_virtual"] = int(record.get("days_virtual", 0)) + 1
	record["position"] = plausible_position(record, hour)
	if hour < 6.0 or hour >= 21.0:
		record["task"] = "rest"
	elif hour >= 7.0 and hour < 18.0:
		record["task"] = "work"
	else:
		record["task"] = "wander"
