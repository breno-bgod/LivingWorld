extends Node3D
## Capturas A4 do patch de chao (camera ortografica ~45°, mesma direcao das
## previas A3) + previas individuais das pecas de ladrilho.
const OUT := "/workspace/olime-road/a4-piloto/"
const KITDIR := "res://assets/biblioteca_3d/kits/kit_exterior/"
const PIECES := [
	"ext_cha_lad_001_novo", "ext_cha_lad_001_velho", "ext_cha_lad_001_sujo",
	"ext_cha_lad_001_quebrado", "ext_cha_lad_001_mato", "ext_cha_lad_004_canto",
	"ext_cha_lad_002_praca", "ext_cha_lad_003_filler", "ext_cha_lad_003_half",
	"ext_cha_lad_005_buraco", "ext_cha_lad_006_terra_1x05", "ext_cha_lad_006_terra_2x05",
	"ext_cha_lad_007_grama_1x05", "ext_cha_lad_007_grama_2x05", "ext_cha_lad_008_meiofio",
]

var _cam: Camera3D

func _shoot(path: String) -> void:
	for i in 6:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("[CAPTURE] ", path, " ", img.get_width(), "x", img.get_height())

func _frame(target: Vector3, size: float) -> void:
	# mesma direcao da camera A3: offset (16, 20, 19.5) a partir do alvo
	_cam.size = size
	_cam.global_position = target + Vector3(16, 20, 19.5).normalized() * 42.0
	_cam.look_at(target, Vector3.UP)

func _ready() -> void:
	get_tree().root.size = Vector2i(1600, 1200)
	var patch := (load(KITDIR + "test/patch_chao.tscn") as PackedScene).instantiate()
	add_child(patch)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(_cam)
	_cam.current = true
	var home := OS.get_environment("HOME")
	_frame(Vector3(0, 0, 0.5), 34.0)
	await _shoot(home + OUT + "patch_overview.png")
	_frame(Vector3(-2.0, 0, 3.2), 11.0)
	await _shoot(home + OUT + "patch_estrada_close.png")
	_frame(Vector3(12.0, 0, -11.5), 10.5)
	await _shoot(home + OUT + "patch_ladrilhos_close.png")
	# previas individuais: remove o patch, mantem luz/ambiente proprios
	patch.queue_free()
	await get_tree().process_frame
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
	pm.size = Vector2(12, 12)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.45, 0.58, 0.30)
	gm.roughness = 1.0
	ground.material_override = gm
	ground.position.y = -0.001
	add_child(ground)
	for piece in PIECES:
		var ps := load(KITDIR + piece + "/" + piece + ".glb") as PackedScene
		var inst := ps.instantiate()
		add_child(inst)
		var size := 3.2
		if piece.contains("praca"):
			size = 5.6
		elif piece.contains("meiofio") or piece.contains("2x05"):
			size = 3.4
		elif piece.contains("filler") or piece.contains("buraco") or piece.contains("half"):
			size = 2.0
		_frame(Vector3(0, 0.05, 0), size)
		await _shoot(home + "/workspace/olime-road/repo-a3/assets/biblioteca_3d/kits/kit_exterior/" + piece + "/" + piece + "_preview.png")
		inst.queue_free()
		await get_tree().process_frame
	print("CAPTURE_DONE")
	get_tree().quit()
