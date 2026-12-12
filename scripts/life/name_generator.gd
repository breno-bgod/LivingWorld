extends RefCounted
## LivingWorld — Gerador de nomes (nome + sobrenome, sem número).
##
## Fase 1 do plano em docs/livingworld-bibliotecas.md.
## Substitui a lista fixa de 13 nomes de society.gd, que repetia
## "Ana 2", "Bento 3" depois do 13º morador. O sobrenome passa de
## pai para filho, então vira família de verdade. O ID interno do NPC
## continua existindo no código, mas nunca aparece na tela.

const FIRST_NAMES: Array[String] = [
	"Ana", "Bento", "Clara", "Davi", "Eva", "Félix", "Helena", "Ivo",
	"Lia", "Miguel", "Nina", "Otávio", "Rosa", "Caio", "Lara", "Theo",
	"Maya", "Rui", "Sara", "Tiago", "Alice", "Bruno", "Carla", "Diego",
	"Elisa", "Fabio", "Gabi", "Hugo", "Inês", "João", "Kira", "Lucas",
	"Mara", "Nico", "Olga", "Pedro", "Quim", "Rita", "Saulo", "Tina",
	"Vitor",
]

# Sobrenomes por tribo/região. A tribo central usa "central".
# 40 nomes x 20 sobrenomes = 800 combinações por tribo, antes de
# contar segundo sobrenome ou apelido de profissão.
const SURNAMES: Dictionary = {
	"central": ["Ribeiro", "Costa", "Martins", "Ferreira", "Almeida"],
	"floresta": ["Silva", "Carvalho", "Pinheiro", "Ramos", "Folha"],
	"praia": ["Costa", "Marinho", "Ondas", "Peixe", "Salgado"],
	"montanha": ["Pedrosa", "Rocha", "Ferro", "Monte", "Brito"],
	"lago": ["Lagos", "Pato", "Junco", "Barco", "Rede"],
	"areia": ["Areias", "Dunas", "Vento", "Estrada", "Ouro"],
	"norte": ["Frias", "Neves", "Lobo", "Urso", "Gelo"],
}

const TRIBES: Array[String] = [
	"central", "floresta", "praia", "montanha", "lago", "areia", "norte",
]


# Fase 13: sabor de nomes por raça (só o primeiro nome muda; o
# sobrenome continua o da tribo/família, como antes).
const FIRST_NAMES_BY_RACE: Dictionary = {
	"elf": ["Aelina", "Lirien", "Cael", "Sylva", "Elowen", "Faelar", "Nimue", "Maelis", "Vael", "Ithila", "Orin", "Selune", "Aerin", "Lóris", "Thessa", "Elarion", "Naiara", "Fenris", "Aluna", "Corvin"],
	"dwarf": ["Borin", "Dagra", "Thrum", "Bofra", "Norin", "Dwal", "Kilda", "Filna", "Ondra", "Glona", "Bifra", "Bomba", "Thora", "Disa", "Frera", "Grima", "Haldor", "Rúna", "Sten", "Bruna"],
}


static func first_name(rng: RandomNumberGenerator) -> String:
	return FIRST_NAMES[rng.randi_range(0, FIRST_NAMES.size() - 1)]


static func first_name_for_race(rng: RandomNumberGenerator, race_id: String) -> String:
	var list: Array = FIRST_NAMES_BY_RACE.get(race_id, [])
	if list.is_empty():
		return first_name(rng)
	return String(list[rng.randi_range(0, list.size() - 1)])


## Nome completo com sabor da raça: primeiro nome da raça,
## sobrenome da tribo (identidade de família/lugar não muda).
static func full_name_race(rng: RandomNumberGenerator, tribe: String, race_id: String) -> String:
	return first_name_for_race(rng, race_id) + " " + surname(rng, tribe)


static func surname(rng: RandomNumberGenerator, tribe: String = "central") -> String:
	var list: Array = SURNAMES.get(tribe, SURNAMES["central"])
	return String(list[rng.randi_range(0, list.size() - 1)])


static func full_name(rng: RandomNumberGenerator, tribe: String = "central") -> String:
	return first_name(rng) + " " + surname(rng, tribe)


## Nome de um filho: primeiro nome novo, sobrenome herdado dos pais.
static func child_name(rng: RandomNumberGenerator, parent_surname: String) -> String:
	return first_name(rng) + " " + parent_surname


## Se duas pessoas tiverem o nome completo igual, diferencia-se pelo
## apelido da profissão — nunca por número ("Ana 2").
static func display_name(full: String, profession: String) -> String:
	if profession.is_empty():
		return full
	return full + ", " + profession
