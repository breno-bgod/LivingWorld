extends RefCounted
## LivingWorld — Biblioteca de ações (dados, não comportamento).
##
## Fase 1 do plano em docs/livingworld-bibliotecas.md.
## Cada ação é uma linha de dados: biblioteca, nível, pré-requisitos,
## duração, animação e efeito. O NPC não sabe o que é "pescar" ou
## "negociar" — ele só pergunta a esta tabela o que pode fazer agora.
## Adicionar uma ação nova = adicionar uma linha aqui. Não se mexe no NPC.
##
## Bibliotecas começam trancadas, exceto sobrevivência, trabalho e social
## (nível 0). Todo o resto desbloqueia por gatilho — ver triggers.gd.

const LIBRARIES: Array[String] = [
	"sobrevivencia",
	"trabalho",
	"social",
	"agricultura",
	"cozinha",
	"comercio",
	"armas_brancas",
	"cura",
]

const START_UNLOCKED: Array[String] = [
	"sobrevivencia",
	"trabalho",
	"social",
]

# level = nível mínimo na biblioteca para a ação aparecer no cardápio.
# needs = pré-requisitos em palavras simples, checados por quem executa.
# duration_sec, animation e effect são dados para o executor genérico.
const ACTIONS: Dictionary = {
	"beber_agua": {
		"library": "sobrevivencia", "level": 0,
		"needs": ["perto_de_agua"], "duration_sec": 3.0,
		"animation": "beber", "effect": {"sede": -30},
	},
	"comer": {
		"library": "sobrevivencia", "level": 0,
		"needs": ["tem_comida"], "duration_sec": 5.0,
		"animation": "comer", "effect": {"fome": -28},
	},
	"descansar": {
		"library": "sobrevivencia", "level": 0,
		"needs": ["em_casa"], "duration_sec": 10.0,
		"animation": "sentar", "effect": {"energia": 20},
	},
	"colher_fruta": {
		"library": "sobrevivencia", "level": 0,
		"needs": ["perto_de_planta_com_fruta"], "duration_sec": 4.0,
		"animation": "coletar", "effect": {"comida": 1},
	},
	"acender_fogueira": {
		"library": "sobrevivencia", "level": 1,
		"needs": ["tem_madeira"], "duration_sec": 8.0,
		"animation": "acender", "effect": {"calor": 10},
	},
	"fazer_machado": {
		"library": "sobrevivencia", "level": 2,
		"needs": ["tem_madeira", "tem_pedra"], "duration_sec": 20.0,
		"animation": "construir", "effect": {"item": "machado"},
	},
	"pescar": {
		"library": "sobrevivencia", "level": 2,
		"needs": ["tem_vara_de_pesca", "perto_de_agua"], "duration_sec": 32.0,
		"animation": "pescar", "effect": {"comida": 2},
	},
	"cortar_arvore": {
		"library": "sobrevivencia", "level": 2,
		"needs": ["tem_machado", "perto_de_arvore"], "duration_sec": 20.0,
		"animation": "cortar", "effect": {"madeira": 1},
	},
	"carregar_tabua": {
		"library": "trabalho", "level": 0,
		"needs": ["perto_da_serraria"], "duration_sec": 6.0,
		"animation": "carregar", "effect": {"carga": "tabua"},
	},
	"nivelar_terreno": {
		"library": "trabalho", "level": 1,
		"needs": ["terreno_livre"], "duration_sec": 8.0,
		"animation": "trabalhar", "effect": {"terreno": "nivelado"},
	},
	"construir_casa": {
		"library": "trabalho", "level": 2,
		"needs": ["tem_4_tabuas", "terreno_livre"], "duration_sec": 60.0,
		"animation": "construir", "effect": {"casa": 1},
	},
	"reparar_casa": {
		"library": "trabalho", "level": 1,
		"needs": ["tem_3_tabuas", "perto_de_casa_danificada"], "duration_sec": 15.0,
		"animation": "construir", "effect": {"integridade_casa": 25},
	},
	"cumprimentar": {
		"library": "social", "level": 0,
		"needs": ["perto_de_morador"], "duration_sec": 3.0,
		"animation": "falar", "effect": {"relacao": 1},
	},
	"conversar": {
		"library": "social", "level": 0,
		"needs": ["perto_de_morador"], "duration_sec": 8.0,
		"animation": "falar", "effect": {"relacao": 3},
	},
	"visitar_familia": {
		"library": "social", "level": 0,
		"needs": ["parente_vivo"], "duration_sec": 10.0,
		"animation": "falar", "effect": {"relacao": 5},
	},
	"plantar": {
		"library": "agricultura", "level": 0,
		"needs": ["perto_da_horta"], "duration_sec": 6.0,
		"animation": "plantar", "effect": {"plantio": 1},
	},
	"colher": {
		"library": "agricultura", "level": 1,
		"needs": ["perto_da_horta", "planta_madura"], "duration_sec": 6.0,
		"animation": "coletar", "effect": {"comida": 2},
	},
	"assar_peixe": {
		"library": "cozinha", "level": 1,
		"needs": ["tem_peixe", "perto_da_fogueira"], "duration_sec": 10.0,
		"animation": "cozinhar", "effect": {"comida": 3},
	},
	"vender_item": {
		"library": "comercio", "level": 0,
		"needs": ["tem_item", "perto_de_comprador"], "duration_sec": 8.0,
		"animation": "falar", "effect": {"moedas": 4},
	},
	"negociar_preco": {
		"library": "comercio", "level": 1,
		"needs": ["perto_de_vendedor"], "duration_sec": 8.0,
		"animation": "falar", "effect": {"moedas": 5},
	},
	"fugir": {
		"library": "armas_brancas", "level": 0,
		"needs": ["ameaca_perto"], "duration_sec": 4.0,
		"animation": "correr", "effect": {"seguranca": 10},
	},
	"defender_com_as_maos": {
		"library": "armas_brancas", "level": 1,
		"needs": ["ameaca_perto"], "duration_sec": 5.0,
		"animation": "lutar", "effect": {"seguranca": 5},
	},
	"colher_erva": {
		"library": "cura", "level": 0,
		"needs": ["perto_de_erva"], "duration_sec": 5.0,
		"animation": "coletar", "effect": {"erva": 1},
	},
}


static func get_action(action_id: String) -> Dictionary:
	return ACTIONS.get(action_id, {})


static func libraries() -> Array:
	return LIBRARIES.duplicate()


static func actions_for_library(library: String) -> Array:
	var out: Array = []
	for action_id in ACTIONS.keys():
		var action: Dictionary = ACTIONS[action_id]
		if String(action.get("library", "")) == library:
			out.append(action_id)
	return out


## Devolve só as ações que um NPC pode escolher agora:
## biblioteca desbloqueada E nível do NPC >= nível da ação.
## unlocked = Array[String] de bibliotecas desbloqueadas.
## levels = Dictionary {biblioteca: nível atual}.
static func available_actions(unlocked: Array, levels: Dictionary) -> Array:
	var out: Array = []
	for action_id in ACTIONS.keys():
		var action: Dictionary = ACTIONS[action_id]
		var library: String = String(action.get("library", ""))
		if not unlocked.has(library):
			continue
		var need_level: int = int(action.get("level", 0))
		var have_level: int = int(levels.get(library, 0))
		if have_level >= need_level:
			out.append(action_id)
	return out
