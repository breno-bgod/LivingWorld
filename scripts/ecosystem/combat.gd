extends RefCounted
## LivingWorld — Combate com animais (Fase 9).
##
## Até a Fase 8, o soco do jogador (world.gd resolve_punch) só atingia
## moradores. Este módulo é a matemática do combate contra animais:
## dano do golpe, vida do animal, loot da carcaça e dano que o predador
## causa no jogador. Não toca em nós de cena nem no inventário — o mundo
## aplica o resultado (remover o animal, pôr o loot na mochila).
##
## Justiça do combate (gamestack combat-design): todo ataque que pode
## matar tem aviso legível antes — o tigre persegue ("stalk") antes de
## atacar, e a zona de perigo avisa ao entrar (regions.gd). Dano do
## tigre (12) e do lobo (6) contra 100 de vida do jogador, reduzido
## pela armadura em world.gd take_combat_hit().

const Species = preload("res://scripts/ecosystem/species.gd")

const PUNCH_DAMAGE := 12.0
const SWORD_DAMAGE := 30.0
const TIGER_ATTACK_DAMAGE := 12.0
const WOLF_ATTACK_DAMAGE := 6.0
const PLAYER_HIT_RANGE := 1.82
const SWORD_HIT_RANGE := 1.82
const FIST_HIT_RANGE := 1.35

## Vida em combate por espécie: o coelho cai com soco + espada, o lobo
## aguenta 4 golpes de espada e o tigre 7 — ele é o chefe da cadeia
## de missões, não um animal comum. (Não usa o "meat" de species.gd:
## o lobo rende 0 carnes e mesmo assim precisa ser resistente.)
const COMBAT_HEALTH := {"rabbit": 40.0, "hen": 40.0, "goat": 90.0, "deer": 110.0, "wolf": 120.0, "tiger": 200.0}

## Vida máxima de um animal em combate (tabela acima).
static func max_health(kind: String) -> float:
	return float(COMBAT_HEALTH.get(kind, 50.0))


static func hit_damage(sword: bool) -> float:
	return SWORD_DAMAGE if sword else PUNCH_DAMAGE


## Aplica dano ao animal. Devolve true quando o animal morreu.
## O animal guarda "combat_health" à parte do "health" diário, para o
## combate não interferir na simulação de fome/morte natural.
static func hit_animal(animal: Dictionary, damage: float) -> bool:
	if not animal.has("combat_health"):
		animal["combat_health"] = max_health(String(animal.get("kind", "rabbit")))
	animal["combat_health"] = float(animal["combat_health"]) - damage
	return float(animal["combat_health"]) <= 0.0


## Loot da carcaça: carne conforme species.gd (meat), couro para
## predador e presa grande, pele de tigre só para o tigre.
## Devolve {"Carne": n, "Couro": n, "Pele de tigre": n} (só chaves > 0).
static func loot_for(kind: String) -> Dictionary:
	var info: Dictionary = Species.DATA.get(kind, {})
	var loot: Dictionary = {}
	var meat: int = int(info.get("meat", 0))
	if meat > 0:
		loot["Carne"] = meat
	if kind in ["wolf", "tiger", "deer", "goat"]:
		loot["Couro"] = 1
	if kind == "tiger":
		loot["Pele de tigre"] = 1
	return loot


static func attack_damage(kind: String) -> float:
	if kind == "tiger":
		return TIGER_ATTACK_DAMAGE
	if kind == "wolf":
		return WOLF_ATTACK_DAMAGE
	return 0.0


static func label_for(kind: String) -> String:
	var info: Dictionary = Species.DATA.get(kind, {})
	return String(info.get("label", kind))


## Animal mais próximo do jogador dentro do alcance e à frente dele.
## "facing" é a direção do jogador (Vector3 no plano) e "min_dot" o
## cosseno mínimo — igual ao critério do soco em moradores.
static func nearest_animal(habitats: Dictionary, player_pos: Vector3, facing: Vector3, sword: bool) -> Dictionary:
	var best_range: float = SWORD_HIT_RANGE if sword else FIST_HIT_RANGE
	var best: Dictionary = {}
	var origin := Vector2(player_pos.x, player_pos.z)
	var forward := Vector2(facing.x, facing.z)
	if forward.length_squared() < 0.01:
		forward = Vector2(0, 1)
	forward = forward.normalized()
	for habitat in habitats.values():
		for animal in habitat.animals:
			if bool(animal.get("domestic", false)):
				continue
			var delta: Vector2 = Vector2(animal.position) - origin
			var distance: float = delta.length()
			if distance < 0.01 or distance >= best_range:
				continue
			if delta.normalized().dot(forward) < 0.60:
				continue
			best_range = distance
			best = {"habitat": habitat, "animal": animal, "distance": distance}
	return best
