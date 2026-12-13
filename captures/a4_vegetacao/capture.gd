extends Node3D
## A4 vegetation captures: per-asset 45° previews, group shots, camp corner
## with usable items on prop-mount sockets, and grass/brush parting proof.
const KIT := "res://assets/biblioteca_3d/kits/kit_exterior/"
const OUT := "/workspace/olime-road/a4-piloto/"
var cam: Camera3D
var world_env: WorldEnvironment
var sun: DirectionalLight3D
var stage: Node3D

func _ready() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.78, 0.92)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.82, 0.9)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	world_env.environment = env
	add_child(world_env)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_color = Color(1.0, 0.92, 0.78)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(cam)
	cam.current = true
	stage = Node3D.new()
	add_child(stage)
	await _previews()
	await _groups()
	await _camp()
	await _parting_proof()
	print("CAPTURE_DONE")
	get_tree().quit()

func _clear_stage() -> void:
	for c in stage.get_children():
		c.queue_free()
	await get_tree().process_frame

func _ground(size: float = 60.0) -> void:
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(size, size)
	g.mesh = pm
	g.material_override = load("res://assets/biblioteca_3d/materiais/grama/grama.tres")
	stage.add_child(g)

func _spawn(asset: String, pos: Vector3, ry: float = 0.0, glb: String = "") -> Node3D:
	var path := KIT + asset + "/" + (glb if glb != "" else asset + ".glb")
	var ps := load(path) as PackedScene
	if ps == null:
		push_error("missing " + path)
		return null
	var n := ps.instantiate() as Node3D
	n.position = pos
	n.rotation_degrees.y = ry
	stage.add_child(n)
	return n

func _frame(target: Vector3, size: float, dist: float = 30.0) -> void:
	cam.size = size
	# 45-degree elevation ortho view
	var dir := Vector3(0.5, 0.7071, 0.5).normalized()
	cam.global_position = target + dir * dist
	cam.look_at(target, Vector3.UP)

func _shot(path: String) -> void:
	for i in 6:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("saved ", path)

func _previews() -> void:
	# asset -> [cam size, target height]
	var specs := {
		"arvore_hero": [13.0, 4.2], "arvore_jovem": [8.0, 2.2],
		"cluster_arvores": [17.0, 4.5],
		"rocha_grande": [4.5, 0.6], "rocha_grande_musgo": [4.5, 0.6],
		"rochas_grupo_a": [5.5, 0.5], "rochas_grupo_a_musgo": [5.5, 0.5],
		"rochas_grupo_b": [5.5, 0.5], "rochas_grupo_b_musgo": [5.5, 0.5],
		"arbusto_patch": [3.2, 0.4], "mato_patch": [4.2, 0.5],
		"grama_patch_1x1": [2.2, 0.2], "grama_patch_alta": [2.2, 0.3],
		"grama_patch_2x2": [3.4, 0.2],
		"samambaia_grupo": [2.2, 0.25], "flores_patch": [2.0, 0.2],
		"tronco_caido_set": [7.5, 0.4], "tronco_caido_set_musgo": [7.5, 0.4],
		"camp_corner": [5.5, 0.4], "pocao": [0.8, 0.1], "maca": [0.5, 0.05],
	}
	for asset in specs:
		await _clear_stage()
		_ground(40.0)
		_spawn(asset, Vector3.ZERO)
		_frame(Vector3(0, specs[asset][1], 0), specs[asset][0])
		await _shot(OS.get_environment("HOME") + "/workspace/olime-road/repo-a3/assets/biblioteca_3d/kits/kit_exterior/" + asset + "/" + asset + "_preview.png")
		await _shot(OS.get_environment("HOME") + OUT + asset + "_preview.png")

func _groups() -> void:
	# rocks + brush group
	await _clear_stage()
	_ground(60.0)
	_spawn("rochas_grupo_a_musgo", Vector3(-2.2, 0, 0.6), 20.0)
	_spawn("rochas_grupo_b", Vector3(2.4, 0, -0.8), -35.0)
	_spawn("mato_patch", Vector3(0.2, 0, 2.2), 10.0)
	_spawn("arbusto_patch", Vector3(-1.8, 0, -2.0), 50.0)
	_spawn("samambaia_grupo", Vector3(1.6, 0, 1.4))
	_spawn("flores_patch", Vector3(-0.6, 0, -1.4))
	_spawn("grama_patch_2x2", Vector3(0, 0, 0))
	_spawn("grama_patch_2x2", Vector3(-2.05, 0, -0.4), 30.0)
	_spawn("grama_patch_2x2", Vector3(2.05, 0, 0.5), 70.0)
	_spawn("tronco_caido_set", Vector3(0, 0, -3.6), 15.0)
	_frame(Vector3(0, 0.5, 0), 11.0)
	await _shot(OS.get_environment("HOME") + OUT + "rochas_mato_grupo.png")
	# forest volume: cluster + heroes + brush
	await _clear_stage()
	_ground(80.0)
	_spawn("cluster_arvores", Vector3(-3, 0, -3))
	_spawn("cluster_arvores", Vector3(5.5, 0, -5), 80.0)
	_spawn("arvore_hero", Vector3(3.5, 0, 2.5), 30.0)
	_spawn("arvore_hero", Vector3(-5.5, 0, 3.5), 140.0)
	_spawn("arvore_jovem", Vector3(0.5, 0, 4.5), 60.0)
	_spawn("mato_patch", Vector3(1.5, 0, 0.5), 20.0)
	_spawn("rochas_grupo_a", Vector3(-2.5, 0, 1.5), 10.0)
	_spawn("grama_patch_2x2", Vector3(2, 0, 4), 15.0)
	_spawn("grama_patch_2x2", Vector3(-3, 0, 5), 45.0)
	_frame(Vector3(0, 2.5, 0), 24.0, 45.0)
	await _shot(OS.get_environment("HOME") + OUT + "floresta_volume.png")

