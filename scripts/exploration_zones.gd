extends RefCounted
## LivingWorld — Exploração (Fase 11): gradiente perigo/recompensa,
## recursos por bioma, lugares descobríveis e pressão do ambiente.
##
## Inspiração de mecânica genérica de jogos de sobrevivência/exploração
## (sair da zona segura, ir mais fundo por recompensa maior, descobrir
## lugares, voltar vivo) — tudo aqui é versão própria do LivingWorld:
## nomes, lugares, tabelas e primitivas criados para este mundo, sem
## arte, criatura, mapa, texto ou UI copiados de outro jogo.
##
## Este módulo é dados + funções puras + primitivas por código (igual
## tutorial.gd). O mundo (world.gd) regista descoberta/loot/missões, a
## UI mostra no mapa (map_canvas.gd) e o save guarda o estado
## (world_save.gd, campo "exploration_zones").
##
## As zonas constroem sobre o danger 0..3 de regions.gd (não mudam os
## valores de lá): cada região ganha achados, ameaças, equipamento
## recomendado, nível sugerido, deslocamento de temperatura e ritmo
## de desgaste. Centros de região fora da vila inicial continuam NÃO
## verificados no editor (aviso em regions.gd) — os lugares abaixo
## procuram terra seca em anéis ao redor do ponto sorteado e, se não
## acharem, simplesmente não nascem (sem quebrar o jogo).

const Regions = preload("res://scripts/regions.gd")

## Raio (m) em que um lugar conta como descoberto ao aproximar.
const DISCOVER_RADIUS := 18.0
## Raio (m) para recolher o loot de um lugar descoberto com E/toque.
const LOOT_RADIUS := 4.0
## Itens raros: pegar um e voltar à Vila Central fecha a missão
## "Voltar vivo com um recurso raro" (quests.gd).
const RARE_ITEMS: Array[String] = ["Ferramentas", "Sal"]

## Tabela de zonas por região (regions.gd). "finds" usa só nomes de
## item que já existem no jogo (flora.gd, item_catalog.gd, pesca).
const ZONES: Dictionary = {
	"central": {
		"name": "Clareira da Vila", "reward": 0,
		"finds": ["Erva", "Morango silvestre", "Graveto", "Pedra"],
		"threats": ["Coelho", "Galinha"],
		"gear": "Nenhum — zona de aprendizado", "level": 1,
		"temp_offset": 0.0, "drain": 1.0,
		"hint": "Perto de casa: colha, corte e aprenda sem pressa.",
	},
	"praia": {
		"name": "Margem Salgada", "reward": 1,
		"finds": ["Sal", "Junco", "Lambari", "Sardinha"],
		"threats": ["Água funda", "Maré"],
		"gear": "Vara de pesca", "level": 2,
		"temp_offset": 2.0, "drain": 1.05,
		"hint": "A margem dá sal e peixe; a água funda cansa rápido.",
	},
	"lago": {
		"name": "Águas Calmas", "reward": 1,
		"finds": ["Junco", "Traíra", "Robalo", "Erva"],
		"threats": ["Água funda"],
		"gear": "Vara de pesca", "level": 2,
		"temp_offset": 0.0, "drain": 1.05,
		"hint": "Pesca boa e ruínas antigas na margem.",
	},
	"areia": {
		"name": "Campo Seco", "reward": 2,
		"finds": ["Sal", "Pedra", "Capim-dourado"],
		"threats": ["Calor", "Lobo ocasional"],
		"gear": "Água na mochila e chapéu/capuz", "level": 3,
		"temp_offset": 5.0, "drain": 1.2,
		"hint": "Quente e seco: leve água. O Marco das Três Pedras guarda sal.",
	},
	"montanha": {
		"name": "Pedra Alta", "reward": 2,
		"finds": ["Pedra", "Capim-dourado", "Ferramentas"],
		"threats": ["Frio de altitude", "Lobo"],
		"gear": "Picareta, casaco e espada curta", "level": 4,
		"temp_offset": -4.0, "drain": 1.2,
		"hint": "Pedra farta e, raramente, ferramentas perdidas entre as rochas.",
	},
	"floresta": {
		"name": "Mata Fechada", "reward": 3,
		"finds": ["Madeira", "Samambaia", "Amora", "Araçá", "Couro"],
		"threats": ["Lobos"],
		"gear": "Espada curta, escudo e comida", "level": 5,
		"temp_offset": -1.0, "drain": 1.3,
		"hint": "Madeira e fruta, mas é território de lobo — não entre à noite sem preparo.",
	},
	"norte": {
		"name": "Norte Frio", "reward": 3,
		"finds": ["Ferramentas", "Pedra", "Couro", "Pele de tigre"],
		"threats": ["Tigre", "Frio"],
		"gear": "Armadura de couro, espada, escudo e ração", "level": 7,
		"temp_offset": -6.0, "drain": 1.45,
		"hint": "O mais fundo que dá para ir: frio, tigre e a Boca da Gruta Fria.",
	},
}

