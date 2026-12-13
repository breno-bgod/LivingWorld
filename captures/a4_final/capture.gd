extends Node3D
## Capturas FINAIS A4 (integracao vegetacao+chao): patch completo com borda
## florestal, estrada com pusher no meio da faixa de grama (marcador visivel
## so nesta cena de captura), rua de slabs, hero e cluster solos.
## Camera ortografica 45 graus (camera do jogo), 1600x900.
## A captura da cena de medicao sai da propria medicao.tscn (MEDICAO_SHOT).
const KIT := "res://assets/biblioteca_3d/kits/kit_exterior/"
const OUT := "/workspace/olime-road/a4-piloto/"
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

func _ready() -> void:
	_home = OS.get_environment("HOME")
	get_tree().root.size = Vector2i(1600, 900)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(_cam)
	_cam.current = true
	# ---- patch final ----
	var patch := (load(KIT + "test/patch_chao.tscn") as PackedScene).instantiate()
	add_child(patch)
	_frame(Vector3(0, 0, 0.5), 36.0)
	await _shoot(_home + OUT + "patch_final_overview.png")
	# estrada: congela o PUSHER_TEST no meio da faixa de grama e marca a posicao
	var ap := patch.get_node("PusherAnim") as AnimationPlayer
	ap.stop()
	var pusher := patch.get_node("PUSHER_TEST") as Node3D
	var pp := Vector2(-12.53, -7.68)
	pusher.global_position = Vector3(pp.x, patch.height_at(pp.x, pp.y) + 0.35, pp.y)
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
	marker.global_position = pusher.global_position
	_frame(Vector3(pp.x, 0, pp.y), 6.5)
	await _shoot(_home + OUT + "patch_final_estrada_close.png")
	marker.queue_free()
	_frame(Vector3(12.0, 0, -11.5), 10.5)
	await _shoot(_home + OUT + "patch_final_ladrilhos_close.png")
	patch.queue_free()
	await get_tree().process_frame
	# ---- solos: hero e cluster sobre o chao de grama mestre ----
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.78, 0.92)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.82, 0.9)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_color = Color(1.0, 0.92, 0.78)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	ground.mesh = pm
	ground.material_override = load("res://assets/biblioteca_3d/materiais/grama/grama.tres")
	add_child(ground)
	var hero := (load(KIT + "arvore_hero/arvore_hero.glb") as PackedScene).instantiate()
	add_child(hero)
	_frame(Vector3(0, 4.2, 0), 13.0)
	await _shoot(_home + OUT + "heroi_close.png")
	hero.queue_free()
	await get_tree().process_frame
	var cluster := (load(KIT + "cluster_arvores/cluster_arvores.glb") as PackedScene).instantiate()
	add_child(cluster)
	_frame(Vector3(0, 4.5, 0), 17.0, 48.0)
	await _shoot(_home + OUT + "cluster_close.png")
	print("CAPTURE_DONE")
	get_tree().quit()
