extends RefCounted
## LivingWorld — Aventura: 5 objetivos iniciais (Fase 9).
##
## O que faltava para o jogo ter um começo: o jogador abre o jogo e não
## sabe o que fazer nos primeiros 2 minutos (auditoria Steam, seção 2).
## Estas 5 missões são o primeiro ciclo de ~30 minutos — cada uma usa uma
## ação que já existe no jogo (cortar, colher, pescar, lutar) e a última
## fecha o arco do tigre da Fase 5/8 com um corpo de verdade.
##
## Regras de design (fcsouza quest-mission-design): objetivo escrito em
## palavras simples, progresso visível no painel Objetivos (tecla J),
## recompensa em bens (carne/couro), não em moedas; uma missão por vez
## em destaque — o painel mostra as 2 próximas não concluídas.
##
## Fase 11 acrescenta 4 objetivos de exploração (eventos "poi",
## "mountain", "cave", "rare_return") antes do tigre — o arco
## agora é: aprender na vila, explorar fundo, voltar, enfrentar.
##
## Fase 12 acrescenta 3 objetivos de doma/montaria (eventos "tame",
## "mount_poi", "mount_return") — total de 12 missões. Fase 13
## acrescenta 2 de raças ("meet_race", "learn_race") — total 14.
## Fase 14 acrescenta 2 da gruta ("cave_deep", "cave_return") —
## total 16. O arco vira:
## aprender, domar um companheiro, explorar fundo montado, entrar
## na gruta e voltar vivo com o Cristal, enfrentar o tigre.
##
## Estado guardado no save (world_save.gd):
##   {"progress": {"cut_tree": 1, ...}, "done": ["cut_tree", ...]}
## Eventos que o mundo registra (world.gd): "chop", "gather", "fish",
## "hunt" (qualquer animal selvagem abatido) e "tiger" (o tigre abatido).

const OBJECTIVES: Array[Dictionary] = [
	{
		"id": "cut_tree", "event": "chop", "need": 1,
		"title": "Cortar uma árvore",
		"hint": "Equipe o machado (B) e corte com C.",
		"reward": "Madeira para a primeira obra",
	},
	{
		"id": "gather_food", "event": "gather", "need": 3,
		"title": "Colher 3 alimentos",
		"hint": "Aproxime-se de uma planta e colha com E.",
		"reward": "Comida para a viagem",
	},
	{
		"id": "catch_fish", "event": "fish", "need": 1,
		"title": "Pescar um peixe",
		"hint": "Equipe a vara (B) e pesque com R (ou toque Pescar) na margem.",
		"reward": "Peixe para comer (G)",
	},
	{
		"id": "hunt_prey", "event": "hunt", "need": 1,
		"title": "Caçar um animal selvagem",
		"hint": "Ataque leve: mouse esquerdo (ou toque Leve) perto de um coelho, cervo ou lobo. Espaço/toque Esquiva rola.",
		"reward": "Carne e couro",
	},
	# Fase 12: doma e montaria (taming.gd). Domar abre pelo gatilho
	# de colher/caçar; montar muda a exploração das missões acima.
	{
		"id": "tame_first", "event": "tame", "need": 1,
		"title": "Domar seu primeiro animal",
		"hint": "Aproxime-se devagar de uma cabra ou cervo adulto e ofereça comida com U (toque Oferecer, Y no controle). Cabra: Hortaliças/Maçã. Cervo: Maçã/Amora. Repetir com calma — correr espanta.",
		"reward": "Um companheiro que segue você",
	},
	# Fase 11: exploração — sair da zona segura, descobrir lugares e
	# voltar vivo. Eventos registados em world.gd update_exploration()
	# e collect_poi_loot(). Dicas com desktop + toque + controle.
	{
		"id": "discover_pois", "event": "poi", "need": 3,
		"title": "Descobrir 3 lugares",
		"hint": "Abra o mapa (M, botão Mapa ou View/Select no controle) e siga para longe da vila: ruínas, acampamento, Árvore Mãe...",
		"reward": "Loot e lore no diário (mapa)",
	},
	{
		"id": "reach_mountain", "event": "mountain", "need": 1,
		"title": "Chegar à Pedra Alta",
		"hint": "Suba até o chão de pedra da montanha (sudeste). Leve picareta, casaco e comida; colha com E/toque Pegar.",
		"reward": "Pedra farta e chance de Ferramentas",
	},
	{
		"id": "enter_cave", "event": "cave", "need": 1,
		"title": "Achar a Boca da Gruta Fria",
		"hint": "No Norte Frio, território do tigre. Vá de dia, com armadura, espada (mouse/toque Leve/RB) e ração.",
		"reward": "Ferramentas e pedra da gruta",
	},
	# Fase 14: interior da gruta (cave.gd). Entrar pelo verbo de
	# interagir na boca, com a tocha (T/toque Tocha); o fundo tem
	# o Cristal — voltar vivo com ele fecha a segunda missão.
	{
		"id": "cave_deep", "event": "cave_deep", "need": 1,
		"title": "Chegar ao fundo da Gruta Fria",
		"hint": "Entre pela boca com E/toque Pegar/X e acenda a tocha (T/toque Tocha). Atravesse o covil dos lobos — esquiva no Espaço/toque, defesa no F/toque — até a câmara dos cristais.",
		"reward": "O Cristal da gruta",
	},
	{
		"id": "cave_return", "event": "cave_return", "need": 1,
		"title": "Voltar vivo com o Cristal da gruta",
		"hint": "Recolha o Cristal no fundo (E/toque Pegar/X), saia pela boca e volte à Vila Central sem morrer. Morrer perde o Cristal da missão.",
		"reward": "Prova de quem desceu e voltou",
	},
	{
		"id": "rare_return", "event": "rare_return", "need": 1,
		"title": "Voltar vivo com um recurso raro",
		"hint": "Pegue Ferramentas ou Sal num lugar descoberto (E/toque Pegar/X) e volte à Vila Central sem morrer.",
		"reward": "Prova de explorador da vila",
	},
	{
		"id": "mount_poi", "event": "mount_poi", "need": 1,
		"title": "Chegar longe montado",
		"hint": "Monte com Y (toque Montar, A no controle) e descubra um lugar novo ou chegue à Pedra Alta montado. Shift galopa — o fôlego é da montaria.",
		"reward": "Viagem rápida entre zonas",
	},
	{
		"id": "mount_return", "event": "mount_return", "need": 1,
		"title": "Voltar vivo com sua montaria",
		"hint": "Saia da Vila Central montado e volte montado, com o animal vivo. Dano derruba você da montaria — desmonte para lutar.",
		"reward": "Companheiro de viagem provado",
	},
	# Fase 13: raças — conhecer outro povo e aprender com um mestre
	# de outra raça. Eventos registados em world.gd try_conversation().
	{
		"id": "meet_other_race", "event": "meet_race", "need": 1,
		"title": "Conhecer outro povo",
		"hint": "Converse (V/toque Falar) com um morador de outra raça — elfos na mata, anões na pedra, humanos nas margens.",
		"reward": "Um nome e um costume novos",
	},
	{
		"id": "learn_other_race", "event": "learn_race", "need": 1,
		"title": "Ouvir um mestre de outro povo",
		"hint": "Converse com um morador de outra raça que tenha título de Mestre ou Ancião (ele aprendeu 3 habilidades numa biblioteca).",
		"reward": "Conselho de quem viveu outra vida",
	},
	{
		"id": "tiger_hide", "event": "tiger", "need": 1,
		"title": "Trazer a pele do tigre",
		"hint": "O tigre ronda a vila a cada ~30 dias. Derrote-o com espada.",
		"reward": "Pele de tigre — troféu da vila",
	},
]


