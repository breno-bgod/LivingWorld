extends Node3D

# A5.1 capture harness: instantiates the real game (Main.tscn, fresh world
# with the A5.1 settlement plan), teleports the player, frames the village
# settlement proofs and shoots viewport PNGs. Run under xvfb (OpenGL):
#   xvfb-run Godot --path . res://captures/a5_1_assentamento/capture.tscn
const OUT := "/home/hatch/workspace/olime-road/a5-1-assentamento/"
var world: Node3D

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	world = (load("res://Main.tscn") as PackedScene).instantiate()
	add_child(world)
	# boot + streaming settle
	for i in range(240):
		await get_tree().process_frame
	for layer in world.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	var plan: Dictionary = world.terrain.settlement
	var plaza: Vector2 = plan.plaza_center
	var plaza3 := Vector3(plaza.x, world.terrain.height(plaza.x, plaza.y), plaza.y)
	# 01 village overview ~45 deg: plaza centre, houses around, streets.
	await _shot("01_vila_overview", plaza3, 120.0)
	# 02 street-to-front close: first house, camera over its street.
	var house: Node3D = world.society.houses[0]
	await _shot("02_rua_para_frente", house.position, 34.0)
	# 03 plaza/market centre close.
	await _shot("03_praca_mercado", plaza3, 44.0)
	# 04 cliff fence close: middle of the longest fence segment.
	var best: Dictionary = {}
	var best_len := 0.0
	for seg in world.terrain.fence_segments:
		var l: float = Vector2(seg.a).distance_to(Vector2(seg.b))
		if l > best_len:
			best_len = l
			best = seg
	if not best.is_empty():
		var mid: Vector2 = Vector2(best.a).lerp(Vector2(best.b), 0.5)
		await _shot("04_cerca_penhasco", Vector3(mid.x, world.terrain.height(mid.x, mid.y), mid.y), 30.0)
	# 05 switchback path: route with most switchbacks, framed at a bend.
	var route: Dictionary = {}
	var most := -1
	for r in plan.routes:
		if int(r.switchbacks) > most:
			most = int(r.switchbacks)
			route = r
	if not route.is_empty():
		var pts: PackedVector2Array = route.points
		var mid: Vector2 = pts[pts.size() / 2]
		await _shot("05_ziguezague", Vector3(mid.x, world.terrain.height(mid.x, mid.y), mid.y), 90.0)
		print("CAPTURE route ", route.name, " switchbacks=", most)
	# 06 road leaving the village: first route's exit point.
	var first: Dictionary = plan.routes[0]
	var pts0: PackedVector2Array = first.points
	var exit_p: Vector2 = pts0[mini(6, pts0.size() - 1)]
	await _shot("06_estrada_saindo", Vector3(exit_p.x, world.terrain.height(exit_p.x, exit_p.y), exit_p.y), 70.0)
	print("CAPTURE plan: moved=", world.society.coherence_report.moved.size(),
		" fences_m=", world.society.coherence_report.fence_metres,
		" slabs=", world.village_paving.slab_count(),
		" fence_modules=", world.village_paving.fence_modules)
	print("CAPTURE done")
	get_tree().quit(0)

func _shot(name: String, target: Vector3, zoom: float) -> void:
	world.player.position = target + Vector3(0, 0.2, 0)
	world.zoom = zoom
	for i in range(90):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(OUT + name + ".png")
	print("CAPTURE ", name, " draw_calls=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		" prims=", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		" tex_mb=", Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0)
