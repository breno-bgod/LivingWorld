extends RefCounted
## LivingWorld — Tutorial guiado (Fase 10).
##
## Os primeiros 2 minutos ensinam o jogo um verbo de cada vez, na
## ordem em que o jogador precisa deles: mover, ver objetivos,
## atacar leve/pesado num alvo seguro, esquivar, defender, mirar,
## pegar loot e, por fim, a entrega para as 5 missões iniciais.
##
## Este módulo é só dados + estado puro (sem nós de cena), igual a
## quests.gd: o mundo (world.gd) regista os eventos, a UI
## (expedition_ui.gd) mostra o passo atual e o save guarda o estado.
## Passo feito fora de ordem também conta — o passo atual é sempre
## o primeiro ainda não feito, nunca um beco sem saída.
##
## Estado guardado no save (world_save.gd, campo "tutorial"):
##   {"done": ["move", ...], "skipped": false, "finished": false,
##    "move_distance": 0.0}

const MOVE_GOAL := 2.0

const STEPS: Array[Dictionary] = [
	{
		"id": "move", "title": "Mover",
		"desktop": "Ande um pouco: WASD ou setas do teclado.",
		"touch": "Ande um pouco: arraste o joystick à esquerda.",
		"gamepad": "Ande um pouco: analógico esquerdo.",
	},
	{
		"id": "objectives", "title": "Ver os objetivos",
		"desktop": "Abra os objetivos com J. O primeiro é cortar uma árvore.",
		"touch": "Toque em Objetivos/Diário. O primeiro é cortar uma árvore.",
		"gamepad": "Abra os objetivos no painel à esquerda. O primeiro é cortar uma árvore.",
	},
	{
		"id": "light", "title": "Ataque leve",
		"desktop": "De frente para a mira de treino, clique com o botão esquerdo do mouse.",
		"touch": "De frente para a mira de treino, toque em Leve.",
		"gamepad": "De frente para a mira de treino, aperte RB/R1.",
	},
	{
		"id": "heavy", "title": "Ataque pesado",
		"desktop": "Agora o pesado: botão direito do mouse. É lento, bate forte e gasta mais fôlego.",
		"touch": "Agora o pesado: toque em Pesado. É lento, bate forte e gasta mais fôlego.",
		"gamepad": "Agora o pesado: RT/R2. É lento, bate forte e gasta mais fôlego.",
	},
	{
		"id": "dodge", "title": "Esquiva",
		"desktop": "Role com Espaço. No meio do rolamento você fica invencível por instantes.",
		"touch": "Toque em Esquiva para rolar. No meio do rolamento você fica invencível por instantes.",
		"gamepad": "Aperte B/Círculo para rolar. No meio do rolamento você fica invencível por instantes.",
	},
	{
		"id": "block", "title": "Defesa, parry e fôlego",
		"desktop": "Segure F para bloquear; tocar F no instante do golpe é parry. Atacar, rolar e correr gastam a barra de Fôlego.",
		"touch": "Segure Defesa para bloquear; tocar no instante do golpe é parry. Atacar, rolar e correr gastam a barra de Fôlego.",
		"gamepad": "Segure LB/L1 para bloquear; LT/L2 no instante do golpe é parry. Atacar, rolar e correr gastam a barra de Fôlego.",
	},
	{
		"id": "lock_on", "title": "Mirar",
		"desktop": "Trave a mira com o botão do meio do mouse ou Q. Sem predador perto, mira na mira de treino.",
		"touch": "Toque em Mira para travar o alvo. Sem predador perto, mira na mira de treino.",
		"gamepad": "Aperte R3 para travar a mira. Sem predador perto, mira na mira de treino.",
	},
	{
		"id": "interact", "title": "Pegar",
		"desktop": "Recolha o feixe ao lado da mira de treino com E.",
		"touch": "Recolha o feixe ao lado da mira de treino com Pegar.",
		"gamepad": "Recolha o feixe ao lado da mira de treino com X/Quadrado.",
	},
	{
		"id": "handoff", "title": "Você está livre",
		"desktop": "Tutorial completo. Seu primeiro objetivo: cortar uma árvore. Abra os objetivos com J quando quiser e toque em Concluir.",
		"touch": "Tutorial completo. Seu primeiro objetivo: cortar uma árvore. Veja os objetivos quando quiser e toque em Concluir.",
		"gamepad": "Tutorial completo. Seu primeiro objetivo: cortar uma árvore. Veja os objetivos quando quiser e confirme em Concluir.",
	},
]


