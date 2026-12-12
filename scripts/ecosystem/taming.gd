extends RefCounted
## LivingWorld — Domar e montar animais (Fase 12).
##
## Mecânica genérica de sobrevivência/exploração (alimentar com calma,
## ganhar confiança, montar para viajar), com tabelas, nomes e regras
## próprias do LivingWorld — nenhuma arte, criatura, texto ou UI de
## outro jogo. Animais continuam sendo os sprites de primitivas que já
## existem (animal_art.gd); domar não exige modelo novo.
##
## Regras da fase:
## - Domáveis: cabra e cervo (montáveis), galinha e coelho (só
##   companhia). Lobo e tigre NÃO são domáveis nesta fase — predador
##   continua sendo ameaça (domar predador fica para fase futura).
## - Domar é paciência, não clique: oferecer a comida certa da espécie
##   várias vezes, aproximando devagar. Chegar correndo ou com o
##   animal assustado faz ele fugir e perder 1 de progresso.
## - Gatilho de desbloqueio (filosofia do jogo: tudo por gatilho):
##   domar só abre depois que o jogador aprendeu a lidar com comida e
##   animais — concluir "Colher 3 alimentos" OU "Caçar um animal
##   selvagem" nas missões. Antes disso o verbo avisa o que falta.
## - Montar: velocidade maior que a do jogador a pé, com fôlego
##   próprio da montaria (galope drena, trote recupera). Montado não
##   ataca, não bloqueia e não esquiva — compromisso estilo Souls:
##   para lutar, desmonte. Dano recebido derruba o jogador da
##   montaria, com espera antes de remontar.
## - Companhia: animal domado segue o jogador a distância, ou espera
##   onde foi deixado (verbo seguir/esperar). Não entra sozinho em
##   água funda nem na zona de perigo 3; se ficar longe demais
##   (>40 m), alcança o jogador por um ponto seco próximo (coleira
##   simples, documentada — sem pathfinding novo nesta fase).
## - Morte de animal domado é permanente e deixa carcaça com o mesmo
##   loot da Fase 9. Domado não reproduz nesta fase (criação fica
##   para depois) e não carrega inventário extra (adiado).
##
## Estado do jogador guardado no save (world_save.gd, campo "taming"):
##   {"mounted_id": -1, "follow_mode": "follow",
##    "mount_stamina": 100.0, "remount_cooldown": 0.0,
##    "left_home_mounted": false}
## O animal guarda os próprios campos na ficha (habitats do save):
##   tamed (bool), tame_name (String), tame_feeds (int),
##   mounted (bool). Domar também marca domestic=true, o que já o
##   protege da caça dos moradores e da predação diária (food_web.gd
##   e combat.gd ignoram domestic) — predador em cena ainda pode
##   atacá-lo, e aí a morte é de verdade.

const Species = preload("res://scripts/ecosystem/species.gd")
const NameGenerator = preload("res://scripts/life/name_generator.gd")

const MAX_TAMED := 3
const FEED_RANGE := 3.5
const MOUNT_RANGE := 3.0
const CALM_SPEED := 2.6
const FLEE_COOLDOWN_SECONDS := 10.0
const REMOUNT_COOLDOWN_SECONDS := 5.0
const MOUNT_STAMINA_MAX := 100.0
const MOUNT_STAMINA_REGEN := 20.0
const FOLLOW_TELEPORT_DISTANCE := 40.0
const FOLLOW_STOP_DISTANCE := 2.2

## Tabela por espécie. foods usa só itens que já existem no jogo
## (flora.gd / player_survival.gd FOOD). feeds = ofertas certas para
## domar. flee = chance base de fugir de uma oferta com aproximação
## calma (cai conforme o progresso sobe). mount_speed = trote;
## gallop_speed = galope (drena mount_drain por segundo).
const TABLE: Dictionary = {
	"goat": {
		"foods": ["Hortaliças", "Maçã", "Morango silvestre"],
		"feeds": 3, "flee": 0.25, "mountable": true,
		"mount_speed": 3.4, "gallop_speed": 6.4, "mount_drain": 10.0,
		"follow_speed": 3.6, "mount_height": 0.55,
	},
	"deer": {
		"foods": ["Maçã", "Amora", "Araçá"],
		"feeds": 4, "flee": 0.35, "mountable": true,
		"mount_speed": 3.9, "gallop_speed": 7.6, "mount_drain": 12.0,
		"follow_speed": 4.4, "mount_height": 0.85,
	},
	"hen": {
		"foods": ["Morango silvestre", "Amora"],
		"feeds": 2, "flee": 0.20, "mountable": false,
		"mount_speed": 0.0, "gallop_speed": 0.0, "mount_drain": 0.0,
		"follow_speed": 2.6, "mount_height": 0.0,
	},
	"rabbit": {
		"foods": ["Hortaliças", "Morango silvestre"],
		"feeds": 2, "flee": 0.30, "mountable": false,
		"mount_speed": 0.0, "gallop_speed": 0.0, "mount_drain": 0.0,
		"follow_speed": 3.2, "mount_height": 0.0,
	},
}


