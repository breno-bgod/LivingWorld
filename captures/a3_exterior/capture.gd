extends Node3D
const MATDIR := "res://assets/biblioteca_3d/materiais/"
func _mat(name: String) -> Material:
	return load(MATDIR + name + "/" + name + ".tres") as Material
func _tex(mat: String, kind: String) -> Texture2D:
	return load(MATDIR + mat + "/" + mat + "_" + kind + ".png") as Texture2D
func _box(size: Vector3, pos: Vector3, mat: Material, ry := 0.0) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees.y = ry
	add_child(mi)
func _ready() -> void:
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
	# chao com blend (patch 40x40)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	pm.subdivide_width = 64
	pm.subdivide_depth = 64
	ground.mesh = pm
	var sh := ShaderMaterial.new()
	sh.shader = load("res://assets/biblioteca_3d/chao/chao_blend.gdshader")
	sh.set_shader_parameter("splat", load("res://assets/biblioteca_3d/chao/chao_splat_poc.png"))
	for layer in ["grama", "terra", "areia", "ladrilho_novo"]:
		var key: String = "ladrilho" if layer == "ladrilho_novo" else layer
		for kind in ["albedo", "normal", "roughness", "height"]:
			var pk: String = "rough" if kind == "roughness" else kind
			sh.set_shader_parameter(key + "_" + pk, _tex(layer, kind))
	ground.material_override = sh
	add_child(ground)
	# faixa de agua na margem de areia (z alto)
	var water := MeshInstance3D.new()
	var wm := PlaneMesh.new()
	wm.size = Vector2(40, 6)
	water.mesh = wm
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color(0.25, 0.5, 0.72, 0.85)
	wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wmat.roughness = 0.15
	water.material_override = wmat
	water.position = Vector3(0, 0.06, 17.5)
	add_child(water)
	# rua de ladrilhos modulares 2x2m com os 5 estados + transicao
	var states := ["ladrilho_novo", "ladrilho_velho", "ladrilho_sujo", "ladrilho_quebrado", "ladrilho_mato"]
	for i in states.size():
		_box(Vector3(2, 0.12, 2), Vector3(8.8, 0.06, -14.0 + i * 2.05), _mat(states[i]))
	# pecas de transicao: canto quebrado girado + borda de terra
	_box(Vector3(2, 0.12, 2), Vector3(8.8, 0.06, -3.6), _mat("ladrilho_quebrado"), 12.0)
	_box(Vector3(2, 0.1, 2), Vector3(6.7, 0.05, -8.0), _mat("terra"))
	_box(Vector3(2, 0.1, 2), Vector3(10.9, 0.05, -10.0), _mat("terra"))
	# rochas de prova (esferas deformadas simples com material rocha)
	for cfg in [[-9.0, -6.0, 0.9], [-7.6, -5.2, 0.55], [-12.0, 2.0, 1.3], [3.0, 6.0, 0.7]]:
		var r := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = cfg[2]
		sm.height = cfg[2] * 1.5
		sm.radial_segments = 20
		sm.rings = 12
		r.mesh = sm
		r.material_override = _mat("rocha")
		r.position = Vector3(cfg[0], cfg[2] * 0.45, cfg[1])
		r.scale = Vector3(1.25, 0.8, 1.0)
		add_child(r)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 30.0
	add_child(cam)
	cam.global_position = Vector3(16, 20, 20)
	cam.look_at(Vector3(0, 0, 0.5), Vector3.UP)
	cam.current = true
	for i in 6:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(OS.get_environment("HOME") + "/workspace/olime-road/repo-a3/docs/biblioteca-3d/previews/chao_patch.png")
	# segunda captura: board de materiais externos (esferas)
	for c in get_children():
		if c != we and c != sun and c != cam:
			c.queue_free()
	await get_tree().process_frame
	var names := ["grama", "terra", "areia", "ladrilho_novo", "ladrilho_quebrado", "ladrilho_mato", "casca", "folha", "rocha"]
	for i in names.size():
		var col := i % 3
		var row := i / 3
		var sph := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.55
		sm.height = 1.1
		sm.radial_segments = 48
		sm.rings = 24
		sph.mesh = sm
		sph.material_override = _mat(names[i])
		sph.position = Vector3(-3.4 + col * 3.4, 0.55, -3.4 + row * 3.4)
		add_child(sph)
	var g2 := MeshInstance3D.new()
	var gm := PlaneMesh.new()
	gm.size = Vector2(30, 30)
	g2.mesh = gm
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.45, 0.62, 0.30)
	gmat.roughness = 1.0
	g2.material_override = gmat
	add_child(g2)
	cam.size = 12.0
	cam.global_position = Vector3(8, 9.5, 9.5)
	cam.look_at(Vector3(0, 0.3, 0), Vector3.UP)
	for i in 6:
		await get_tree().process_frame
	img = get_viewport().get_texture().get_image()
	img.save_png(OS.get_environment("HOME") + "/workspace/olime-road/repo-a3/docs/biblioteca-3d/previews/materiais_exterior_board.png")
	print("CAPTURE_DONE")
	get_tree().quit()
