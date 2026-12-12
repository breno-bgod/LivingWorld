extends RefCounted
## LivingWorld — Gerenciador das 7 tribos (Fase 7).
##
## Escala do plano (seção 2): 2 tribos com 25 NPCs (Fase 2) -> 7 tribos
## com 40 NPCs cada (esta fase, 280 no total) -> 80 cada (560) SÓ depois
## de medir o FPS. O passo para 80 está marcado como pendente
## (SCALE_TO_80_PENDING) e NÃO é feito aqui.
##
## Este módulo é plano de spawn em dados: ele diz QUEM nasce em cada
## tribo (nome, sobrenome, idade, profissão), mas não cria morador nenhum
## no jogo. Criar os moradores é o hook em docs/livingworld-fase7-sete-tribos.md
## (uma instância de Society por região, com region_id).

const Regions = preload("res://scripts/regions.gd")
const NameGenerator = preload("res://scripts/life/name_generator.gd")
const Races = preload("res://scripts/life/races.gd")

const TRIBES_FIRST_SCALE := 40
const TRIBES_FINAL_SCALE := 80
const SCALE_TO_80_PENDING := true

const TRIBE_CULTURE: Dictionary = {
	"central": {"festival": "Festa das Sementes", "food": "pão"},
	"floresta": {"festival": "Festa da Madeira", "food": "ensopado de caça"},
	"praia": {"festival": "Festa do Mar", "food": "peixe assado"},
	"montanha": {"festival": "Festa da Pedra", "food": "pão de pedra"},
	"lago": {"festival": "Festa do Lago", "food": "peixe defumado"},
	"areia": {"festival": "Feira do Sol", "food": "tâmara"},
	"norte": {"festival": "Festa do Inverno", "food": "caldo de ervas"},
}


## Identidade completa de uma tribo: região + cultura.
static func tribe_identity(region_id: String) -> Dictionary:
	var region: Dictionary = Regions.region_data(region_id)
	if region.is_empty():
		return {}
	var culture: Dictionary = TRIBE_CULTURE.get(region_id, {})
	var identity: Dictionary = region.duplicate()
	identity["festival"] = String(culture.get("festival", ""))
	identity["food"] = String(culture.get("food", ""))
	return identity


## Todas as 7 tribos, na ordem do plano.
static func all_tribes() -> Array:
	return ["central", "floresta", "praia", "montanha", "lago", "areia", "norte"]


## Plano de spawn de uma tribo: npc_count fichas (nome, idade, sexo,
## profissão, região). Sem Actor, sem nó — só dados, como VirtualResident.
## O sobrenome vem da tribo (ex.: Silva na floresta) e o nome completo
## nunca tem número: NameGenerator já garante "nome + sobrenome".
static func spawn_plan(region_id: String, npc_count: int = TRIBES_FIRST_SCALE, seed_value: int = 1000) -> Array:
	var identity: Dictionary = tribe_identity(region_id)
	if identity.is_empty():
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + abs(region_id.hash()) % 100000
	var plan: Array = []
	for i in range(npc_count):
		var age: float = rng.randf_range(1.0, 70.0)
		# Fase 13: raça sorteada pela região, nome com sabor da raça.
		var race_id: String = Races.roll_for_region(rng, region_id)
		plan.append({
			"id": i,
			"race_id": race_id,
			"name": NameGenerator.full_name_race(rng, region_id, race_id),
			"age": age,
			"sex": rng.randi_range(0, 1),
			"career": String(identity.get("profession", "morador")),
			"profession": String(identity.get("profession", "morador")),
			"region_id": region_id,
			"tribe": String(identity.get("tribe", "")),
			"surname": String(identity.get("surname", "")),
			"alive": true,
		})
	return plan


## Plano de spawn das 7 tribos juntas (40 cada = 280 moradores).
static func all_tribes_plan(npc_count: int = TRIBES_FIRST_SCALE, seed_value: int = 1000) -> Dictionary:
	var out := {}
	for region_id in all_tribes():
		out[region_id] = spawn_plan(region_id, npc_count, seed_value)
	return out


## Total de moradores no plano atual.
static func total_npcs(npc_count: int = TRIBES_FIRST_SCALE) -> int:
	return all_tribes().size() * npc_count


## Região de um ponto do mapa (delega para Regions).
static func region_at(x: float, z: float) -> String:
	return Regions.region_at(x, z)
