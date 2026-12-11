extends RefCounted

const Survival = preload("res://scripts/player_survival.gd")
const Armory = preload("res://assets/third_party/admurins_freebies/Icons/Freebies_Icons_Armory.png")
const CATEGORIES := ["Tudo", "Alimentos", "Ferramentas", "Equipamento", "Materiais", "Móveis"]
const GEAR_SLOTS := {"hand": "Mão", "shield": "Escudo", "armor": "Armadura"}
const EQUIPMENT := {
	"Machado de lenhador": {"slot":"hand", "action":"chop", "label":"Machado"},
	"Picareta": {"slot":"hand", "action":"gather", "label":"Picareta"},
	"Vara de pesca": {"slot":"hand", "action":"fish", "label":"Vara"},
	"Espada curta": {"slot":"hand", "action":"fight", "label":"Espada"},
	"Escudo de madeira": {"slot":"shield", "armor":.22, "label":"Escudo"},
	"Armadura de couro": {"slot":"armor", "armor":.28, "label":"Armadura"},
}
const FURNITURE := {
	"Cama de madeira": Vector3(.86, .44, 1.52),
	"Barco de pesca": Vector3(1.15, .49, 2.40),
	"Mesa de madeira": Vector3(1.32, .82, .83),
	"Banco de madeira": Vector3(1.08, .47, .45),
	"Baú de madeira": Vector3(.88, .62, .66),
}
const RECIPES := {
	"Cama de madeira": {"needs":{"Madeira":4,"Erva":2}},
	"Barco de pesca": {"needs":{"Madeira":12,"Erva":3}},
	"Machado de lenhador": {"needs":{"Madeira":2,"Pedra":1}},
	"Picareta": {"needs":{"Madeira":2,"Pedra":2}},
	"Vara de pesca": {"needs":{"Madeira":1,"Erva":1}},
	"Espada curta": {"needs":{"Madeira":1,"Pedra":2,"Ferramentas":1},"workshop":true},
	"Escudo de madeira": {"needs":{"Madeira":3,"Erva":1}},
	"Armadura de couro": {"needs":{"Couro":3,"Erva":2},"workshop":true},
	"Sopa de hortaliças": {"needs":{"Hortaliças":2}},
	"Mesa de madeira": {"needs":{"Madeira":5}},
	"Banco de madeira": {"needs":{"Madeira":3}},
	"Baú de madeira": {"needs":{"Madeira":4,"Pedra":1}},
}
const ART := {
	"Machado de lenhador": preload("res://assets/third_party/pixel_rpg_starter/tiles/axe_wood_splitting_01.png"),
	"Picareta": preload("res://assets/third_party/pixel_rpg_starter/tiles/pickaxe_01.png"),
	"Espada curta": preload("res://assets/third_party/pixel_rpg_starter/tiles/short_sword_01.png"),
	"Maçã": preload("res://assets/third_party/pixel_rpg_starter/tiles/apple_red_01.png"),
	"Sopa de hortaliças": preload("res://assets/third_party/pixel_rpg_starter/tiles/cabbage_01.png"),
	"Hortaliças": preload("res://assets/third_party/pixel_rpg_starter/tiles/carrot_01.png"),
	"Amora": preload("res://assets/third_party/pixel_rpg_starter/tiles/blackberry_01.png"),
	"Baú de madeira": preload("res://assets/third_party/pixel_rpg_starter/tiles/chest_closed_01.png"),
}
const ARMORY_CELLS := {"Escudo de madeira": Vector2i(0, 1), "Armadura de couro": Vector2i(1, 2)}

static var atlas_icons: Dictionary = {}

static func is_food(item: String) -> bool:
	return Survival.FOOD.has(item) or item == Survival.WATER_ITEM

static func group(item: String) -> String:
	if is_food(item):
		return "Alimentos"
	if FURNITURE.has(item):
		return "Móveis"
	if EQUIPMENT.has(item):
		return "Equipamento" if item in ["Espada curta", "Escudo de madeira", "Armadura de couro"] else "Ferramentas"
	return "Ferramentas" if item == "Ferramentas" else "Materiais"

static func icon(item: String) -> Texture2D:
	if ART.has(item):
		return ART[item]
	if ARMORY_CELLS.has(item):
		if not atlas_icons.has(item):
			var tile := AtlasTexture.new()
			tile.atlas = Armory
			tile.region = Rect2(Vector2(ARMORY_CELLS[item])*32.0, Vector2(32,32))
			tile.filter_clip = true
			atlas_icons[item] = tile
		return atlas_icons[item]
	return null

static func glyph(item: String) -> String:
	match item:
		"Madeira": return "wood"
		"Tábua", "Tábuas", "Mesa de madeira", "Banco de madeira": return "board"
		"Pedra", "Sal": return "stone"
		"Água": return "water"
		"Erva", "Flor silvestre": return "leaf"
		"Vara de pesca", "Lambari", "Traíra", "Sardinha", "Robalo": return "fish"
		"Machado de lenhador", "Picareta", "Ferramentas": return "axe"
		"Morango silvestre", "Amora", "Araçá": return "berry"
		_: return "food" if is_food(item) else "box"

static func short_name(item: String) -> String:
	match item:
		"Mesa de madeira": return "Mesa"
		"Banco de madeira": return "Banco"
		"Baú de madeira": return "Baú"
		"Sopa de hortaliças": return "Sopa"
		"Ração de viagem": return "Ração"
		_: return EQUIPMENT.get(item, {}).get("label", item)