static func initial_state() -> Dictionary:
	return {"progress": {}, "done": []}


## Regista um evento e devolve os ids das missões concluídas AGORA
## (lista vazia quando nada se concluiu). Progresso além do necessário
## é cortado no teto — nunca passa de "need".
static func record(state: Dictionary, event: String, amount: int = 1) -> Array:
	var finished: Array = []
	var progress: Dictionary = state.get("progress", {})
	var done: Array = state.get("done", [])
	for objective in OBJECTIVES:
		if String(objective["id"]) in done:
			continue
		if String(objective["event"]) != event:
			continue
		var current: int = mini(int(progress.get(objective["id"], 0)) + amount, int(objective["need"]))
		progress[objective["id"]] = current
		if current >= int(objective["need"]):
			done.append(String(objective["id"]))
			finished.append(String(objective["id"]))
	state["progress"] = progress
	state["done"] = done
	return finished


static func objective_by_id(quest_id: String) -> Dictionary:
	for objective in OBJECTIVES:
		if String(objective["id"]) == quest_id:
			return objective
	return {}


static func is_complete(state: Dictionary) -> bool:
	return int(state.get("done", []).size()) >= OBJECTIVES.size()


## Próximas missões não concluídas, no máximo "count" (o painel mostra 2).
static func next_objectives(state: Dictionary, count: int = 2) -> Array:
	var result: Array = []
	var done: Array = state.get("done", [])
	var progress: Dictionary = state.get("progress", {})
	for objective in OBJECTIVES:
		if result.size() >= count:
			break
		if String(objective["id"]) in done:
			continue
		var line: Dictionary = objective.duplicate()
		line["have"] = int(progress.get(objective["id"], 0))
		result.append(line)
	return result


## Linha de exibição do painel Objetivos: "Título  have/need".
static func display_line(objective: Dictionary) -> String:
	return "%s  %d/%d" % [String(objective["title"]), int(objective.get("have", 0)), int(objective["need"])]


static func valid(data: Dictionary) -> bool:
	if not data.get("progress") is Dictionary or not data.get("done") is Array:
		return false
	for quest_id in data["progress"]:
		if objective_by_id(String(quest_id)).is_empty():
			return false
		if not data["progress"][quest_id] is int or int(data["progress"][quest_id]) < 0:
			return false
	for quest_id in data["done"]:
		if objective_by_id(String(quest_id)).is_empty():
			return false
	return true
