extends Node3D
## Olime Road A6 — capturas das composicoes + medicoes + previas por peca.
## Camera ortografica na mesma direcao A3/A4 (offset 16,20,19.5); interiores
## com angulo mais alto. Saidas em ~/workspace/olime-road/a6-estruturas/ e
## previas <peca>_preview.png nas pastas das pecas.

const OUT := "/workspace/olime-road/a6-estruturas/"
const KITDIR := "res://assets/biblioteca_3d/kits/kit_estruturas/"
const TESTDIR := KITDIR + "test/"
const Montador := preload("res://assets/biblioteca_3d/kits/kit_estruturas/test/montador.gd")

var _cam: Camera3D
var _home := OS.get_environment("HOME")
var _medicao: Dictionary = {}


func _shoot(path: String) -> void:
	for i in 6:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("[CAPTURE] ", path, " ", img.get_width(), "x", img.get_height())


func _frame(target: Vector3, size: float, steep := false, off_override := Vector3.ZERO) -> void:
	_cam.size = size
	var off := Vector3(10, 26, 14) if steep else Vector3(16, 20, 19.5)
	if off_override != Vector3.ZERO:
		off = off_override
	_cam.global_position = target + off.normalized() * 42.0
	_cam.look_at(target, Vector3.UP)


func _scene_shots(comp: String, shots: Array) -> void:
	var inst := (load(TESTDIR + comp + ".tscn") as PackedScene).instantiate()
	add_child(inst)
	await get_tree().process_frame
	var mont := inst.get_node("Montador") as MontadorA6
	_medicao[comp] = mont.report()
	for s in shots:
		if s.size() > 3 and s[3] is Vector3:
			_frame(s[1], s[2], false, s[3])
		else:
			_frame(s[1], s[2], s.size() > 3 and s[3])
		await _shoot(_home + OUT + comp + "_" + s[0] + ".png")
	remove_child(inst)
	inst.queue_free()
	await get_tree().process_frame


func _ready() -> void:
	get_tree().root.size = Vector2i(1600, 1200)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(_cam)
	_cam.current = true

	await _scene_shots("casa_shell", [
		["overview", Vector3(0, 1.2, 1), 15.0],
		["canto", Vector3(3, 1.5, 2), 4.0],
		["assento_telhado", Vector3(0, 3.0, 2.3), 3.5],
		["fundacao_parede", Vector3(2, 0.4, 2), 3.0],
		["janela", Vector3(-2, 2.0, 2.1), 2.5],
		["entramado", Vector3(2, 1.6, 2.1), 3.0],
		["cumeeira", Vector3(0, 4.4, 0), 4.5],
	])
	await _scene_shots("cura_shell", [
		["overview", Vector3(0, 1.2, 2), 18.0],
		["juncao_cumeeira", Vector3(2, 4.4, 0), 4.0],
		["vale", Vector3(1, 3.6, 1), 4.0],
		["varanda", Vector3(2, 1.5, 6.5), 6.5],
		["simbolo", Vector3(2, 3.6, 6.1), 3.0],
	])
	await _scene_shots("ferreiro_shell", [
		["overview", Vector3(0, 1.2, 2), 18.0],
		["patio_forja", Vector3(0, 1.2, 4.5), 7.0],
		["patio_baixo", Vector3(0, 1.0, 4.5), 6.5, Vector3(13, 6.5, 17)],
		["chamine", Vector3(-1, 4.2, 4.3), 4.0],
		["cumeeira_vao6", Vector3(0, 5.1, 0), 5.0],
	])
	await _scene_shots("tenda_shell", [
		["overview", Vector3(0, 0.8, 1.2), 9.0],
		["entrada", Vector3(0, 1.0, 1.5), 5.0],
		["fogueira", Vector3(0, 0.4, 3.4), 3.5],
	])
	await _scene_shots("taverna_celeiro", [
		["overview", Vector3(0, 1.2, 2), 22.0],
		["portao_celeiro", Vector3(7, 1.4, -1), 5.0],
		["sotao_feno", Vector3(7, 3.6, -1), 3.5],
		["curral", Vector3(5, 0.8, 5.5), 8.0],
		["balcao_taverna", Vector3(-2.5, 1.4, 2.8), 5.0],
		["poco_banca", Vector3(-3.2, 1.1, 5.2), 7.5],
	])
	await _scene_shots("casa_interior", [
		["overview", Vector3(0, 0.6, 0), 10.0, true],
		["mesa", Vector3(-1.2, 0.8, 0.2), 3.5, true],
		["lareira", Vector3(0, 0.9, -1.7), 3.5, true],
	])
	await _scene_shots("cura_interior", [
		["overview", Vector3(0, 0.6, 0), 12.0, true],
		["leitos", Vector3(3.2, 0.6, 0.3), 4.0, true],
	])
	await _scene_shots("ferreiro_interior", [
		["overview", Vector3(0, 0.6, 0), 13.0, true],
		["juncao_t", Vector3(0, 1.3, -2.6), 4.0, true],
		["forja", Vector3(-2.2, 1.0, -1.8), 4.0, true],
		["bancada", Vector3(2.2, 0.8, -1.9), 4.0, true],
	])
	await _scene_shots("loja_interior", [
		["overview", Vector3(0, 0.6, 0), 11.0, true],
		["balcao", Vector3(0, 1.0, -1.2), 4.5, true],
	])

	# ---- medicoes agregadas ----
	var kit_tris := 0
	var stats_f := FileAccess.open(_home + "/workspace/olime-road/a6-build/stats_a6.json", FileAccess.READ)
	var stats: Dictionary = JSON.parse_string(stats_f.get_as_text())
	for k in stats:
		if stats[k] is Dictionary and stats[k].has("tris"):
			kit_tris += int(stats[k]["tris"])
	_medicao["kit_total"] = {"pieces": stats.size(), "tris_sum_unique": kit_tris}
	var mf := FileAccess.open(_home + OUT + "medicao_a6.json", FileAccess.WRITE)
	mf.store_string(JSON.stringify(_medicao, "\t"))
	print("[A6] medicao salva: kit tris (pecas unicas) = ", kit_tris)

	# ---- previas por peca ----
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
	pm.size = Vector2(16, 16)
	ground.mesh = pm
	ground.material_override = load("res://assets/biblioteca_3d/materiais/grama/grama.tres")
	ground.position.y = -0.001
	add_child(ground)
	var mont := Montador.new()
	add_child(mont)
	var manifest: Dictionary = JSON.parse_string(
			FileAccess.open(KITDIR + "manifest.json", FileAccess.READ).get_as_text())
	for piece in manifest:
		var inst := mont.place(piece, Vector3.ZERO)
		var bb: Dictionary = manifest[piece].get("bbox_sculta", {})
		var sz := 3.0
		var cy := 0.8
		if bb.has("size"):
			var s: Array = bb["size"]
			sz = clampf(maxf(float(s[0]), maxf(float(s[1]), float(s[2]))) * 1.7, 1.4, 7.0)
			cy = float(s[2]) * 0.45
		_frame(Vector3(0, cy, 0), sz)
		var fam: String = manifest[piece]["family"]
		await _shoot(_home + "/workspace/olime-road/repo-a6/assets/biblioteca_3d/kits/kit_estruturas/"
				+ fam + "/" + piece + "/" + piece + "_preview.png")
		inst.queue_free()
		await get_tree().process_frame
	print("CAPTURE_DONE")
	get_tree().quit()
