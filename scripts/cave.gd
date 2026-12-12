extends RefCounted
## LivingWorld — Interior da Gruta Fria (Fase 14).
##
## A Boca da Gruta Fria (exploration_zones.gd, Fase 11) ganha um
## interior jogável: 3 câmaras ligadas por passagens, construídas
## por código com primitivas (caixas, cilindros e esferas) sobre o
## terreno real, sem modelo esculpido e sem arte de outro jogo.
## Mecânica genérica de sobrevivência/exploração em versão própria:
## entrar fundo por recompensa maior, luz como recurso, voltar vivo.
##
## Como funciona (decisões desta fase, documentadas em
## docs/livingworld-fase14-gruta.md):
## - O interior fica logo atrás da boca (norte do lugar), com
##   paredes de pedra com colisão. A entrada é pelo verbo de
##   interagir (E/toque Pegar/X) no monte da boca: o jogador
##   atravessa o entulho para a câmara de entrada e sai pelo mesmo
##   ponto. Montaria não entra (desmonta na boca) e companheiros
##   esperam do lado de fora (world.gd update_taming).
## - Câmera ortográfica sem reescrita: as paredes do lado da
##   câmera (+X/+Z) são baixas (recorte/cutaway) e as do fundo
##   (-X/-Z) são altas. A escuridão vem do ambiente: dentro da
##   gruta o mundo escurece o ambiente e o sol (world.gd
##   update_atmosphere) e a tocha existente (T/toque Tocha, luz
##   local de 6 m em local_lights.gd) vira a luz do jogador.
## - Sem tocha, o raio de visão útil cai para 1,6 m: loot só pode
##   ser recolhido de perto e o aviso de ataque do lobo fica vago.
##   Não é morte instantânea — é risco.
## - Layout determinístico pela seed: mesma seed, mesma gruta
##   (espelho leste/oeste e posição de estalagmites/cristais
##   variam pela seed, sem gastar o RNG do mundo).
## - Fauna: 2 lobos + 1 coelho num habitat próprio da gruta
##   (ecosystem/engine.gd add_cave_habitat), presos aos limites da
##   gruta. O tigre nunca entra — o território dele é a superfície
##   do Norte Frio. Morcegos ficaram para depois (documentado).
## - Pressão: frio e desgaste crescem com a profundidade, reusando
##   o sistema de pressão da Fase 11 (drain + temp_offset).
## - Save: estado próprio ("cave" em world_save.gd). Quem salva
##   dentro da gruta acorda na boca ao carregar — opção segura,
##   sem depender da geometria exata do load.

const Geo = preload("res://scripts/geometry.gd")

## Raio (m) para entrar/sair pela boca com o verbo de interagir.
const ENTER_RADIUS := 3.4
## Raio (m) para recolher o loot de uma câmara.
const LOOT_RADIUS := 3.0
## Raio de luz da tocha acesa (mesmo alcance da luz local real).
const TORCH_RADIUS := 6.0
## Raio de visão útil sem tocha (só o chão aos pés).
const DARK_RADIUS := 1.6
## Item raro da gruta: pegar o Cristal e voltar vivo à Vila
## Central fecha a missão "Voltar vivo com o Cristal da gruta".
const RARE_ITEM := "Cristal"

