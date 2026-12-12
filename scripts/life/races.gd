extends RefCounted
## LivingWorld — Raças como variação de dados (Fase 13).
##
## Três povos sobre o MESMO rig de primitivas + esqueleto: nenhuma
## raça é um modelo novo. O que muda é dado — proporções aplicadas ao
## rig existente (altura, largura dos ombros, comprimento dos membros),
## um traço primitivo simples (orelhas do elfo, barba do anão),
## modificadores pequenos de corpo, uma biblioteca inicial no nível 0
## (ninguém nasce sabendo tudo: o resto continua por gatilho), afinidade
## de XP em 1–2 bibliotecas, tolerância a zonas e sabor de nomes.
## Quando o Breno trocar os personagens pelos modelos 3D dele, esta
## tabela continua valendo — só a camada visual muda.
##
## Equilíbrio (gamestack difficulty-and-balancing): nenhuma raça domina.
## O elfo é rápido e frágil; o anão é lento, forte e aguenta dano; o
## humano é o meio-termo sem fraqueza. Modificadores entre 0.82 e 1.20.
## O combate Souls não muda de ritmo: custos de stamina, i-frames e
## timings são os mesmos — só o tamanho do fôlego varia um pouco.

const IDS: Array[String] = ["human", "elf", "dwarf"]
const DEFAULT_ID := "human"

const DATA: Dictionary = {
	"human": {
		"label": "Humano",
		"line": "O povo das margens e das estradas. Sem fraqueza clara: aprende um pouco de tudo e negocia com qualquer um.",
		# Proporções do rig (multiplicadores sobre o corpo base).
		"height": 1.0, "width": 1.0, "limb": 1.0, "feature": "",
		# Corpo.
		"speed": 1.0, "stamina": 1.0, "carry": 1.0,
		"health_regen": 1.0, "damage_dealt": 1.0, "damage_taken": 1.0,
		# Conhecimento: uma biblioteca inicial no nível 0 + afinidade.
		"starting_library": "comercio",
		"xp_affinity": {"comercio": 1.15, "social": 1.15},
		# Zonas onde o corpo rende melhor (dreno de esforço menor).
		"affinity_regions": ["central", "praia", "areia"],
		"affinity_drain": 0.9,
		# Distribuição por tribo/região (peso relativo no nascimento).
		"region_weights": {"central": 60, "floresta": 25, "praia": 55, "montanha": 25, "lago": 50, "areia": 55, "norte": 30},
		"greeting": "Oi. Tudo bem por aí?",
	},
	"elf": {
		"label": "Elfo da Mata",
		"line": "Alto, esguio e rápido. Vive da mata: colhe melhor, corre mais e recupera o fôlego depressa — mas o corpo aguenta menos pancada.",
		"height": 1.08, "width": 0.88, "limb": 1.06, "feature": "ears",
		"speed": 1.12, "stamina": 1.10, "carry": 0.90,
		"health_regen": 1.10, "damage_dealt": 1.0, "damage_taken": 1.10,
		"starting_library": "agricultura",
		"xp_affinity": {"agricultura": 1.25, "armas_brancas": 1.25},
		"affinity_regions": ["floresta", "norte", "lago"],
		"affinity_drain": 0.85,
		"region_weights": {"central": 15, "floresta": 60, "praia": 15, "montanha": 10, "lago": 30, "areia": 10, "norte": 35},
		"greeting": "A mata te trouxe até aqui. Sente-se, viajante.",
	},
	"dwarf": {
		"label": "Anão da Pedra",
		"line": "Baixo, largo e forte. Gente de pedra e forja: carrega mais, bate mais forte e segura o dano — mas anda devagar.",
		"height": 0.82, "width": 1.18, "limb": 0.88, "feature": "beard",
		"speed": 0.90, "stamina": 1.15, "carry": 1.20,
		"health_regen": 1.0, "damage_dealt": 1.10, "damage_taken": 0.90,
		"starting_library": "armas_brancas",
		"xp_affinity": {"trabalho": 1.25, "armas_brancas": 1.25},
		"affinity_regions": ["montanha", "norte"],
		"affinity_drain": 0.85,
		"region_weights": {"central": 25, "floresta": 15, "praia": 10, "montanha": 65, "lago": 20, "areia": 35, "norte": 35},
		"greeting": "Hm. Chegou inteiro, pelo menos. Fala.",
	},
}