static func initial_state() -> Dictionary:
	return {"done": [], "skipped": false, "finished": false, "move_distance": 0.0}


## Estado para save antigo (sem campo "tutorial"): o jogador já
## jogava antes da Fase 10, então o tutorial não aparece no load.
static func completed_state() -> Dictionary:
	var done: Array = []
	for step in STEPS:
		done.append(String(step["id"]))
	return {"done": done, "skipped": true, "finished": true, "move_distance": MOVE_GOAL}


static func is_active(state: Dictionary) -> bool:
	return not bool(state.get("finished", false)) and not bool(state.get("skipped", false))


static func step_by_id(step_id: String) -> Dictionary:
	for step in STEPS:
		if String(step["id"]) == step_id:
			return step
	return {}


## Passo atual: o primeiro ainda não feito ({} quando acabou).
static func current_step(state: Dictionary) -> Dictionary:
	if not is_active(state):
		return {}
	var done: Array = state.get("done", [])
	for step in STEPS:
		if String(step["id"]) not in done:
			return step
	return {}


static func current_index(state: Dictionary) -> int:
	var step := current_step(state)
	if step.is_empty():
		return STEPS.size()
	for index in STEPS.size():
		if String(STEPS[index]["id"]) == String(step["id"]):
			return index
	return STEPS.size()


## Regista um evento ("move", "light", ...). Devolve os ids
## concluídos agora. Evento desconhecido ou repetido não faz nada.
static func record(state: Dictionary, event: String) -> Array:
	if not is_active(state) or step_by_id(event).is_empty():
		return []
	var done: Array = state.get("done", [])
	if event in done:
		return []
	done.append(event)
	state["done"] = done
	if done.size() >= STEPS.size():
		state["finished"] = true
	return [event]


## Andar conta por distância acumulada, não por um toque na tecla.
static func record_move(state: Dictionary, distance: float) -> Array:
	if not is_active(state) or distance <= 0.0:
		return []
	var total := float(state.get("move_distance", 0.0)) + distance
	state["move_distance"] = total
	if total >= MOVE_GOAL:
		return record(state, "move")
	return []


static func skip(state: Dictionary) -> void:
	state["skipped"] = true
	state["finished"] = true


static func prompt_for(step: Dictionary, device: String) -> String:
	if step.is_empty():
		return ""
	if device in ["touch", "gamepad"]:
		return String(step.get(device, step.get("desktop", "")))
	return String(step.get("desktop", ""))