## Recursos por bioma do terreno (terrain.biome): o que cada chão
## entrega. "bonus" é a tabela do achado extra ao colher (world.gd).
const BIOME_RESOURCES: Dictionary = {
	"shore": {"finds": ["Sal", "Junco", "Pedra"], "note": "Margem: sal e junco; peixe na água ao lado."},
	"water": {"finds": ["Lambari", "Traíra", "Sardinha", "Robalo"], "note": "Pesque da margem com a vara (R/toque Pescar)."},
	"forest": {"finds": ["Madeira", "Samambaia", "Amora", "Araçá", "Maçã"], "note": "Mata: madeira, ervas e fruta de estação."},
	"field": {"finds": ["Erva", "Morango silvestre", "Flor silvestre", "Pedra"], "note": "Campo: erva para corda/roupa e fruta rasteira."},
	"mountain": {"finds": ["Pedra", "Capim-dourado", "Ferramentas"], "note": "Pedra alta: pedra farta, ferramentas raras."},
}

## Fauna por nível de perigo (population.gd seed): presa fraca perto
## do spawn, predador mais fundo. O tigre NUNCA entra aqui — continua
## só por spawn controlado (Fase 9, teto 1).
const CREATURE_COUNTS_BY_DANGER: Dictionary = {
	0: {"rabbit": 16, "deer": 8, "wolf": 0, "goat": 8, "hen": 10},
	1: {"rabbit": 12, "deer": 10, "wolf": 1, "goat": 8, "hen": 6},
	2: {"rabbit": 8, "deer": 10, "wolf": 3, "goat": 6, "hen": 4},
	3: {"rabbit": 6, "deer": 8, "wolf": 5, "goat": 4, "hen": 2},
}

## Lugares descobríveis (nomes e desenhos próprios, primitivas por
## código). Posição = centro da região + offset + variação pela seed
## do mundo (determinística: mesma seed, mesmo lugar). Loot pequeno,
## uma vez só; a lore vai para o diário do estado.
const POIS: Array[Dictionary] = [
	{
		"id": "ruinas_ribeiro", "kind": "ruins", "region": "lago",
		"name": "Ruínas do Ribeiro Velho", "offset": Vector2(55.0, 40.0),
		"loot": {"Pedra": 2, "Ração de viagem": 1},
		"lore": "Colunas caídas de quem morou aqui antes da vila. Alguém deixou ração seca entre as pedras.",
	},
	{
		"id": "acampamento_mata", "kind": "camp", "region": "floresta",
		"name": "Acampamento Abandonado", "offset": Vector2(-60.0, 55.0),
		"loot": {"Madeira": 3, "Couro": 1},
		"lore": "Restos de fogueira e um couro esquecido. Quem acampou aqui saiu com pressa.",
	},
	{
		"id": "arvore_mae", "kind": "tree", "region": "floresta",
		"name": "Árvore Mãe", "offset": Vector2(70.0, -65.0),
		"loot": {"Erva": 3, "Amora": 2},
		"lore": "A maior árvore da mata. Dá para ver a copa de longe — um farol verde para não se perder.",
	},
	{
		"id": "nascente_pedra_lisa", "kind": "spring", "region": "montanha",
		"name": "Nascente da Pedra Lisa", "offset": Vector2(-75.0, -40.0),
		"loot": {"Água": 2, "Hortaliças": 2},
		"lore": "Água fria escorre pela pedra lisa e forma um poço raso. Ponto de parada de quem sobe.",
	},
	{
		"id": "marco_tres_pedras", "kind": "monument", "region": "areia",
		"name": "Marco das Três Pedras", "offset": Vector2(-55.0, 60.0),
		"loot": {"Sal": 2, "Ferramentas": 1},
		"lore": "Três pedras altas encostadas uma na outra, marcando o caminho do campo seco. Ao pé, sal e ferramentas de viajante.",
	},
	{
		"id": "gruta_fria", "kind": "cave", "region": "norte",
		"name": "Boca da Gruta Fria", "offset": Vector2(60.0, -35.0),
		"loot": {"Ferramentas": 1, "Pedra": 3},
		"lore": "Uma boca escura na pedra do norte, soprando ar frio. Dá para entrar (E/toque Pegar) — leve a tocha (T) e prepare-se para o covil de lobos e o Cristal do fundo.",
	},
]