static func is_known(race_id: Variant) -> bool:
	return race_id is String and DATA.has(String(race_id))


## Id válido ou o padrão humano (save antigo/corrompido nunca quebra).
static func sanitize(race_id: Variant) -> String:
	return String(race_id) if is_known(race_id) else DEFAULT_ID


static func data_of(race_id: Variant) -> Dictionary:
	return DATA[sanitize(race_id)]


static func label_of(race_id: Variant) -> String:
	return String(data_of(race_id).get("label", "Humano"))


static func race_of_person(person: Dictionary) -> String:
	return sanitize(person.get("race_id", DEFAULT_ID))


static func index_of(race_id: Variant) -> int:
	return IDS.find(sanitize(race_id))


static func id_at(index: int) -> String:
	return IDS[clampi(index, 0, IDS.size() - 1)]


## Modificador numérico da raça (1.0 = sem mudança).
static func modifier(race_id: Variant, key: String) -> float:
	return float(data_of(race_id).get(key, 1.0))


## Fôlego máximo do jogador da raça (base 100 do combate Souls).
static func stamina_max(race_id: Variant, base: float) -> float:
	return base * modifier(race_id, "stamina")


## Dreno de esforço na zona: afinidade reduz, fora dela é 1.0.
static func zone_drain(race_id: Variant, region_id: String) -> float:
	var data := data_of(race_id)
	if region_id in data.get("affinity_regions", []):
		return float(data.get("affinity_drain", 1.0))
	return 1.0


## Biblioteca que a raça já conhece no nível 0 ao nascer/criar.
static func starting_library(race_id: Variant) -> String:
	return String(data_of(race_id).get("starting_library", ""))


## Multiplicador de XP da raça numa biblioteca (1.0 sem afinidade).
static func xp_multiplier(person: Dictionary, library: String) -> float:
	var affinity: Dictionary = data_of(race_of_person(person)).get("xp_affinity", {})
	return float(affinity.get(library, 1.0))


## Sorteia a raça de um morador novo pela tribo/região: floresta
## puxa elfo, montanha puxa anão, centro é misto com maioria humana.
static func roll_for_region(rng: RandomNumberGenerator, region_id: String) -> String:
	var total := 0
	for race_id in IDS:
		total += int(DATA[race_id].get("region_weights", {}).get(region_id, 10))
	var roll := rng.randi_range(1, maxi(total, 1))
	for race_id in IDS:
		roll -= int(DATA[race_id].get("region_weights", {}).get(region_id, 10))
		if roll <= 0:
			return race_id
	return DEFAULT_ID


## Raça do filho: herda de um dos pais. Pais da mesma raça -> essa
## raça. Pais diferentes -> 50/50 entre os dois (sem meio-sangue
## nesta fase). Sem pais conhecidos -> sorteio da região.
static func inherit(rng: RandomNumberGenerator, parent_races: Array, region_id: String) -> String:
	var known: Array[String] = []
	for race_id in parent_races:
		if is_known(race_id):
			known.append(String(race_id))
	if known.is_empty():
		return roll_for_region(rng, region_id)
	if known.size() == 1 or known[0] == known[1]:
		return known[0]
	return known[rng.randi_range(0, 1)]


## Linha de descrição honesta para o criador de personagem:
## mostra os números, sem esconder modificador.
static func describe(race_id: Variant) -> String:
	var data := data_of(race_id)
	var parts: Array[String] = [String(data.get("line", ""))]
	parts.append("Velocidade %s · Fôlego %s · Carga %s" % [
		_pct(float(data.get("speed", 1.0))), _pct(float(data.get("stamina", 1.0))), _pct(float(data.get("carry", 1.0)))])
	parts.append("Dano causado %s · Dano sofrido %s · Recuperação %s" % [
		_pct(float(data.get("damage_dealt", 1.0))), _pct(float(data.get("damage_taken", 1.0))), _pct(float(data.get("health_regen", 1.0)))])
	var library_labels := {"comercio": "Comércio", "agricultura": "Agricultura", "armas_brancas": "Armas brancas"}
	parts.append("Começa conhecendo: %s (nível 0). O resto se aprende por gatilho, como todo mundo." % String(library_labels.get(starting_library(race_id), starting_library(race_id))))
	return "\n".join(parts)


static func _pct(value: float) -> String:
	var delta := roundi((value - 1.0) * 100.0)
	if delta == 0:
		return "normal"
	return "%+d%%" % delta
