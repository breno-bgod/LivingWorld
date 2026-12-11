extends RefCounted
## LivingWorld — Gatilhos: tudo por gatilho, ninguém nasce sabendo tudo.
##
## Fase 1 do plano em docs/livingworld-bibliotecas.md.
## Um gatilho é uma regra: quando X acontecer com o NPC, desbloqueie Y.
## O gatilho abre a porta — não empurra o NPC. Depois de desbloqueado,
## ele ainda precisa escolher aprender, e aprender custa tempo e prática.
##
## Bibliotecas que começam abertas: sobrevivência, trabalho, social.
## Todo o resto só entra por gatilho.

const TRIGGERS: Dictionary = {
	"foi_roubado": {
		"unlock_library": "armas_brancas", "unlock_level": 1,
		"description": "Perdeu moedas ou item para outro NPC.",
	},
	"vila_atacada": {
		"unlock_library": "armas_brancas", "unlock_level": 0,
		"description": "Um predador ou ataque atingiu a vila.",
	},
	"viu_luta": {
		"unlock_library": "armas_brancas", "unlock_level": 0,
		"description": "Estava a menos de 10 m de uma luta.",
	},
	"passou_fome": {
		"unlock_library": "cozinha", "unlock_level": 0,
		"description": "Passou 2 dias seguidos sem comida.",
	},
	"viu_cozinhar": {
		"unlock_library": "cozinha", "unlock_level": 0,
		"description": "Estava a menos de 5 m de alguém cozinhando.",
	},
	"viu_plantar": {
		"unlock_library": "agricultura", "unlock_level": 0,
		"description": "Estava a menos de 10 m de um plantio.",
	},
	"vendeu_1_item": {
		"unlock_library": "comercio", "unlock_level": 0,
		"description": "Fez a primeira venda.",
	},
	"venda_falhou_3x": {
		"unlock_library": "comercio", "unlock_level": 1,
		"description": "Tentou vender 3 vezes e ninguém comprou.",
	},
	"viu_construir": {
		"unlock_library": "trabalho", "unlock_level": 1,
		"description": "Estava a menos de 10 m de uma obra.",
	},
	"alguem_doente": {
		"unlock_library": "cura", "unlock_level": 0,
		"description": "Um parente ficou doente.",
	},
	"foi_ensinado": {
		"unlock_library": "", "unlock_level": 0,
		"description": "Um mestre ensinou uma habilidade. A biblioteca é a do professor.",
	},
	"ficou_rico": {
		"unlock_library": "comercio", "unlock_level": 2,
		"description": "Juntou 100 ou mais moedas.",
	},
	"aprendeu_3_habilidades": {
		"unlock_library": "ensinar", "unlock_level": 0,
		"description": "Aprendeu 3 habilidades numa mesma biblioteca. Desbloqueia Ensinar e o título de Mestre.",
	},
	"ensinou_10_npcs": {
		"unlock_library": "ensinar", "unlock_level": 1,
		"description": "Ensinou 10 NPCs. Ganha o título de Ancião e uma escolinha.",
	},
	"sobreviveu_ataque_3x": {
		"unlock_library": "armas_brancas", "unlock_level": 1,
		"description": "Sobreviveu a 3 ataques. Sobe 1 nível em Armas Brancas.",
	},
}

## Títulos de mestre: 3 habilidades numa mesma biblioteca.
const MASTER_TITLES: Dictionary = {
	"armas_brancas": "Mestre em Artes Marciais",
	"comercio": "Mestre Mercador",
	"cozinha": "Mestre Cozinheiro",
	"agricultura": "Mestre Agricultor",
	"cura": "Curandeiro Ancião",
	"trabalho": "Mestre Construtor",
	"sobrevivencia": "Mestre Sobrevivente",
}


static func unlock_for(event: String) -> Dictionary:
	return TRIGGERS.get(event, {})


static func all_events() -> Array:
	return TRIGGERS.keys()


static func master_title(library: String) -> String:
	return String(MASTER_TITLES.get(library, "Mestre"))
