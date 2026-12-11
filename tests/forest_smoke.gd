extends SceneTree

## Smoke test da Fase 6: floresta em manchas e grama densa.
## Só dados — não carrega cena nem cria nó. Rodar no editor/CLI:
##   godot --headless -s res://tests/forest_smoke.gd
## Segue o padrão de tests/knowledge_smoke.gd: conta falhas, imprime
## "FOREST_SMOKE: N failures" e sai com 0 (ok) ou 1 (falha).

const ForestDensity = preload("res://scripts/forest_density.gd")

var failures := 0


func _initialize() -> void:
	call_deferred("run")


func check(value: bool, label: String) -> void:
	if not value:
		failures += 1
		push_error("TEST FAILED: " + label)


func run() -> void:
	var seed_value := 7241
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	# 14 manchas, todas dentro do mapa.
	var centers: Array = ForestDensity.cluster_centers(seed_value)
	check(centers.size() == 14, "14 manchas de floresta")
	for c in centers:
		check(c.x >= 64.0 and c.x <= 960.0 and c.y >= 64.0 and c.y <= 960.0, "mancha dentro do mapa")
	# Mesma seed, mesmos centros (determinístico).
	var again: Array = ForestDensity.cluster_centers(seed_value)
	check(again[0] == centers[0] and again[13] == centers[13], "centros deterministicos por seed")

	# Densidade: alta no centro da mancha, baixa longe de todas.
	var first: Vector2 = centers[0]
	var inside: float = ForestDensity.density_at(first.x, first.y, seed_value)
	check(inside >= 0.9, "densidade alta no centro da mancha")
	var far_away := 0.0
	var found_far := false
	for x in range(0, 1024, 64):
		for z in range(0, 1024, 64):
			var d: float = ForestDensity.density_at(float(x), float(z), seed_value)
			if d <= 0.06:
				far_away = d
				found_far = true
				break
		if found_far:
			break
	check(found_far, "existe ponto fora das manchas")
	check(far_away <= 0.06, "densidade baixa fora das manchas")

	# Posições em mancha ficam dentro de uma mancha e dentro do mapa.
	for i in range(50):
		var p: Vector2 = ForestDensity.clustered_position(rng, seed_value)
		check(p.x >= 0.0 and p.x <= 1024.0 and p.y >= 0.0 and p.y <= 1024.0, "posicao em mancha dentro do mapa")
		var nearest := INF
		for c in centers:
			nearest = minf(nearest, Vector2(p.x - c.x, p.y - c.y).length())
		check(nearest <= 60.0, "posicao em mancha perto de um centro")

	# Chave desligada por padrão: teto atual até o Breno ligar.
	check(not ForestDensity.DENSE_FOREST_ENABLED, "floresta densa desligada por padrao")
	check(ForestDensity.tree_cap() == 1150, "teto atual e 1150 com a chave desligada")
	check(ForestDensity.TREE_CAP_DENSE == 3500, "teto denso e 3500")
	var grass: Dictionary = ForestDensity.grass_settings()
	check(int(grass.get("capacity", 0)) == 1600, "grama atual e 1600 com a chave desligada")
	check(int(grass.get("radius", 0)) == 25, "raio atual da grama e 25")
	check(ForestDensity.GRASS_CAPACITY_DENSE == 6000, "grama densa e 6000")
	check(ForestDensity.GRASS_RADIUS_DENSE == 40, "raio denso da grama e 40")

	# Probabilidade: floresta na mancha quase sempre planta; campo fora, quase nunca.
	var hits := 0
	for i in range(100):
		if ForestDensity.should_spawn_tree(first.x, first.y, "forest", rng, seed_value):
			hits += 1
	check(hits >= 70, "floresta na mancha planta na maioria das vezes")

	print("FOREST_SMOKE: ", failures, " failures")
	quit(0 if failures == 0 else 1)