static func valid(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	if not data.get("done") is Array:
		return false
	for step_id in data["done"]:
		if step_by_id(String(step_id)).is_empty():
			return false
	for key in ["skipped", "finished"]:
		if data.has(key) and not data[key] is bool:
			return false
	if data.has("move_distance"):
		var distance: Variant = data["move_distance"]
		if not (distance is float or distance is int):
			return false
		if not is_finite(float(distance)) or float(distance) < 0.0:
			return false
	return true


## Mira de treino + placa-guia (primitivas por codigo, sem modelo
## esculpido). Ficam aqui, e nao em world.gd, para o monólito nao
## crescer ainda mais. "world" e o no do mundo (world.gd).
static func _part(parent: Node3D, mesh: Mesh, offset: Vector3, color: Color) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = offset
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	part.material_override = material
	parent.add_child(part)


static func _label(parent: Node3D, text: String, offset: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = offset
	label.font_size = 64
	label.pixel_size = 0.008
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color("#f3e2b8")
	label.outline_size = 8
	label.outline_modulate = Color("#2a2219")
	parent.add_child(label)


static func spawn_props(world) -> Dictionary:
	var forward: Vector3 = world.player.facing
	forward.y = 0.0
	if forward.length() < .01:
		forward = Vector3(1, 0, 1)
	forward = forward.normalized()
	var dummy_pos: Vector3 = world.player.position + forward * 3.4
	for i in 8:
		var direction := forward.rotated(Vector3.UP, float(i) * PI / 4.0)
		var candidate: Vector3 = world.player.position + direction * 3.4
		candidate.x = clampf(candidate.x, 3.0, 1021.0)
		candidate.z = clampf(candidate.z, 3.0, 1021.0)
		if world.terrain.depth(candidate.x, candidate.z) < .2:
			dummy_pos = candidate
			forward = direction
			break
	dummy_pos.y = world.terrain.height(dummy_pos.x, dummy_pos.z)
	var right := Vector3(-forward.z, 0, forward.x)
	var dummy := Node3D.new()
	dummy.position = dummy_pos
	world.add_child(dummy)
	var post := CylinderMesh.new()
	post.top_radius = .09
	post.bottom_radius = .11
	post.height = 1.4
	_part(dummy, post, Vector3(0, .7, 0), Color("#7a5230"))
	var bar := BoxMesh.new()
	bar.size = Vector3(1.1, .12, .12)
	_part(dummy, bar, Vector3(0, 1.15, 0), Color("#8a5f36"))
	var head := SphereMesh.new()
	head.radius = .28
	head.height = .56
	_part(dummy, head, Vector3(0, 1.55, 0), Color("#c9a86a"))
	_label(dummy, "Mira de treino", Vector3(0, 2.1, 0))
	# Placa-guia: sem NPC-guia novo na sociedade (mexeria em save,
	# familia e economia); a placa + o prompt fazem o papel de guia.
	var sign_pos: Vector3 = world.player.position + right * 2.4 + forward * 1.2
	sign_pos.x = clampf(sign_pos.x, 3.0, 1021.0)
	sign_pos.z = clampf(sign_pos.z, 3.0, 1021.0)
	sign_pos.y = world.terrain.height(sign_pos.x, sign_pos.z)
	var signpost := Node3D.new()
	signpost.position = sign_pos
	world.add_child(signpost)
	var sign_post := CylinderMesh.new()
	sign_post.top_radius = .07
	sign_post.bottom_radius = .09
	sign_post.height = 1.2
	_part(signpost, sign_post, Vector3(0, .6, 0), Color("#7a5230"))
	var board := BoxMesh.new()
	board.size = Vector3(1.7, .75, .08)
	_part(signpost, board, Vector3(0, 1.25, 0), Color("#a67c4a"))
	_label(signpost, "Guia da clareira\nSiga o passo no topo da tela.\nDepois, corte uma árvore.", Vector3(0, 1.9, 0))
	var has_training_loot := false
	for pile in world.loot_piles:
		if bool(pile.get("tutorial", false)):
			has_training_loot = true
	if not has_training_loot:
		var loot_pos := dummy_pos + right * 1.3
		loot_pos.y = world.terrain.height(loot_pos.x, loot_pos.z)
		world.loot_piles.append({
			"kind": "tutorial", "label": "Feixe de treino",
			"point": loot_pos, "loot": {"Madeira": 1}, "tutorial": true,
		})
	return {"dummy": dummy, "signpost": signpost}


static func remove_props(world) -> void:
	if is_instance_valid(world.tutorial_dummy):
		world.tutorial_dummy.queue_free()
	world.tutorial_dummy = null
	if is_instance_valid(world.tutorial_signpost):
		world.tutorial_signpost.queue_free()
	world.tutorial_signpost = null
	for pile in world.loot_piles.duplicate():
		if bool(pile.get("tutorial", false)):
			world.loot_piles.erase(pile)
