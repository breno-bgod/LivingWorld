extends RefCounted
## LivingWorld — Filtro de decisão por biblioteca desbloqueada (Fase 3).
##
## Liga a Fase 1 (action_library.gd + triggers.gd) à decisão do NPC.
## O resident_mind.decide() atual (verificado em 1aee006) já é um sistema
## de ofertas com score — este módulo é o filtro que roda ANTES dele:
## só ações de bibliotecas desbloqueadas entram no cardápio, e o gatilho
## é o único caminho para desbloquear uma biblioteca nova.
##
## Primeiros 10 gatilhos cabeados (plano, seção 5): foi_roubado,
## vila_atacada, viu_luta, passou_fome, viu_cozinhar, viu_plantar,
## vendeu_1_item, venda_falhou_3x, viu_construir, alguem_doente.
## Os demais gatilhos da tabela (triggers.gd) existem como dados, mas
## ainda não são disparados — ver docs/livingworld-fase3-gatilhos.md.

const ActionLibrary = preload("res://scripts/life/action_library.gd")
const Triggers = preload("res://scripts/life/triggers.gd")
const Knowledge = preload("res://scripts/life/knowledge.gd")
const Chronicle = preload("res://scripts/life/chronicle.gd")

const FIRST_TEN_TRIGGERS: Array[String] = [
	"foi_roubado", "vila_atacada", "viu_luta", "passou_fome",
	"viu_cozinhar", "viu_plantar", "vendeu_1_item", "venda_falhou_3x",
	"viu_construir", "alguem_doente",
]


## Ações que este NPC pode escolher agora (biblioteca aberta + nível).
static func available_action_ids(person: Dictionary) -> Array:
	Knowledge.ensure_knowledge(person)
	var life: Dictionary = person["life"]
	var unlocked: Array = life.get("unlocked_libraries", [])
	var levels: Dictionary = life.get("library_levels", {})
	return ActionLibrary.available_actions(unlocked, levels)


## Filtra uma lista de ações candidatas, mantendo só as permitidas.
static func filter_actions(person: Dictionary, action_ids: Array) -> Array:
	var allowed: Array = available_action_ids(person)
	var out: Array = []
	for action_id in action_ids:
		if allowed.has(action_id):
			out.append(action_id)
	return out


## Dispara um gatilho num NPC. Devolve {"applied": bool, ...}.
## "applied" só é true quando a biblioteca realmente abriu agora.
## O gatilho abre a porta — não empurra o NPC a aprender.
static func apply_trigger(person: Dictionary, event: String, day: int) -> Dictionary:
	if not FIRST_TEN_TRIGGERS.has(event):
		return {"applied": false, "reason": "gatilho_nao_cabeado_fase3"}
	var definition: Dictionary = Triggers.unlock_for(event)
	if definition.is_empty():
		return {"applied": false, "reason": "sem_definicao"}
	var library: String = String(definition.get("unlock_library", ""))
	if library.is_empty():
		return {"applied": false, "reason": "precisa_de_professor"}
	if Knowledge.is_unlocked(person, library):
		return {"applied": false, "library": library, "reason": "ja_desbloqueada"}
	var level: int = int(definition.get("unlock_level", 0))
	Knowledge.unlock_library(person, library, level)
	var life: Dictionary = person.get("life", {})
	if life.has("biography") and person.has("age"):
		Chronicle.record(person, day, "gatilho", "Desbloqueou " + library + ".")
	return {"applied": true, "library": library, "level": level}


## Peso v1 de uma ação: score base + fome (sobrevivência) + experiência
## na biblioteca. O sorteio ponderado completo (necessidade × traço ×
## memória × contexto + dado) é Fase 4 do plano — aqui fica só o peso
## que já dá para calcular com os dados da ficha.
static func weight_for(person: Dictionary, action_id: String, base_score: float) -> float:
	var action: Dictionary = ActionLibrary.get_action(action_id)
	if action.is_empty():
		return base_score
	var weight := base_score
	var library: String = String(action.get("library", ""))
	if library == "sobrevivencia":
		weight += float(person.get("hunger", 0.0)) * 0.25
	var levels: Dictionary = person.get("life", {}).get("library_levels", {})
	weight += 5.0 * float(int(levels.get(library, 0)))
	return weight


## Sorteio proporcional ao peso. scored = [{"action": id, "score": n}].
## Devolve o dicionário escolhido, ou {} se não houver nada.
static func choose_weighted(rng: RandomNumberGenerator, scored: Array) -> Dictionary:
	var total := 0.0
	for entry in scored:
		total += maxf(0.0, float(entry.get("score", 0.0)))
	if total <= 0.0 or scored.is_empty():
		return {}
	var roll: float = rng.randf() * total
	for entry in scored:
		roll -= maxf(0.0, float(entry.get("score", 0.0)))
		if roll <= 0.0:
			return entry
	return scored.back()