func _camp() -> void:
	await _clear_stage()
	_ground(40.0)
	_spawn("camp_corner", Vector3.ZERO)
	# usable items on prop-mount sockets (Godot coords, see camp_corner.md)
	_spawn("pocao", Vector3(0.73, 0.55, -0.65))   # socket_caixa_a
	_spawn("maca", Vector3(0.99, 0.55, -0.47))    # socket_caixa_b
	_spawn("grama_patch_1x1", Vector3(1.8, 0, 1.2), 20.0)
	_spawn("rochas_grupo_b_musgo", Vector3(-2.6, 0, 1.6), 40.0)
	_frame(Vector3(0, 0.35, 0), 6.0)
	await _shot(OS.get_environment("HOME") + OUT + "camp_corner.png")

func _bend_material(albedo: String, normal: String, strength: float, height_ref: float, scissor: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(KIT + "vegetacao_flexao.gdshader")
	m.set_shader_parameter("albedo_tex", load(albedo))
	if normal != "":
		m.set_shader_parameter("normal_tex", load(normal))
	m.set_shader_parameter("bend_strength", strength)
	m.set_shader_parameter("bend_height_ref", height_ref)
	m.set_shader_parameter("alpha_scissor", scissor)
	m.set_shader_parameter("max_bend", 0.85)
	return m

func _apply_bend(root: Node, mat: ShaderMaterial) -> void:
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			mi.set_surface_override_material(s, mat)
	for c in root.get_children():
		_apply_bend(c, mat)

func _set_pusher(mats: Array, pos: Vector2, radius: float, strength: float) -> void:
	var arr := PackedVector4Array()
	arr.resize(8)
	arr[0] = Vector4(pos.x, pos.y, radius, strength)
	for m in mats:
		m.set_shader_parameter("pushers", arr)

func _parting_proof() -> void:
	await _clear_stage()
	_ground(60.0)
	var grass_mat := _bend_material(KIT + "grama_patch_2x2/tex/grama_lamina_albedo.png",
		"", 1.0, 0.4, 0.45)
	var brush_mat := _bend_material("res://assets/biblioteca_3d/materiais/folha/folha_albedo.png",
		KIT + "mato_patch/tex/mato_folha_normal.png", 0.3, 1.0, 0.0)
	var mats := [grass_mat, brush_mat]
	# strip along X: dense overlapping grass patches with brush interspersed
	for i in 7:
		var x := -5.1 + i * 1.7
		var g := _spawn("grama_patch_2x2", Vector3(x, 0, 0), float(i * 37 % 90))
		if g: _apply_bend(g, grass_mat)
		var g2 := _spawn("grama_patch_alta", Vector3(x + 0.5, 0, 1.5), float(i * 53 % 90))
		if g2: _apply_bend(g2, grass_mat)
		var g3 := _spawn("grama_patch_1x1", Vector3(x - 0.4, 0, -1.4), float(i * 71 % 90))
		if g3: _apply_bend(g3, grass_mat)
	for i in 3:
		var x := -3.2 + i * 3.2
		var b := _spawn("mato_patch", Vector3(x, 0, -2.4), float(i * 40))
		if b: _apply_bend(b, brush_mat)
	_spawn("arvore_hero", Vector3(-6.5, 0, -3.5), 20.0)
	_spawn("rochas_grupo_a", Vector3(5.8, 0, 2.2), 15.0)
	_frame(Vector3(0, 0.3, 0), 8.5)
	# frame 1: pusher before the strip (no contact)
	_set_pusher(mats, Vector2(-9.0, 0.0), 1.0, 1.0)
	await _shot(OS.get_environment("HOME") + OUT + "grama_abrindo_1.png")
	# frame 2: pusher mid-strip, grass parted around it
	_set_pusher(mats, Vector2(0.0, 0.0), 1.0, 1.0)
	await _shot(OS.get_environment("HOME") + OUT + "grama_abrindo_2.png")
	# frame 3: pusher has passed; vegetation recovered (stateless bend + wobble)
	_set_pusher(mats, Vector2(9.0, 0.0), 1.0, 1.0)
	await _shot(OS.get_environment("HOME") + OUT + "grama_abrindo_3.png")
