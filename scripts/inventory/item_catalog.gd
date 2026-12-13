extends RefCounted

const Survival = preload("res://scripts/player_survival.gd")
const Armory = preload("res://assets/third_party/admurins_freebies/Icons/Freebies_Icons_Armory.png")
const CATEGORIES := ["Tudo", "Alimentos", "Ferramentas", "Equipamento", "Materiais", "Móveis"]
const GEAR_SLOTS := {
	"head": "Cabeça", "torso": "Roupa", "armor": "Peitoral", "legs": "Pernas",
	"gloves": "Mãos", "boots": "Pés", "hand": "Mão principal", "shield": "Escudo",
}
const GARMENT_SLOTS := ["head", "torso", "armor", "legs", "gloves", "boots"]
const EQUIPMENT := {
	"Machado de lenhador": {"slot":"hand", "action":"chop", "label":"Machado"},
	"Picareta": {"slot":"hand", "action":"gather", "label":"Picareta"},
	"Vara de pesca": {"slot":"hand", "action":"fish", "label":"Vara"},
	"Espada curta": {"slot":"hand", "action":"fight", "label":"Espada"},
	"Escudo de madeira": {"slot":"shield", "armor":.22, "label":"Escudo"},
	"Armadura de couro": {"slot":"armor", "armor":.28, "label":"Armadura", "cut":1, "dye":Color("#995c45")},
	"Peitoral reforçado": {"slot":"armor", "armor":.34, "label":"Peitoral", "cut":2, "dye":Color("#596862")},
	"Túnica do viajante": {"slot":"torso", "label":"Túnica", "cut":1, "dye":Color("#47796a")},
	"Casaco de trilha": {"slot":"torso", "label":"Casaco", "cut":2, "dye":Color("#ac6848")},
	"Calças de campo": {"slot":"legs", "label":"Calças", "cut":1, "dye":Color("#97805d")},
	"Calças reforçadas": {"slot":"legs", "armor":.08, "label":"Reforçadas", "cut":2, "dye":Color("#6d5876")},
	"Capuz de linho": {"slot":"head", "label":"Capuz", "cut":1, "dye":Color("#527f67")},
	"Capacete de couro": {"slot":"head", "armor":.09, "label":"Capacete", "cut":2, "dye":Color("#925a36")},
	"Luvas de linho": {"slot":"gloves", "label":"Luvas", "cut":1, "dye":Color("#d1aa76")},
	"Manoplas de couro": {"slot":"gloves", "armor":.06, "label":"Manoplas", "cut":2, "dye":Color("#6f4538")},
	"Botas de trilha": {"slot":"boots", "label":"Botas", "cut":1, "dye":Color("#8d5c40")},
	"Botas altas": {"slot":"boots", "armor":.07, "label":"Botas altas", "cut":2, "dye":Color("#495a46")},
}
const FURNITURE := {
	"Cama de madeira": Vector3(.86, .44, 1.52),
	"Barco de pesca": Vector3(1.15, .49, 2.40),
	"Mesa de madeira": Vector3(1.32, .82, .83),
	"Banco de madeira": Vector3(1.08, .47, .45),
	"Baú de madeira": Vector3(.88, .62, .66),
}
const RECIPES := {
	# A5: kindling tier — bundle four gravetos into one Madeira.
	"Madeira": {"needs":{"Graveto":4}},
	"Cama de madeira": {"needs":{"Madeira":4,"Erva":2}},
	"Barco de pesca": {"needs":{"Madeira":12,"Erva":3}},
	"Machado de lenhador": {"needs":{"Madeira":2,"Pedra":1}},
	"Picareta": {"needs":{"Madeira":2,"Pedra":2}},
	"Vara de pesca": {"needs":{"Madeira":1,"Erva":1}},
	"Espada curta": {"needs":{"Madeira":1,"Pedra":2,"Ferramentas":1},"workshop":true},
	"Escudo de madeira": {"needs":{"Madeira":3,"Erva":1}},
	"Armadura de couro": {"needs":{"Couro":3,"Erva":2},"workshop":true},
	"Peitoral reforçado": {"needs":{"Couro":4,"Madeira":3,"Ferramentas":1},"workshop":true},
	"Túnica do viajante": {"needs":{"Erva":3}},
	"Casaco de trilha": {"needs":{"Erva":4,"Couro":1}},
	"Calças de campo": {"needs":{"Erva":3}},
	"Calças reforçadas": {"needs":{"Erva":2,"Couro":2}},
	"Capuz de linho": {"needs":{"Erva":2}},
	"Capacete de couro": {"needs":{"Couro":2,"Erva":1}},
	"Luvas de linho": {"needs":{"Erva":2}},
	"Manoplas de couro": {"needs":{"Couro":2,"Erva":1}},
	"Botas de trilha": {"needs":{"Couro":1,"Erva":2}},
	"Botas altas": {"needs":{"Couro":2,"Erva":2}},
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
		return "Ferramentas" if EQUIPMENT[item].get("action","") in ["chop","gather","fish"] else "Equipamento"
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
	var slot: String = EQUIPMENT.get(item,{}).get("slot","")
	if slot in GARMENT_SLOTS:
		return "wear_"+slot
	match item:
		"Madeira", "Graveto": return "wood"
		"Tábua", "Tábuas", "Mesa de madeira", "Banco de madeira": return "board"
		"Pedra", "Sal", "Cristal": return "stone"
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