static func is_tameable(kind: String) -> bool:
	return TABLE.has(kind)


static func is_mountable(kind: String) -> bool:
	return bool(TABLE.get(kind, {}).get("mountable", false))


static func foods_for(kind: String) -> PackedStringArray:
	var result := PackedStringArray()
	for food in TABLE.get(kind, {}).get("foods", []):
		result.append(String(food))
	return result


static func feeds_needed(kind: String) -> int:
	return int(TABLE.get(kind, {}).get("feeds", 0))


static func label_for(kind: String) -> String:
	return String(Species.DATA.get(kind, {}).get("label", kind))


## Gatilho: domar abre depois de aprender a colher ou a caçar.
static func taming_unlocked(quests_state: Dictionary) -> bool:
	var done: Array = quests_state.get("done", [])
	return "gather_food" in done or "hunt_prey" in done


static func is_tamed(animal: Dictionary) -> bool:
	return bool(animal.get("tamed", false))


static func is_adult(animal: Dictionary) -> bool:
	var info: Dictionary = Species.DATA.get(String(animal.get("kind", "")), {})
	return int(animal.get("age", 0)) >= int(info.get("adult", 0))


## Um animal pode receber oferta agora? Selvagem, adulto, espécie
## domável e sem espera de fuga ativa.
static func can_offer(animal: Dictionary, now_msec: int) -> bool:
	if not is_tameable(String(animal.get("kind", ""))):
		return false
	if is_tamed(animal) or bool(animal.get("domestic", false)):
		return false
	if not is_adult(animal):
		return false
	return now_msec >= int(animal.get("tame_cooldown_until", 0))


## Primeira comida certa da espécie presente na mochila, ou "".
static func food_in_bag(kind: String, bag: Dictionary) -> String:
	for food in foods_for(kind):
		if int(bag.get(String(food), 0)) > 0:
			return String(food)
	return ""


## Chance de fuga de uma oferta: base da espécie, menor conforme o
## progresso sobe; aproximação rápida (não calma) quase sempre espanta.
static func flee_chance(kind: String, feeds_done: int, calm: bool) -> float:
	if not calm:
		return 0.9
	var need := maxi(1, feeds_needed(kind))
	var base := float(TABLE.get(kind, {}).get("flee", 0.3))
	return clampf(base * (1.0 - 0.5 * float(feeds_done) / float(need)), 0.02, 0.95)


## Resolve uma oferta de comida. roll em [0,1). Devolve
## {outcome: "fled"/"fed"/"tamed", feeds: progresso depois}.
## Fugir perde 1 de progresso (nunca abaixo de 0).
static func offer_result(kind: String, feeds_done: int, calm: bool, roll: float) -> Dictionary:
	if roll < flee_chance(kind, feeds_done, calm):
		return {"outcome": "fled", "feeds": maxi(0, feeds_done - 1)}
	var feeds := feeds_done + 1
	if feeds >= feeds_needed(kind):
		return {"outcome": "tamed", "feeds": feeds}
	return {"outcome": "fed", "feeds": feeds}


## Marca o animal como domado: nome próprio (primeiro nome do
## gerador, sem número), domestic=true (proteção dos sistemas que já
## ignoram domestic) e progresso cheio.
static func apply_tame(animal: Dictionary, rng: RandomNumberGenerator) -> void:
	animal["tamed"] = true
	animal["domestic"] = true
	animal["tame_feeds"] = feeds_needed(String(animal.get("kind", "")))
	animal["mounted"] = false
	animal["tame_cooldown_until"] = 0
	if String(animal.get("tame_name", "")).is_empty():
		animal["tame_name"] = NameGenerator.first_name(rng)


