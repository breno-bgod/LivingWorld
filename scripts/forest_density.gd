extends RefCounted
## LivingWorld — Floresta densa em manchas (Fase 6).
##
## Problema (verificado em scripts/trees.gd): 1.150 árvores sorteadas
## uniformemente em 1024x1024 m = 1 árvore a cada ~900 m², ~30 m uma da
## outra. O jogo só mostra árvores num raio de 65 m, então o jogador vê
## umas 10-15 árvores soltas — nunca uma floresta.
##
## Solução: manchas. 14 manchas de 40-60 m de raio, densidade 5-8x maior
## dentro da mancha e quase nada fora. O teto de árvores sobe de 1.150
## para 3.500, mas SÓ dentro das manchas. A grama sobe de 1.600 tufos
## num raio de 25 m para 6.000 num raio de 40 m (MultiMesh, mesmo sistema).
##
## CHAVE DESLIGADA POR PADRÃO: DENSE_FOREST_ENABLED = false. Enquanto
## estiver false, trees.gd e ground_cover.gd se comportam exatamente
## como hoje. Para ligar, ver docs/livingworld-fase6-floresta.md.
## Este módulo é lógica pura (sem cena, sem nó) e pode ser testado sem
## abrir o Godot.

const DENSE_FOREST_ENABLED := false

const CLUSTER_COUNT := 14
const CLUSTER_RADIUS_MIN := 40.0
const CLUSTER_RADIUS_MAX := 60.0
const MAP_MIN := 64.0
const MAP_MAX := 960.0

const TREE_CAP_CURRENT := 1150
const TREE_CAP_DENSE := 3500
const TREE_TRIES := 9000

const GRASS_CAPACITY_CURRENT := 1600
const GRASS_CAPACITY_DENSE := 6000
const GRASS_RADIUS_CURRENT := 25
const GRASS_RADIUS_DENSE := 40


## Centros das manchas, determinísticos para uma seed (mesma seed do mundo).
static func cluster_centers(seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 9001
	var centers: Array = []
	for i in range(CLUSTER_COUNT):
		centers.append(Vector2(
			rng.randf_range(MAP_MIN, MAP_MAX),
			rng.randf_range(MAP_MIN, MAP_MAX)))
	return centers


## Raio de uma mancha (40-60 m), determinístico pelo índice.
static func cluster_radius(index: int, seed_value: int) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 9100 + index * 17
	return rng.randf_range(CLUSTER_RADIUS_MIN, CLUSTER_RADIUS_MAX)


## Densidade de floresta num ponto: 1.0 no centro da mancha, caindo até
## 0.05 fora de qualquer mancha. É o que faz a floresta ter borda.
static func density_at(x: float, z: float, seed_value: int) -> float:
	var centers: Array = cluster_centers(seed_value)
	var best := 0.05
	for i in range(centers.size()):
		var c: Vector2 = centers[i]
		var d: float = Vector2(x - c.x, z - c.y).length()
		var r: float = cluster_radius(i, seed_value)
		if d <= r:
			best = maxf(best, 1.0 - (d / r) * 0.5)
	return best


## Um ponto aleatório dentro de uma mancha sorteada (disco uniforme).
static func clustered_position(rng: RandomNumberGenerator, seed_value: int) -> Vector2:
	var centers: Array = cluster_centers(seed_value)
	var index: int = rng.randi_range(0, centers.size() - 1)
	var c: Vector2 = centers[index]
	var r: float = cluster_radius(index, seed_value)
	var angle: float = rng.randf() * TAU
	var dist: float = sqrt(rng.randf()) * r
	return Vector2(c.x + cos(angle) * dist, c.y + sin(angle) * dist)


## Deve nascer uma árvore neste ponto? Probabilidade por bioma e densidade.
## Floresta dentro da mancha: ~90%. Campo dentro da mancha: ~14%.
## Fora da mancha: floresta ~15%, campo ~2% (árvore solta, como hoje).
static func should_spawn_tree(x: float, z: float, biome: String, rng: RandomNumberGenerator, seed_value: int) -> bool:
	var density: float = density_at(x, z, seed_value)
	if biome == "forest":
		return rng.randf() < 0.15 + 0.75 * density
	if biome == "field":
		return rng.randf() < 0.02 + 0.12 * density
	return false


## Quantas árvores cabem com a floresta densa ligada.
static func tree_cap() -> int:
	return TREE_CAP_DENSE if DENSE_FOREST_ENABLED else TREE_CAP_CURRENT


## Configuração da grama com a floresta densa ligada.
static func grass_settings() -> Dictionary:
	if DENSE_FOREST_ENABLED:
		return {"capacity": GRASS_CAPACITY_DENSE, "radius": GRASS_RADIUS_DENSE}
	return {"capacity": GRASS_CAPACITY_CURRENT, "radius": GRASS_RADIUS_CURRENT}
