extends RefCounted
## LivingWorld — Regiões / tribos (Fase 2, dados).
##
## O mapa tem 1024x1024 m e o centro da vila inicial é Terrain.VILLAGE =
## Vector2(512, 533) (verificado em scripts/terrain.gd, 1aee006).
## A divisão final é 1 região central + 6 ao redor (plano, seção 2).
##
## ATENÇÃO: os centros abaixo, exceto o da vila inicial, são PROPOSTAS.
## Nenhum deles foi verificado seco/plano no editor — o terreno real só
## pode ser conferido rodando o Godot. Antes de ligar o hook da Fase 2,
## Breno precisa confirmar no editor que o centro da 2ª vila é seco e
## plano (terrain.depth < 0.05 e desnível pequeno). Ver o documento da
## Fase 2 para o passo a passo.
##
## Só a 2ª vila ("floresta", 25 NPCs) faz parte da Fase 2. As outras 5
## regiões são dados para a Fase 7 — nenhuma delas gera moradores ainda.

const FIRST_VILLAGE := Vector2(512.0, 533.0)
# 2ª vila a ~202 m da primeira: longe o bastante para ser outro lugar,
# perto o bastante para a câmera chegar andando em ~2 minutos.
const SECOND_VILLAGE_OFFSET := Vector2(170.0, -110.0)

const REGIONS: Dictionary = {
	"central": {
		"name": "Vila Central", "tribe": "Ribeiros",
		"center": Vector2(512.0, 533.0), "biome": "campo",
		"profession": "agricultor", "surname": "Ribeiro",
		"danger": 0,
	},
	"floresta": {
		"name": "Vila da Floresta", "tribe": "Silvas",
		"center": Vector2(682.0, 423.0), "biome": "floresta",
		"profession": "lenhador", "surname": "Silva",
		"danger": 2,
	},
	"praia": {
		"name": "Vila da Praia", "tribe": "Costas",
		"center": Vector2(300.0, 720.0), "biome": "praia",
		"profession": "pescador", "surname": "Costa",
		"danger": 0,
	},
	"montanha": {
		"name": "Vila da Montanha", "tribe": "Pedrosas",
		"center": Vector2(800.0, 760.0), "biome": "montanha",
		"profession": "artesão", "surname": "Pedrosa",
		"danger": 1,
	},
	"lago": {
		"name": "Vila do Lago", "tribe": "Lagos",
		"center": Vector2(250.0, 300.0), "biome": "lago",
		"profession": "pescador", "surname": "Lagos",
		"danger": 0,
	},
	"areia": {
		"name": "Vila da Areia", "tribe": "Areias",
		"center": Vector2(780.0, 200.0), "biome": "campo_seco",
		"profession": "comerciante", "surname": "Areias",
		"danger": 1,
	},
	"norte": {
		"name": "Vila do Norte", "tribe": "Frias",
		"center": Vector2(450.0, 150.0), "biome": "floresta_fria",
		"profession": "caçador", "surname": "Frias",
		"danger": 3,
	},
}

## Fase 9 — Zonas de perigo (0 seguro .. 3 muito perigoso).
## O nível é dado da região, não medição: lobos rondam a floresta e a
## montanha, e o tigre caça no norte. O jogo avisa ao entrar (world.gd
## update_hud) e o tigre só nasce perto da vila inicial (spawn
## controlado), então o nível 3 é aviso de fauna selvagem, não de
## encontro garantido. Centros fora da vila inicial seguem não
## verificados no editor (ver aviso no topo do arquivo).
const DANGER_LABELS: Array[String] = [
	"Seguro",
	"Cuidado — animais selvagens",
	"Perigoso — lobos por perto",
	"Muito perigoso — território do tigre",
]


static func danger_label(level: int) -> String:
	return DANGER_LABELS[clampi(level, 0, DANGER_LABELS.size() - 1)]


## Nível de perigo da região mais próxima de um ponto (x, z).
static func danger_at(x: float, z: float) -> int:
	var region: Dictionary = REGIONS.get(region_at(x, z), {})
	return int(region.get("danger", 0))


static func region_data(region_id: String) -> Dictionary:
	return REGIONS.get(region_id, {})


static func second_village_center() -> Vector2:
	return FIRST_VILLAGE + SECOND_VILLAGE_OFFSET


## A 2ª vila da Fase 2: 25 NPCs, profissão lenhador, sobrenome Silva.
## region_id é o que liga o morador à tribo — o mesmo campo que
## life/profile.gd já grava em person.life["region_id"].
static func second_village() -> Dictionary:
	return {
		"id": "floresta",
		"name": "Vila da Floresta",
		"tribe": "Silvas",
		"center": second_village_center(),
		"biome": "floresta",
		"profession": "lenhador",
		"surname": "Silva",
		"npc_count": 25,
	}


## Região mais próxima de um ponto (x, z) do mapa.
static func region_at(x: float, z: float) -> String:
	var best := "central"
	var best_d2 := INF
	for region_id in REGIONS.keys():
		var data: Dictionary = REGIONS[region_id]
		var c: Vector2 = data["center"]
		var d2 := Vector2(x - c.x, z - c.y).length_squared()
		if d2 < best_d2:
			best_d2 = d2
			best = region_id
	return best