static func display_name(animal: Dictionary) -> String:
	var name := String(animal.get("tame_name", ""))
	if is_tamed(animal) and not name.is_empty():
		return name
	return label_for(String(animal.get("kind", "")))


static func can_mount(animal: Dictionary, state: Dictionary) -> bool:
	if not is_tamed(animal) or not is_mountable(String(animal.get("kind", ""))):
		return false
	if not is_adult(animal):
		return false
	if int(state.get("mounted_id", -1)) >= 0:
		return false
	return float(state.get("remount_cooldown", 0.0)) <= 0.0


## Velocidade montada: galope só com fôlego da montaria; sem fôlego,
## volta ao trote (nunca para de vez — punição é perder velocidade).
static func mount_speed(kind: String, gallop: bool, mount_stamina: float) -> float:
	var row: Dictionary = TABLE.get(kind, {})
	if gallop and mount_stamina > 0.0:
		return float(row.get("gallop_speed", 0.0))
	return float(row.get("mount_speed", 0.0))


static func mount_height(kind: String) -> float:
	return float(TABLE.get(kind, {}).get("mount_height", 0.0))


## Fôlego da montaria: galope drena, resto recupera.
static func advance_mount_stamina(kind: String, current: float, galloping: bool, dt: float) -> float:
	if galloping:
		return clampf(current - float(TABLE.get(kind, {}).get("mount_drain", 0.0)) * dt, 0.0, MOUNT_STAMINA_MAX)
	return clampf(current + MOUNT_STAMINA_REGEN * dt, 0.0, MOUNT_STAMINA_MAX)


## Dano recebido montado derruba o jogador (qualquer dano > 0).
static func should_dismount(damage_taken: float) -> bool:
	return damage_taken > 0.0


static func follow_speed(kind: String, distance: float) -> float:
	var base := float(TABLE.get(kind, {}).get("follow_speed", 3.0))
	return base * 1.8 if distance > 12.0 else base


## Alvo da companhia: ponto atrás do jogador. Devolve {} quando deve
## ficar onde está (perto o bastante ou modo esperar).
static func follow_target(animal_pos: Vector2, player_pos: Vector2, behind: Vector2, follow_mode: String) -> Dictionary:
	if follow_mode != "follow":
		return {}
	var target := player_pos + behind
	var distance := animal_pos.distance_to(target)
	if distance <= FOLLOW_STOP_DISTANCE:
		return {}
	return {"point": target, "distance": distance, "teleport": distance > FOLLOW_TELEPORT_DISTANCE}


static func initial_state() -> Dictionary:
	return {
		"mounted_id": -1,
		"follow_mode": "follow",
		"mount_stamina": MOUNT_STAMINA_MAX,
		"remount_cooldown": 0.0,
		"left_home_mounted": false,
	}


static func valid(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	if not data.get("mounted_id") is int or int(data["mounted_id"]) < -1:
		return false
	if String(data.get("follow_mode", "")) not in ["follow", "wait"]:
		return false
	var stamina: Variant = data.get("mount_stamina", MOUNT_STAMINA_MAX)
	if not (stamina is float or stamina is int) or not is_finite(float(stamina)):
		return false
	if float(stamina) < 0.0 or float(stamina) > MOUNT_STAMINA_MAX:
		return false
	var cooldown: Variant = data.get("remount_cooldown", 0.0)
	if not (cooldown is float or cooldown is int) or not is_finite(float(cooldown)) or float(cooldown) < 0.0:
		return false
	if data.has("left_home_mounted") and not data["left_home_mounted"] is bool:
		return false
	return true


## Limpa campos de doma de um animal vindo do save: tipo errado ou
## espécie não domável volta a selvagem, sem quebrar o load.
static func sanitize_animal(animal: Dictionary) -> void:
	if not animal.has("tamed"):
		return
	if not animal["tamed"] is bool or not is_tameable(String(animal.get("kind", ""))):
		animal["tamed"] = false
		animal["mounted"] = false
		return
	if not animal.get("tame_name") is String:
		animal["tame_name"] = ""
	if not animal.get("tame_feeds") is int:
		animal["tame_feeds"] = feeds_needed(String(animal.get("kind", ""))) if bool(animal["tamed"]) else 0
	if not animal.get("mounted") is bool:
		animal["mounted"] = false
	if bool(animal["tamed"]):
		animal["domestic"] = true
	else:
		animal["mounted"] = false
