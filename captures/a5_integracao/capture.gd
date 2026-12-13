extends Node3D
## A5 captures: real Olime Road world (Main.tscn) with anime terrain, kit
## vegetation, village paving, bend pushers and the tree-harvest sequence.
## Run under xvfb: Godot --path . res://captures/a5_integracao/capture.tscn
## Output: ~/workspace/olime-road/a5-integracao/*.png + medicao_a5.txt
var world: Node3D
var _home := ""
var report: Array[String] = []

func _shoot(name: String, frames := 14) -> void:
	for i in frames:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	var path := _home + "/workspace/olime-road/a5-integracao/" + name + ".png"
	img.save_png(path)
	print("[A5CAP] ", path)

func _teleport(x: float, z: float, zoom: float) -> void:
	world.player.position = Vector3(x, world.terrain.height(x, z) + .2, z)
	world.zoom = zoom
	for i in 24:
		await get_tree().process_frame

func _measure(label: String) -> void:
	for i in 20:
		await get_tree().process_frame
	var draws := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	var prims := Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
	var texmem := Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)
	var line := "%s: draw_calls=%d primitivas=%d tex_mem=%.1fMB" % [label, int(draws), int(prims), texmem/1048576.0]
	report.append(line)
	print("[A5MED] ", line)

func _ready() -> void:
	_home = OS.get_environment("HOME")
	get_tree().root.size = Vector2i(1600, 900)
	world = (load("res://Main.tscn") as PackedScene).instantiate()
	add_child(world)
	for i in 30:
		await get_tree().process_frame
	world.clock = 720.0
	for layer in world.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	var terrain = world.terrain
	var village: Vector2 = terrain.VILLAGE
	# 1) Village anime overview + measurement
	await _teleport(village.x + 6.0, village.y + 10.0, 52.0)
	await _shoot("vila_overview_anime")
	await _measure("vila (zoom 52)")
	# 2) Plaza tiles close
	await _teleport(village.x + 1.5, village.y + 2.5, 13.0)
	await _shoot("praca_ladrilhos_close")
	# 3) Forest edge with clusters
	var forest_point := Vector2.ZERO
	for pl in world.forest_clusters.placements:
		if pl.asset == "cluster_arvores" and pl.pos.distance_to(village) > 70.0:
			forest_point = pl.pos
			break
	if forest_point == Vector2.ZERO: forest_point = Vector2(430, 430)
	await _teleport(forest_point.x + 9.0, forest_point.y + 9.0, 34.0)
	await _shoot("borda_floresta_clusters")
	await _measure("floresta (zoom 34)")
	# 4) Road through grass: walk a line, bend + trail ghosts
	var walk_start := Vector2(village.x - 14.0, village.y + 16.0)
	await _teleport(walk_start.x, walk_start.y, 11.0)
	await _shoot("grama_antes")
	for step in 26:
		var t := float(step) / 25.0
		var x := walk_start.x + t * 9.0
		var z := walk_start.y - t * 4.0
		world.player.position = Vector3(x, terrain.height(x, z) + .2, z)
		await get_tree().process_frame
		await get_tree().process_frame
	await _shoot("grama_dobra_trilha", 2)
	for i in 40:
		await get_tree().process_frame
	await _shoot("grama_recuperada")
	# 5) Coast sand/water: find a shore point
	var shore := Vector2(540, 560)
	var found := false
	for gy in range(380, 700, 8):
		for gx in range(380, 700, 8):
			if terrain.biome(float(gx), float(gy)) == "shore":
				shore = Vector2(gx, gy)
				found = true
				break
		if found: break
	await _teleport(shore.x, shore.y, 26.0)
	await _shoot("costa_areia_agua")
	# 6) Harvest sequence on a real tree near the village
	var tree: Dictionary = {}
	for rec in world.forest.records:
		if rec.state == "alive" and Vector2(rec.x, rec.z).distance_to(village) < 120.0 and world.forest.tree_height(rec) > 6.0:
			tree = rec
			break
	if not tree.is_empty():
		await _teleport(tree.x + 1.6, tree.z + .6, 5.5)
		world.forest.chop(tree, world.player.position)
		world.forest.chop(tree, world.player.position)
		await _shoot("colheita_entalhe_close")
		var guard := 0
		while tree.state == "alive" and guard < 8:
			world.forest.chop(tree, world.player.position)
			guard += 1
		guard = 0
		while tree.angle < .8 and guard < 400:
			await get_tree().process_frame
			guard += 1
		await _shoot("colheita_queda_meio", 1)
		guard = 0
		while tree.state == "falling" and guard < 400:
			await get_tree().process_frame
			guard += 1
		await _shoot("colheita_tronco_toco")
		world.forest.chop_log(tree, world.player.position)
		world.forest.chop_log(tree, world.player.position)
		await _shoot("colheita_tronco_reduzido")
	# 7) Twigs under a tree + wood piles at the depot (3 fill levels)
	var twig_tree: Dictionary = {}
	for rec in world.forest.records:
		if rec.state == "alive" and Vector2(rec.x, rec.z).distance_to(village) < 90.0:
			twig_tree = rec
			break
	if not twig_tree.is_empty():
		await _teleport(twig_tree.x + 1.2, twig_tree.z + 1.2, 4.2)
		await _shoot("gravetos_sob_arvore")
	var depot: Vector3 = world.society.economy.depot_position + Vector3(1.96, 0, 0)
	for level in [[3, "pilha_nivel1"], [12, "pilha_nivel2"], [26, "pilha_nivel3"]]:
		world.society.timber = int(level[0])
		world.society.update_wood_piles()
		await _teleport(depot.x + 2.2, depot.z + 2.2, 7.5)
		await _shoot(str(level[1]))
	# 8) Overview (whole-valley streaming + impostors)
	world.camera_overview = true
	await _teleport(village.x, village.y, 320.0)
	await _shoot("overview_vale")
	await _measure("overview (zoom 320)")
	var f := FileAccess.open(_home + "/workspace/olime-road/a5-integracao/medicao_a5.txt", FileAccess.WRITE)
	f.store_string("\n".join(report) + "\n")
	f.close()
	print("A5_CAPTURE_DONE")
	get_tree().quit()