static func zone_for_region(region_id: String) -> Dictionary:
	return ZONES.get(region_id, ZONES["central"])


## Zona de um ponto do mapa: região mais próxima (regions.gd) + a
## linha da tabela + o danger oficial da região.
static func zone_at(x: float, z: float) -> Dictionary:
	var region_id := Regions.region_at(x, z)
	var zone: Dictionary = zone_for_region(region_id).duplicate()
	zone["region"] = region_id
	zone["danger"] = Regions.danger_at(x, z)
	zone["region_name"] = String(Regions.region_data(region_id).get("name", region_id))
	return zone


static func resources_for_biome(biome: String) -> Array:
	var row: Dictionary = BIOME_RESOURCES.get(biome, {})
	return row.get("finds", [])


## Achado extra ao colher, pela tabela do bioma. "roll" 0..1 vem do
## mundo; função pura para o smoke test. "" = sem achado extra.
static func bonus_for_biome(biome: String, roll: float) -> String:
	match biome:
		"shore":
			return "Sal" if roll < 0.35 else ""
		"mountain":
			if roll < 0.10:
				return "Ferramentas"
			return "Pedra" if roll < 0.45 else ""
		"forest":
			return "Erva" if roll < 0.30 else ""
		"field":
			return "Erva" if roll < 0.25 else ""
	return ""


static func creature_counts_at(x: float, z: float) -> Dictionary:
	var danger := clampi(Regions.danger_at(x, z), 0, 3)
	return CREATURE_COUNTS_BY_DANGER[danger].duplicate()


## Pressão do ambiente numa zona: ritmo de desgaste (multiplica o
## esforço em player_survival.advance), deslocamento de temperatura
## e aviso legível para o HUD. Zona segura de dia não avisa nada;
## noite em perigo 2+ e água funda avisam sempre.
static func pressure(zone: Dictionary, night: bool, depth: float) -> Dictionary:
	var drain := float(zone.get("drain", 1.0))
	var warning := ""
	if depth > 1.8:
		drain *= 1.3
		warning = "Água funda: nadar cansa rápido. Volte para a margem se estiver sem fôlego."
	elif night and int(zone.get("danger", 0)) >= 2:
		drain *= 1.15
		warning = "Noite em %s: predadores caçam no escuro. %s" % [String(zone.get("name", "")), Regions.danger_label(int(zone.get("danger", 0)))]
	elif float(zone.get("temp_offset", 0.0)) <= -5.0:
		warning = "Frio de %s: casaco e comida quente ajudam. %s" % [String(zone.get("name", "")), String(zone.get("hint", ""))]
	elif float(zone.get("temp_offset", 0.0)) >= 5.0:
		warning = "Calor de %s: a sede aperta mais rápido. Leve água (H bebe)." % String(zone.get("name", ""))
	return {"drain": drain, "temp_offset": float(zone.get("temp_offset", 0.0)), "warning": warning}


static func poi_by_id(poi_id: String) -> Dictionary:
	for poi in POIS:
		if String(poi["id"]) == poi_id:
			return poi
	return {}