## Câmaras em coordenadas locais da gruta (x = leste, y do Rect2 =
## z do mundo, +z = sul, onde fica a boca). "rect" define onde o
## jogador está; "loot" é recolhido uma vez só, com o verbo de
## interagir perto do ponto de loot da câmara.
const CHAMBERS: Dictionary = {
	"entrada": {
		"name": "Câmara da Entrada", "rect": Rect2(-9.0, 5.0, 18.0, 9.0),
		"danger": 1, "drain": 1.15, "temp_offset": -4.0,
		"loot": {"Erva": 2, "Hortaliças": 1},
		"loot_point": Vector2(5.0, 11.0),
		"warning": "Ar frio e cheiro de terra molhada. Cogumelos crescem perto da entrada.",
		"lore": "Cogumelos e ervas na penumbra da entrada. Alguém já parou aqui antes — há marcas de fogueira antiga.",
	},
	"covil": {
		"name": "Câmara do Covil", "rect": Rect2(-18.0, -6.0, 20.5, 11.0),
		"danger": 2, "drain": 1.30, "temp_offset": -6.0,
		"loot": {"Couro": 1, "Pedra": 2},
		"loot_point": Vector2(-15.0, -4.0),
		"warning": "Ossos no chão e cheiro de lobo. O covil é aqui — prepare a esquiva.",
		"lore": "Um covil de lobos no meio da gruta. Ossos de presas antigas e um couro esquecido entre as pedras.",
	},
	"passagem": {
		"name": "Passagem do Fundo", "rect": Rect2(2.5, -2.0, 15.5, 7.0),
		"danger": 2, "drain": 1.35, "temp_offset": -7.0,
		"loot": {},
		"loot_point": Vector2(10.0, 1.0),
		"warning": "A passagem estreita e o frio aperta. O fundo fica logo ali.",
		"lore": "",
	},
	"fundo": {
		"name": "Câmara do Fundo", "rect": Rect2(2.5, -14.0, 15.5, 12.0),
		"danger": 3, "drain": 1.50, "temp_offset": -9.0,
		"loot": {"Cristal": 2, "Ferramentas": 1},
		"loot_point": Vector2(15.0, -11.0),
		"warning": "Cristais na pedra e um frio que morde. Pegue o Cristal e volte vivo.",
		"lore": "No fundo, cristais crescem da pedra fria e brilham com a tocha. Vale a viagem — se voltar.",
	},
}

const CHAMBER_ORDER: Array[String] = ["entrada", "covil", "passagem", "fundo"]

## Paredes locais {a, b, h}: segmentos de pedra com colisão.
## Lado da câmera (+X/+Z) baixo (recorte); fundo alto. O vão da
## boca (sul, x -2,2..2,2) é fechado por entulho — entra e sai
## pelo verbo de interagir, não andando.
const WALLS: Array[Dictionary] = [
	{"a": Vector2(-18, -14), "b": Vector2(18, -14), "h": 3.4},
	{"a": Vector2(-18, -14), "b": Vector2(-18, 14), "h": 3.4},
	{"a": Vector2(18, -14), "b": Vector2(18, 5), "h": 1.0},
	{"a": Vector2(18, 5), "b": Vector2(9, 14), "h": 1.0},
	{"a": Vector2(9, 14), "b": Vector2(2.2, 14), "h": 1.0},
	{"a": Vector2(-2.2, 14), "b": Vector2(-18, 14), "h": 1.0},
	{"a": Vector2(-2.2, 14), "b": Vector2(2.2, 14), "h": 1.3, "rubble": true},
	{"a": Vector2(-18, 5), "b": Vector2(-11, 5), "h": 3.2},
	{"a": Vector2(-7, 5), "b": Vector2(9, 5), "h": 3.2},
	{"a": Vector2(9, 5), "b": Vector2(9, 14), "h": 1.0},
	{"a": Vector2(2.5, -14), "b": Vector2(2.5, -6), "h": 3.2},
	{"a": Vector2(2.5, 1), "b": Vector2(2.5, 5), "h": 3.2},
]

## Ponto de nascimento dentro da gruta e ponto de saída (locais).
const SPAWN_INSIDE := Vector2(0.0, 11.0)
const EXIT_POINT := Vector2(0.0, 12.6)
## Covil dos lobos (local) — centro do habitat da gruta.
const DEN_POINT := Vector2(-9.0, 0.0)
## Limites locais da gruta (para prender a fauna da gruta).
const LOCAL_BOUNDS := Rect2(-18.0, -14.0, 36.0, 28.0)


## A seed decide o espelho leste/oeste: mesma seed, mesma gruta.
static func mirrored(seed_value: int) -> bool:
	return absi(seed_value) % 2 == 1


static func local_to_world(center: Vector2, local: Vector2, seed_value: int) -> Vector2:
	var x := -local.x if mirrored(seed_value) else local.x
	return center + Vector2(x, local.y)


static func world_to_local(center: Vector2, world_pos: Vector2, seed_value: int) -> Vector2:
	var rel := world_pos - center
	return Vector2(-rel.x if mirrored(seed_value) else rel.x, rel.y)


## Câmara de um ponto local ("" = fora das câmaras).
static func chamber_at(local: Vector2) -> String:
	for chamber_id in ["fundo", "entrada", "covil", "passagem"]:
		var rect: Rect2 = CHAMBERS[chamber_id]["rect"]
		if rect.has_point(local):
			return chamber_id
	return ""


