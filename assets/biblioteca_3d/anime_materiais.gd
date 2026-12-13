extends RefCounted
## Olime Road A4.1 — Fabrica de materiais anime.
## Converte StandardMaterial3D (GLBs importados) em ShaderMaterial toon
## (anime_toon.gdshader) preservando texturas/tint/alpha do material fonte.
## Parametros por familia (nome do material): copa/folha ganha luz de topo e
## rim mais fortes; rocha/pedra bandas mais marcadas; ferro mantem metal.
## Cache por material fonte: um ShaderMaterial por material GLB (batching).
## Uso: AnimeMateriais.apply(instancia) apos instanciar um GLB; para
## MultiMesh, converter as superficies da malha com convert() antes.

const TOON := preload("res://assets/biblioteca_3d/anime_toon.gdshader")
const OUTLINE := preload("res://assets/biblioteca_3d/anime_outline.gdshader")

static var _cache: Dictionary = {}
static var _flat_normal: ImageTexture
static var _white_tex: ImageTexture

static func _ensure_textures() -> void:
	if _flat_normal:
		return
	var nimg := Image.create(2, 2, false, Image.FORMAT_RGB8)
	nimg.fill(Color(0.5, 0.5, 1.0))
	_flat_normal = ImageTexture.create_from_image(nimg)
	var wimg := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	wimg.fill(Color.WHITE)
	_white_tex = ImageTexture.create_from_image(wimg)

static func convert_material(src: Material, use_uv2 := false) -> Material:
	if src == null:
		return null
	if src is ShaderMaterial:
		return src
	var key := str(src.get_instance_id()) + ("_uv2" if use_uv2 else "")
	if _cache.has(key):
		return _cache[key]
	_ensure_textures()
	var m := ShaderMaterial.new()
	m.shader = TOON
	var alb: Texture2D = _white_tex
	var nrm: Texture2D = _flat_normal
	var ao: Texture2D = _white_tex
	var rgh: Texture2D = _white_tex
	var tint := Color.WHITE
	var scissor := 0.0
	var metallic := 0.0
	var mat_name := ""
	if src is StandardMaterial3D:
		var sm := src as StandardMaterial3D
		mat_name = sm.resource_name
		if sm.albedo_texture:
			alb = sm.albedo_texture
		tint = sm.albedo_color
		if sm.normal_texture:
			nrm = sm.normal_texture
		if sm.ao_texture:
			ao = sm.ao_texture
		if sm.roughness_texture:
			rgh = sm.roughness_texture
		metallic = sm.metallic
		# NOTA: alpha_scissor_threshold padrao do Godot e 0.5; so usar scissor
		# quando o material fonte realmente pede recorte/blend de alpha.
		if sm.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			scissor = maxf(sm.alpha_scissor_threshold, 0.05)
		elif sm.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA:
			scissor = 0.45
	m.set_shader_parameter("ao_on_uv2", use_uv2)
	m.set_shader_parameter("albedo_tex", alb)
	m.set_shader_parameter("normal_tex", nrm)
	m.set_shader_parameter("ao_tex", ao)
	m.set_shader_parameter("rough_tex", rgh)
	m.set_shader_parameter("albedo_tint", tint)
	if scissor <= 0.0 and (mat_name.to_lower().contains("card") or mat_name.to_lower().contains("folha_card")):
		scissor = 0.45
	m.set_shader_parameter("alpha_scissor", scissor)
	m.set_shader_parameter("metallic_amount", metallic)
	# emissao (A6): materiais com emission no GLB (vidro aceso, brasa) viram
	# fonte de luz no toon; o albedo e o mapa de emissao.
	if src is StandardMaterial3D and (src as StandardMaterial3D).emission_enabled:
		var esm := src as StandardMaterial3D
		m.set_shader_parameter("emission_strength", clampf(esm.emission_energy_multiplier, 0.0, 4.0))
	# parametros por familia (coesao: mesma rampa, ajustes pequenos)
	var n := mat_name.to_lower()
	if n.contains("folha") or n.contains("copa"):
		m.set_shader_parameter("top_light_strength", 0.30)
		m.set_shader_parameter("rim_strength", 0.22)
		m.set_shader_parameter("normal_strength", 0.35)
		m.set_shader_parameter("shadow_tint", Color(0.52, 0.60, 0.42))
	elif n.contains("rocha") or n.contains("pedra"):
		m.set_shader_parameter("albedo_tint", tint * Color(1.10, 1.04, 0.95))
		m.set_shader_parameter("band_softness", 0.05)
		m.set_shader_parameter("normal_strength", 0.55)
		m.set_shader_parameter("shadow_tint", Color(0.52, 0.47, 0.46))
	elif n.contains("ferro"):
		m.set_shader_parameter("roughness_flat", 0.55)
		m.set_shader_parameter("rim_strength", 0.28)
	elif n.contains("ladrilho") or n.contains("telha") or n.contains("tijolo") or n.contains("ceramica"):
		m.set_shader_parameter("shadow_tint", Color(0.62, 0.46, 0.40))
		m.set_shader_parameter("normal_strength", 0.5)
	elif n.contains("casca") or n.contains("madeira") or n.contains("tronco") or n.contains("couro") or n.contains("palha"):
		m.set_shader_parameter("shadow_tint", Color(0.55, 0.42, 0.34))
	elif n.contains("vidro"):
		m.set_shader_parameter("roughness_flat", 0.35)
		m.set_shader_parameter("rim_strength", 0.24)
	elif n.contains("tecido"):
		m.set_shader_parameter("shadow_tint", Color(0.62, 0.52, 0.44))
		m.set_shader_parameter("normal_strength", 0.35)
	_cache[key] = m
	return m

static func apply(root: Node) -> void:
	var stack: Array = [root]
	while stack.size() > 0:
		var node: Node = stack.pop_back()
		for c in node.get_children():
			stack.append(c)
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			if mi.mesh == null:
				continue
			for s in mi.mesh.get_surface_count():
				var src: Material = mi.get_surface_override_material(s)
				if src == null:
					src = mi.mesh.surface_get_material(s)
				if src:
					var arrays := mi.mesh.surface_get_arrays(s)
					var uv2_v: Variant = arrays[Mesh.ARRAY_TEX_UV2]
					var has_uv2: bool = uv2_v != null and (uv2_v as PackedVector2Array).size() > 0
					mi.set_surface_override_material(s, convert_material(src, has_uv2))

static func apply_outline(root: Node, width := 0.035) -> int:
	# adiciona casca invertida como filho de cada MeshInstance3D; retorna
	# o nº de superficies contornadas (custo: +1 draw call e +tris da malha)
	var om := ShaderMaterial.new()
	om.shader = OUTLINE
	om.set_shader_parameter("outline_width", width)
	var count := 0
	var targets: Array = []
	var stack: Array = [root]
	while stack.size() > 0:
		var node: Node = stack.pop_back()
		for c in node.get_children():
			stack.append(c)
		if node is MeshInstance3D and (node as MeshInstance3D).mesh:
			targets.append(node)
	for mi_v in targets:
		var mi := mi_v as MeshInstance3D
		var shell := MeshInstance3D.new()
		shell.name = "AnimeOutline"
		shell.mesh = mi.mesh
		shell.material_override = om
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(shell)
		count += mi.mesh.get_surface_count()
	return count
