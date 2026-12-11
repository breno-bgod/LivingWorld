extends RefCounted
## LivingWorld — Gatilhos dos animais: presa foge, predador caça (Fase 5).
##
## O mesmo padrão dos NPCs, menor: o animal é uma ficha com poucos campos
## (kind, escapes, hunts_failed, improved) e decide por peso + sorteio.
## Usa scripts/ecosystem/species.gd como fonte de dados — não muda nada lá.
##
## Papéis (ver species.gd DATA): coelho, cervo, cabra e galinha são presa;
## lobo é predador; tigre (ver tiger.gd) é predador avançado.
## O jogador conta como predador para a presa e como presa para o predador.

const Species = preload("res://scripts/ecosystem/species.gd")

const PREDATORS: Array[String] = ["wolf", "tiger"]
const PREY: Array[String] = ["rabbit", "deer", "goat", "hen"]

const FLEE_DISTANCE := 15.0
const HUNT_DISTANCE := 10.0
const ESCAPES_TO_IMPROVE := 3
const FAILED_HUNTS_TO_ADAPT := 3


static func is_predator(kind: String) -> bool:
	return PREDATORS.has(kind)


static func is_prey(kind: String) -> bool:
	return PREY.has(kind)


## Decisão de um animal num instante. nearest_threat = distância (m) até
## o predador/jogador mais próximo, ou INF se não houver nenhum.
## nearest_prey = distância até a presa mais próxima (só importa p/ predador).
## Devolve {"action": "flee"/"hide"/"graze"/"hunt"/"stalk"/"rest", "reason": String}.
static func decide_animal(animal: Dictionary, nearest_threat: float, nearest_prey: float, rng: RandomNumberGenerator) -> Dictionary:
	var kind: String = String(animal.get("kind", "rabbit"))
	if is_prey(kind):
		if nearest_threat <= FLEE_DISTANCE:
			# Presa experiente foge mais cedo e para um esconderijo.
			if bool(animal.get("improved_escape", false)):
				return {"action": "hide", "reason": "Predador perto. Vou me esconder."}
			return {"action": "flee", "reason": "Predador perto. Vou fugir."}
		# Sem ameaça, 1 em cada 10 decisões é descansar; o resto é pastar.
		if rng.randf() < 0.1:
			return {"action": "rest", "reason": "Nada por perto. Vou descansar."}
		return {"action": "graze", "reason": "Vou pastar."}
	if is_predator(kind):
		if nearest_prey <= HUNT_DISTANCE:
			return {"action": "hunt", "reason": "Presa por perto. Vou caçar."}
		if nearest_prey <= HUNT_DISTANCE * 3.0:
			return {"action": "stalk", "reason": "Senti uma presa. Vou me aproximar."}
		return {"action": "rest", "reason": "Sem presa por perto. Vou esperar."}
	return {"action": "graze", "reason": "Vou pastar."}


## A presa sobreviveu a um ataque. Com 3 fugas, aprende rota melhor.
## Devolve true quando a melhoria desbloqueia agora.
static func record_escape(animal: Dictionary) -> bool:
	var escapes: int = int(animal.get("escapes", 0)) + 1
	animal["escapes"] = escapes
	if escapes >= ESCAPES_TO_IMPROVE and not bool(animal.get("improved_escape", false)):
		animal["improved_escape"] = true
		return true
	return false


## O predador falhou uma caçada. Com 3 falhas, adapta: caça em grupo ou à noite.
## Devolve true quando a adaptação desbloqueia agora.
static func record_failed_hunt(animal: Dictionary) -> bool:
	var failed: int = int(animal.get("hunts_failed", 0)) + 1
	animal["hunts_failed"] = failed
	if failed >= FAILED_HUNTS_TO_ADAPT and not bool(animal.get("adapted_hunt", false)):
		animal["adapted_hunt"] = true
		return true
	return false


## Campos novos que um animal ganha (sem tocar nos campos de Species.create).
static func ensure_animal_fields(animal: Dictionary) -> void:
	if not animal.has("escapes"):
		animal["escapes"] = 0
	if not animal.has("hunts_failed"):
		animal["hunts_failed"] = 0
	if not animal.has("improved_escape"):
		animal["improved_escape"] = false
	if not animal.has("adapted_hunt"):
		animal["adapted_hunt"] = false


## Teto de uma espécie (de species.gd DATA), para não estourar a população.
static func cap_for(kind: String) -> int:
	var info: Dictionary = Species.DATA.get(kind, {})
	return int(info.get("cap", 0))