static func chamber_data(chamber_id: String) -> Dictionary:
	return CHAMBERS.get(chamber_id, {})


## Pressão do ambiente dentro da gruta: frio e desgaste por
## profundidade, no mesmo formato de ExplorationZones.pressure.
static func pressure_for(chamber_id: String) -> Dictionary:
	var data := chamber_data(chamber_id)
	if data.is_empty():
		return {"drain": 1.0, "temp_offset": 0.0, "warning": ""}
	return {
		"drain": float(data["drain"]),
		"temp_offset": float(data["temp_offset"]),
		"warning": String(data["warning"]),
	}


## Raio de luz útil: tocha acesa enxerga longe; sem tocha, só os pés.
static func light_radius(torch_on: bool) -> float:
	return TORCH_RADIUS if torch_on else DARK_RADIUS


## Dá para ver/recolher algo a esta distância com esta luz?
static func can_see(distance: float, torch_on: bool) -> bool:
	return distance <= light_radius(torch_on)


## Queda de luz com a distância (1 = colado, 0 = fora do raio).
## Função pura para o smoke test e para qualquer efeito futuro.
static func light_falloff(distance: float, torch_on: bool) -> float:
	var radius := light_radius(torch_on)
	if distance >= radius:
		return 0.0
	return clampf(1.0 - distance / radius, 0.0, 1.0)


## Hash determinístico 0..1 (mesmo truque de exploration_zones).
static func _hash01(seed_value: int, index: int, salt: float) -> float:
	return fposmod(sin(float(seed_value) * 12.9898 + float(index) * 78.233 + salt) * 43758.5453, 1.0)


## Pontos de decoração determinísticos (estalagmites, cristais,
## cogumelos) dentro de uma câmara. Mesma seed = mesmos pontos.
static func decor_points(seed_value: int, chamber_id: String, count: int, salt: float) -> Array:
	var rect: Rect2 = CHAMBERS[chamber_id]["rect"]
	var points: Array = []
	for i in count:
		var a := _hash01(seed_value, i, salt)
		var b := _hash01(seed_value, i, salt + 41.7)
		points.append(Vector2(
			rect.position.x + 1.5 + a * maxf(1.0, rect.size.x - 3.0),
			rect.position.y + 1.5 + b * maxf(1.0, rect.size.y - 3.0)))
	return points


## Estado guardado no save (world_save.gd, campo "cave").
static func initial_state() -> Dictionary:
	return {"entered": false, "deep_reached": false, "looted": [], "carrying_crystal": false, "inside": false}


