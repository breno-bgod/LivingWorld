extends Node3D
const MATS := ["pedra", "reboco", "madeira_viga", "madeira_tabua", "telha", "ferro"]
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
	var ground := MeshInstance3D.new()
	var gm := PlaneMesh.new()
	gm.size = Vector2(30, 30)
	ground.mesh = gm
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.45, 0.62, 0.30)
	gmat.roughness = 1.0
	ground.material_override = gmat
	add_child(ground)
	for i in MATS.size():
		var mat := load("res://assets/biblioteca_3d/materiais/%s/%s.tres" % [MATS[i], MATS[i]]) as Material
		var col := i % 3
		var row := i / 3
		var sph := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.55
		sm.height = 1.1
		sm.radial_segments = 48
		sm.rings = 24
		sph.mesh = sm
		sph.material_override = mat
		sph.position = Vector3(-3.4 + col * 3.4, 0.55, -1.8 + row * 3.6)
		add_child(sph)
		var pl := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(2.0, 2.0)
		pl.mesh = pm
		pl.material_override = mat
		pl.position = Vector3(-3.4 + col * 3.4, 0.02, -1.8 + row * 3.6 + 1.55)
		add_child(pl)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 11.0
	add_child(cam)
	cam.global_position = Vector3(7.5, 9.0, 9.5)
	cam.look_at(Vector3(0, 0.3, 0.4), Vector3.UP)
	cam.current = true
	for i in 6:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(OS.get_environment("HOME") + "/workspace/olime-road/repo-a3/docs/biblioteca-3d/previews/materiais_board.png")
	print("CAPTURE_DONE")
	get_tree().quit()