## Variação determinística pela seed (sem gastar o RNG do mundo):
## mesma seed + mesmo lugar = mesmo ponto, em qualquer máquina.
static func _jitter(seed_value: int, index: int) -> Vector2:
	var a := fposmod(sin(float(seed_value) * 12.9898 + float(index) * 78.233) * 43758.5453, 1.0)
	var b := fposmod(sin(float(seed_value) * 26.651 + float(index) * 14.317) * 28001.8384, 1.0)
	return Vector2((a - 0.5) * 36.0, (b - 0.5) * 36.0)


static func poi_point(poi: Dictionary, seed_value: int) -> Vector2:
	var center: Vector2 = Regions.region_data(String(poi["region"])).get("center", Regions.FIRST_VILLAGE)
	var index := POIS.find(poi)
	var point: Vector2 = center + Vector2(poi["offset"]) + _jitter(seed_value, maxi(0, index))
	return point.clamp(Vector2(10.0, 10.0), Vector2(1014.0, 1014.0))


## Procura terra seca em anéis ao redor do ponto (centros de região
## não verificados podem cair em água/morro). Vector2.INF = não achou.
static func find_dry_point(terrain, point: Vector2) -> Vector2:
	for ring in [0.0, 6.0, 12.0, 20.0, 30.0, 42.0, 56.0]:
		var steps := 1 if ring == 0.0 else 8
		for i in steps:
			var candidate: Vector2 = point + Vector2.from_angle(float(i) * TAU / float(steps)) * float(ring)
			if candidate.x < 8.0 or candidate.y < 8.0 or candidate.x > 1016.0 or candidate.y > 1016.0:
				continue
			if terrain.depth(candidate.x, candidate.y) <= 0.12:
				return candidate
	return Vector2.INF


## Estado guardado no save: lugares descobertos, loot já recolhido,
## diário (lore) e se o jogador carrega um recurso raro de volta.
static func initial_state() -> Dictionary:
	return {"discovered": [], "looted": [], "journal": [], "carrying_rare": false}


