extends Node3D
## Capturas A4.1 (restyle anime): mesmas cenas/enquadramentos do A4 final,
## saidas *_anime.png. Inclui: overview 150 e 400 patches de grama (com
## contagem de tris medida), sequencia de abertura da grama em 3 frames
## (antes/durante/depois do empurrador), rua de placas, hero e cluster
## solos, teste de contorno (hero + rochas, com/sem) e close de rochas.
## Camera ortografica 45 graus, 1600x900.
const KIT := "res://assets/biblioteca_3d/kits/kit_exterior/"
const OUT := "/workspace/olime-road/a4-piloto/"
const AnimeMateriais := preload("res://assets/biblioteca_3d/anime_materiais.gd")
var _cam: Camera3D
var _home := ""

func _frame(target: Vector3, size: float, dist := 42.0) -> void:
	_cam.size = size
	_cam.global_position = target + Vector3(0.5, 0.7071, 0.5).normalized() * dist
	_cam.look_at(target, Vector3.UP)

func _shoot(path: String) -> void:
	for i in 8:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("[CAPTURE] ", path, " ", img.get_width(), "x", img.get_height())

func _mesh_tris(mesh: Mesh) -> int:
	var total := 0
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var idx_v: Variant = arrays[Mesh.ARRAY_INDEX]
		var idx: PackedInt32Array = idx_v if idx_v != null else PackedInt32Array()
		total += (idx.size() / 3) if idx.size() > 0 else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return total

func _grass_tris(patch: Node) -> int:
	var total := 0
	var stack: Array = [patch]
	while stack.size() > 0:
		var node: Node = stack.pop_back()
		for c in node.get_children():
			stack.append(c)
		if node is MultiMeshInstance3D:
			var mmi := node as MultiMeshInstance3D
			if mmi.name.begins_with("Grama_"):
				total += _mesh_tris(mmi.multimesh.mesh) * mmi.multimesh.instance_count
	return total

func _solo_env() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.49, 0.78, 0.97)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.58, 0.70, 0.88)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.fog_enabled = true
	env.fog_light_color = Color(0.75, 0.85, 0.95)
	env.fog_density = 0.0012
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.03
	env.adjustment_brightness = 1.0
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_color = Color(1.0, 0.90, 0.72)
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	ground.mesh = pm
	ground.material_override = load("res://assets/biblioteca_3d/materiais/grama/grama.tres")
	add_child(ground)

func _ready() -> void:
	_home = OS.get_environment("HOME")
	get_tree().root.size = Vector2i(1600, 900)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(_cam)
	_cam.current = true
	# ---- patch 150 (mesmo enquadramento do A4) ----
	var patch := (load(KIT + "test/patch_chao.tscn") as PackedScene).instantiate()
	add_child(patch)
	_frame(Vector3(0, 0, 0.5), 36.0)
	await _shoot(_home + OUT + "patch_final_overview_anime.png")
	print("[A41] grama 150 patches tris=", _grass_tris(patch))
	# ---- abertura da grama: 3 frames (antes / durante / depois) ----
	var ap := patch.get_node("PusherAnim") as AnimationPlayer
	ap.stop()
	var pusher := patch.get_node("PUSHER_TEST") as Node3D
	var marker := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.3
	sm.height = 0.6
	marker.mesh = sm
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Color(1.0, 0.45, 0.1)
	mm.emission_enabled = true
	mm.emission = Color(1.0, 0.4, 0.05)
	mm.emission_energy_multiplier = 0.6
	marker.material_override = mm
	add_child(marker)
	var pp := Vector2(-12.53, -7.68)
	_frame(Vector3(pp.x, 0, pp.y), 6.5)
	# antes: empurrador longe (grama ereta)
	var away := Vector2(-16.5, -10.5)
	pusher.global_position = Vector3(away.x, patch.height_at(away.x, away.y) + 0.35, away.y)
	marker.global_position = pusher.global_position
	await _shoot(_home + OUT + "patch_final_estrada_anime_1_ereta.png")
	# durante: empurrador no meio da faixa (grama abrindo)
	pusher.global_position = Vector3(pp.x, patch.height_at(pp.x, pp.y) + 0.35, pp.y)
	marker.global_position = pusher.global_position
	await _shoot(_home + OUT + "patch_final_estrada_close_anime.png")
	# depois: empurrador saiu (grama recuperada)
	var past := Vector2(-8.5, -5.0)
	pusher.global_position = Vector3(past.x, patch.height_at(past.x, past.y) + 0.35, past.y)
	marker.global_position = pusher.global_position
	await _shoot(_home + OUT + "patch_final_estrada_anime_3_recuperada.png")
	marker.queue_free()
	_frame(Vector3(12.0, 0, -11.5), 10.5)
	await _shoot(_home + OUT + "patch_final_ladrilhos_close_anime.png")
	patch.queue_free()
	await get_tree().process_frame
	# ---- patch 400 (densidade p/ julgamento) ----
	var patch400 := (load(KIT + "test/patch_chao.tscn") as PackedScene).instantiate()
	patch400.grass_target = 400
	add_child(patch400)
	_frame(Vector3(0, 0, 0.5), 36.0)
	await _shoot(_home + OUT + "patch_final_overview_anime_400.png")
	print("[A41] grama 400 patches tris=", _grass_tris(patch400))
	patch400.queue_free()
	await get_tree().process_frame
	# ---- solos ----
	_solo_env()
	var hero := (load(KIT + "arvore_hero/arvore_hero.glb") as PackedScene).instantiate()
	AnimeMateriais.apply(hero)
	add_child(hero)
	_frame(Vector3(0, 4.2, 0), 13.0)
	await _shoot(_home + OUT + "heroi_close_anime.png")
	var n_out := AnimeMateriais.apply_outline(hero, 0.035)
	print("[A41] contorno hero superficies=", n_out)
	await _shoot(_home + OUT + "heroi_close_anime_outline.png")
	hero.queue_free()
	await get_tree().process_frame
	var cluster := (load(KIT + "cluster_arvores/cluster_arvores.glb") as PackedScene).instantiate()
	AnimeMateriais.apply(cluster)
	add_child(cluster)
	_frame(Vector3(0, 4.5, 0), 17.0, 48.0)
	await _shoot(_home + OUT + "cluster_close_anime.png")
	cluster.queue_free()
	await get_tree().process_frame
	# ---- rochas: close com/sem contorno ----
	var rocks := Node3D.new()
	add_child(rocks)
	for spec in [["rochas_grupo_a", Vector3(-1.6, 0, 0.4), 20.0], ["rocha_grande_musgo", Vector3(1.4, 0, -0.6), 140.0], ["rochas_grupo_b", Vector3(0.2, 0, 1.8), 260.0]]:
		var inst := (load(KIT + spec[0] + "/" + spec[0] + ".glb") as PackedScene).instantiate()
		AnimeMateriais.apply(inst)
		inst.position = spec[1]
		inst.rotation_degrees.y = spec[2]
		rocks.add_child(inst)
	_frame(Vector3(0, 0.5, 0.4), 7.0)
	await _shoot(_home + OUT + "rochas_close_anime.png")
	var n_rock := AnimeMateriais.apply_outline(rocks, 0.03)
	print("[A41] contorno rochas superficies=", n_rock)
	await _shoot(_home + OUT + "rochas_close_anime_outline.png")
	print("CAPTURE_DONE")
	get_tree().quit()