static func valid(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	for key in ["entered", "deep_reached", "carrying_crystal", "inside"]:
		if data.has(key) and not data[key] is bool:
			return false
	if data.has("looted"):
		if not data["looted"] is Array:
			return false
		for chamber_id in data["looted"]:
			if not CHAMBERS.has(String(chamber_id)):
				return false
	return true


## Recolhe o loot de uma câmara uma vez só. {} = já recolhido.
static func take_loot(state: Dictionary, chamber_id: String) -> Dictionary:
	var data := chamber_data(chamber_id)
	if data.is_empty():
		return {}
	var loot: Dictionary = data["loot"]
	if loot.is_empty():
		return {}
	var looted: Array = state.get("looted", [])
	if chamber_id in looted:
		return {}
	looted.append(chamber_id)
	state["looted"] = looted
	if loot.has(RARE_ITEM):
		state["carrying_crystal"] = true
	return loot.duplicate()


## Procura um sítio seco para a gruta atrás da boca (norte do
## lugar). Vector2.INF = nenhum sítio seco (a gruta não nasce,
## como os lugares da Fase 11 sem terra seca).
static func find_site(terrain, poi_point: Vector2) -> Vector2:
	for offset in [Vector2(0, -19), Vector2(6, -20), Vector2(-6, -20), Vector2(0, -25)]:
		var center: Vector2 = poi_point + Vector2(offset)
		var dry := true
		for gx in range(-18, 19, 6):
			for gz in range(-14, 15, 6):
				var p: Vector2 = center + Vector2(float(gx), float(gz))
				if p.x < 8.0 or p.y < 8.0 or p.x > 1016.0 or p.y > 1016.0 or terrain.depth(p.x, p.y) > 0.12:
					dry = false
					break
			if not dry:
				break
		if dry:
			return center
	return Vector2.INF


static func _material(color: Color, emission := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if emission > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	return material


static func _box_visual(parent: Node3D, size: Vector3, at: Vector3, color: Color, yaw := 0.0, emission := 0.0) -> void:
	var part := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	part.position = at
	part.rotation.y = yaw
	part.material_override = _material(color, emission)
	parent.add_child(part)


static func _sphere_visual(parent: Node3D, radius: float, at: Vector3, color: Color, squash := 1.0) -> void:
	var part := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	part.mesh = mesh
	part.position = at
	part.scale.y = squash
	part.material_override = _material(color)
	parent.add_child(part)


static func _cone_visual(parent: Node3D, radius: float, height: float, at: Vector3, color: Color) -> void:
	var part := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.03
	mesh.bottom_radius = radius
	mesh.height = height
	part.mesh = mesh
	part.position = at
	part.material_override = _material(color)
	parent.add_child(part)


## Constrói a gruta no mundo. Devolve {} sem sítio seco; senão
## {node, center, bounds, entrance_out, spawn_inside, exit_point,
## loot_points, den} com pontos em coordenadas do mundo (Vector3
## com a altura do terreno, Vector2 para center/bounds/den).
static func build(world, poi_point: Vector3, seed_value: int) -> Dictionary:
	var terrain = world.terrain
	var poi2 := Vector2(poi_point.x, poi_point.z)
	var center := find_site(terrain, poi2)
	if not center.is_finite():
		return {}
	var node := Node3D.new()
	node.name = "GrutaFria"
	world.add_child(node)
	var stone := Color("#6b6459")
	var dark_stone := Color("#4a453d")
	var floor_colors := {"entrada": Color("#3a3f45"), "covil": Color("#2e3238"), "passagem": Color("#2b3038"), "fundo": Color("#252b34")}
	# Chão escuro em azulejos sobre o terreno (só visual; o chão
	# de verdade continua sendo o terreno, como no resto do jogo).
	for gx in range(-18, 18, 4):
		for gz in range(-14, 14, 4):
			var local := Vector2(float(gx) + 2.0, float(gz) + 2.0)
			var chamber_id := chamber_at(local)
			if chamber_id == "":
				continue
			var w := local_to_world(center, local, seed_value)
			var y: float = terrain.height(w.x, w.y)
			_box_visual(node, Vector3(4.3, 0.08, 4.3), Vector3(w.x, y + 0.03, w.y), floor_colors[chamber_id])
	# Paredes com colisão (Geo.solid_shape, camada de estrutura —
	# o jogador bate nelas como nas casas).
	for wall in WALLS:
		var a: Vector2 = local_to_world(center, wall["a"], seed_value)
		var b: Vector2 = local_to_world(center, wall["b"], seed_value)
		var mid := (a + b) * 0.5
		var length := a.distance_to(b)
		var yaw := -atan2(b.y - a.y, b.x - a.x)
		var base: float = minf(terrain.height(a.x, a.y), terrain.height(b.x, b.y))
		base = minf(base, terrain.height(mid.x, mid.y)) - 0.8
		var height := float(wall["h"]) + 0.8
		var size := Vector3(length, height, 1.1)
		var at := Vector3(mid.x, base + height * 0.5, mid.y)
		var shape := BoxShape3D.new()
		shape.size = size
		Geo.solid_shape(node, shape, Transform3D(Basis(Vector3.UP, yaw), at))
		if bool(wall.get("rubble", false)):
			for i in 5:
				var t := float(i) / 4.0
				var p := a.lerp(b, t)
				_sphere_visual(node, 0.55 + _hash01(seed_value, i, 7.0) * 0.3, Vector3(p.x, terrain.height(p.x, p.y) + 0.4, p.y), dark_stone)
		else:
			_box_visual(node, size, at, stone if float(wall["h"]) > 2.0 else dark_stone, yaw)
	# Lábio de teto nas paredes do fundo (só visual, reforça a
	# leitura de "dentro da pedra" sem esconder o jogador).
	var north := local_to_world(center, Vector2(0, -13.2), seed_value)
	_box_visual(node, Vector3(36.0, 0.35, 2.2), Vector3(north.x, terrain.height(north.x, north.y) + 3.6, north.y), dark_stone)
	# Estalagmites, cristais e cogumelos determinísticos.
	for point in decor_points(seed_value, "entrada", 4, 3.0):
		var w := local_to_world(center, point, seed_value)
		_cone_visual(node, 0.32, 1.0, Vector3(w.x, terrain.height(w.x, w.y) + 0.5, w.y), stone)
	for point in decor_points(seed_value, "covil", 7, 5.0):
		var w := local_to_world(center, point, seed_value)
		_cone_visual(node, 0.4, 1.4, Vector3(w.x, terrain.height(w.x, w.y) + 0.7, w.y), dark_stone)
	for point in decor_points(seed_value, "fundo", 6, 9.0):
		var w := local_to_world(center, point, seed_value)
		_cone_visual(node, 0.36, 1.2, Vector3(w.x, terrain.height(w.x, w.y) + 0.6, w.y), dark_stone)
	for point in decor_points(seed_value, "fundo", 5, 13.0):
		var w := local_to_world(center, point, seed_value)
		_box_visual(node, Vector3(0.2, 0.8, 0.2), Vector3(w.x, terrain.height(w.x, w.y) + 0.35, w.y), Color("#9fd8e8"), _hash01(seed_value, 3, 13.0) * TAU, 0.7)
	for point in decor_points(seed_value, "covil", 2, 17.0):
		var w := local_to_world(center, point, seed_value)
		_box_visual(node, Vector3(0.16, 0.55, 0.16), Vector3(w.x, terrain.height(w.x, w.y) + 0.25, w.y), Color("#8fc7d9"), 0.4, 0.5)
	# Cogumelos da entrada + pontos de loot visíveis.
	var loot_points: Dictionary = {}
	for chamber_id in CHAMBER_ORDER:
		var data: Dictionary = CHAMBERS[chamber_id]
		if (data["loot"] as Dictionary).is_empty():
			continue
		var w := local_to_world(center, data["loot_point"], seed_value)
		var y: float = terrain.height(w.x, w.y)
		loot_points[chamber_id] = Vector3(w.x, y, w.y)
		if chamber_id == "entrada":
			for i in 6:
				var p := w + Vector2.from_angle(float(i) * TAU / 6.0) * 0.8
				_cone_visual(node, 0.09, 0.3, Vector3(p.x, terrain.height(p.x, p.y) + 0.15, p.y), Color("#d8cbb2"))
				_sphere_visual(node, 0.2, Vector3(p.x, terrain.height(p.x, p.y) + 0.32, p.y), Color("#a85f3d"), 0.55)
		elif chamber_id == "covil":
			_box_visual(node, Vector3(0.9, 0.55, 0.9), Vector3(w.x, y + 0.28, w.y), Color("#7a5230"))
			for i in 3:
				_cone_visual(node, 0.06, 0.5, Vector3(w.x + 0.9 + float(i) * 0.25, y + 0.1, w.y + 0.4), Color("#e8e2d2"))
		else:
			for i in 3:
				_box_visual(node, Vector3(0.26, 1.1, 0.26), Vector3(w.x + float(i - 1) * 0.45, y + 0.5, w.y), Color("#bfeaf7"), float(i) * 0.5, 1.0)
	# Ossos do covil (leitura de perigo antes da luta).
	var den2 := local_to_world(center, DEN_POINT, seed_value)
	for i in 4:
		var p := den2 + Vector2.from_angle(float(i) * 1.7) * 1.6
		_cone_visual(node, 0.07, 0.55, Vector3(p.x, terrain.height(p.x, p.y) + 0.1, p.y), Color("#e8e2d2"))
	var spawn2 := local_to_world(center, SPAWN_INSIDE, seed_value)
	var exit2 := local_to_world(center, EXIT_POINT, seed_value)
	return {
		"node": node,
		"center": center,
		"bounds": Rect2(center + LOCAL_BOUNDS.position, LOCAL_BOUNDS.size),
		"entrance_out": Vector3(poi2.x, terrain.height(poi2.x, poi2.y), poi2.y),
		"spawn_inside": Vector3(spawn2.x, terrain.height(spawn2.x, spawn2.y), spawn2.y),
		"exit_point": Vector3(exit2.x, terrain.height(exit2.x, exit2.y), exit2.y),
		"loot_points": loot_points,
		"den": den2,
	}