static func valid(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	for key in ["discovered", "looted"]:
		if data.has(key):
			if not data[key] is Array:
				return false
			for poi_id in data[key]:
				if poi_by_id(String(poi_id)).is_empty():
					return false
	if data.has("journal") and not data["journal"] is Array:
		return false
	if data.has("carrying_rare") and not data["carrying_rare"] is bool:
		return false
	return true


## Marca descoberto + escreve no diário. true só na primeira vez.
static func discover(state: Dictionary, poi_id: String) -> bool:
	var poi := poi_by_id(poi_id)
	if poi.is_empty():
		return false
	var discovered: Array = state.get("discovered", [])
	if poi_id in discovered:
		return false
	discovered.append(poi_id)
	state["discovered"] = discovered
	var journal: Array = state.get("journal", [])
	journal.append("%s — %s" % [String(poi["name"]), String(poi["lore"])])
	state["journal"] = journal
	return true


static func is_discovered(state: Dictionary, poi_id: String) -> bool:
	return poi_id in state.get("discovered", [])


## Recolhe o loot uma vez só. {} = já recolhido ou lugar inválido.
static func take_loot(state: Dictionary, poi_id: String) -> Dictionary:
	var poi := poi_by_id(poi_id)
	if poi.is_empty() or not is_discovered(state, poi_id):
		return {}
	var looted: Array = state.get("looted", [])
	if poi_id in looted:
		return {}
	looted.append(poi_id)
	state["looted"] = looted
	var loot: Dictionary = poi["loot"].duplicate()
	for item in loot:
		if String(item) in RARE_ITEMS:
			state["carrying_rare"] = true
	return loot


## Primitivas por código (mesmo método da mira do tutorial): caixa,
## cilindro e esfera com material simples. Sem modelo esculpido.
static func _part(parent: Node3D, mesh: Mesh, offset: Vector3, color: Color, tilt := Vector3.ZERO) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = offset
	part.rotation = tilt
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	part.material_override = material
	parent.add_child(part)


static func _box(parent: Node3D, size: Vector3, offset: Vector3, color: Color, tilt := Vector3.ZERO) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	_part(parent, mesh, offset, color, tilt)


static func _cylinder(parent: Node3D, radius: float, height: float, offset: Vector3, color: Color, tilt := Vector3.ZERO) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.85
	mesh.bottom_radius = radius
	mesh.height = height
	_part(parent, mesh, offset, color, tilt)


static func _sphere(parent: Node3D, radius: float, offset: Vector3, color: Color) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	_part(parent, mesh, offset, color)


static func _build_poi(parent: Node3D, kind: String) -> void:
	var stone := Color("#8d8577")
	var dark_stone := Color("#5d574c")
	var wood := Color("#7a5230")
	match kind:
		"ruins":
			for i in 4:
				var angle := float(i) * TAU / 4.0 + 0.4
				var at := Vector3(cos(angle) * 2.2, 0.0, sin(angle) * 2.2)
				_cylinder(parent, 0.32, 1.1 + float(i % 3) * 0.7, at + Vector3(0, 0.7, 0), stone)
			_box(parent, Vector3(2.4, 0.4, 0.6), Vector3(0, 0.2, 0.6), dark_stone, Vector3(0, 0.5, 0.06))
		"camp":
			for i in 3:
				var angle := float(i) * TAU / 3.0
				_cylinder(parent, 0.07, 2.2, Vector3(cos(angle) * 0.9, 0.9, sin(angle) * 0.9), wood, Vector3(sin(angle) * 0.5, 0, -cos(angle) * 0.5))
			_box(parent, Vector3(0.8, 0.6, 0.8), Vector3(1.4, 0.3, 0.4), Color("#9a7448"))
			for i in 6:
				var angle := float(i) * TAU / 6.0
				_sphere(parent, 0.16, Vector3(cos(angle) * 0.55, 0.1, sin(angle) * 0.55), dark_stone)
		"tree":
			_cylinder(parent, 1.05, 8.5, Vector3(0, 4.25, 0), Color("#5f4128"))
			_sphere(parent, 3.4, Vector3(0, 10.2, 0), Color("#3f6b3a"))
			_sphere(parent, 2.4, Vector3(2.2, 8.6, 0.8), Color("#4a7a42"))
			_sphere(parent, 2.2, Vector3(-2.1, 8.9, -0.7), Color("#356030"))
		"spring":
			_box(parent, Vector3(3.2, 2.6, 1.0), Vector3(0, 1.3, -1.2), stone, Vector3(-0.12, 0, 0))
			_box(parent, Vector3(0.7, 2.2, 0.12), Vector3(0, 1.1, -0.62), Color("#7fb6c9"))
			_cylinder(parent, 1.5, 0.16, Vector3(0, 0.08, 0.7), Color("#5f97ad"))
		"monument":
			for i in 3:
				var angle := float(i) * TAU / 3.0
				_box(parent, Vector3(0.9, 4.6, 0.7), Vector3(cos(angle) * 1.15, 2.1, sin(angle) * 1.15), dark_stone, Vector3(sin(angle) * 0.22, angle, -cos(angle) * 0.22))
		"cave":
			_box(parent, Vector3(1.4, 3.6, 2.6), Vector3(-1.7, 1.7, 0), dark_stone, Vector3(0, 0, 0.16))
			_box(parent, Vector3(1.4, 3.6, 2.6), Vector3(1.7, 1.7, 0), dark_stone, Vector3(0, 0, -0.16))
			_box(parent, Vector3(4.6, 1.3, 2.8), Vector3(0, 3.7, 0), stone, Vector3(0.05, 0, 0.03))
			_sphere(parent, 1.25, Vector3(0, 1.15, 0.55), Color("#10151a"))


## Cria os lugares no mundo. Devolve {poi_id: {"node", "point"}} só
## com os que acharam terra seca; os outros ficam para o editor
## conferir (documentado na Fase 11).
static func spawn_pois(world, seed_value: int) -> Dictionary:
	var spawned: Dictionary = {}
	for poi in POIS:
		var dry := find_dry_point(world.terrain, poi_point(poi, seed_value))
		if not dry.is_finite():
			continue
		var node := Node3D.new()
		node.name = "Lugar_" + String(poi["id"])
		node.position = Vector3(dry.x, world.terrain.height(dry.x, dry.y), dry.y)
		world.add_child(node)
		_build_poi(node, String(poi["kind"]))
		spawned[String(poi["id"])] = {"node": node, "point": node.position}
	return spawned
