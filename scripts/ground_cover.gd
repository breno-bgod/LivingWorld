extends Node3D

# A5: grass = Kit Exterior geometry patches (MultiMesh) with the bend shader.
# Density target: 400-patch equivalent per 40x40 m pilot sector (0.25/m²) in
# the near ring; far ring uses 2x2 coverage patches. Pushers: player + NPCs
# (world feeds set_pushers), plus decaying trail ghosts for the trampled path.
const ForestDensity = preload("res://scripts/forest_density.gd")
const KITDIR := "res://assets/biblioteca_3d/kits/kit_exterior/"
const CELL := 7.0
var terrain
var seed_value: int
var grass_material: ShaderMaterial
var flex_materials: Array = []
var slots: Dictionary = {}  # name -> {mmis: Array, cap: int, count: int}
var near_radius := 25.0
var far_radius := 40.0
var near_cap := 520
var far_cap := 220
var alta_cap := 70
var grass_cell := Vector2i(-999,-999)
var season := -1
var scattering_revision := -1
var last_scatter_update := 0
var overview_mode := false
var trail_ghosts: Array[Vector4] = []
var last_ghost_step := Vector3(-10000.0,0.0,-10000.0)
var ghost_time := -1000.0
var player_pos := Vector3.INF
var npc_positions: Array = []

func setup(ground: Node3D, seed_number: int) -> void:
	terrain = ground
	seed_value = seed_number
	var settings: Dictionary = ForestDensity.grass_settings()
	if int(settings.get("capacity", 1600)) > 1600:
		# DENSE_FOREST: denser near ring, same patch system.
		near_cap = 900
		far_cap = 380
		alta_cap = 120
	_add_slot("near", "grama_patch_1x1", near_cap, 1.0, 0.5)
	_add_slot("alta", "grama_patch_alta", alta_cap, 1.0, 0.85)
	_add_slot("far", "grama_patch_2x2", far_cap, 0.85, 0.5)
	if flex_materials.size() > 0: grass_material = flex_materials[0]

func _flex_material(src_mat: Material, strength: float, height_ref: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(KITDIR + "vegetacao_flexao.gdshader")
	var alb: Texture2D = null
	var nrm: Texture2D = null
	var tint := Color.WHITE
	var scissor := 0.0
	if src_mat is StandardMaterial3D:
		var sm := src_mat as StandardMaterial3D
		if sm.albedo_texture: alb = sm.albedo_texture
		else: tint = sm.albedo_color
		if sm.normal_texture: nrm = sm.normal_texture
		if sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or sm.alpha_scissor_threshold > 0.01:
			scissor = 0.45
	if alb != null: m.set_shader_parameter("albedo_tex", alb)
	if nrm != null: m.set_shader_parameter("normal_tex", nrm)
	m.set_shader_parameter("albedo_tint", tint)
	m.set_shader_parameter("alpha_scissor", scissor)
	m.set_shader_parameter("bend_strength", strength)
	m.set_shader_parameter("bend_height_ref", height_ref)
	m.set_shader_parameter("max_bend", 0.85)
	flex_materials.append(m)
	return m

func _add_slot(slot: String, asset: String, cap: int, bend: float, height_ref: float) -> void:
	var path := KITDIR + asset + "/" + asset + ".glb"
	if not ResourceLoader.exists(path):
		slots[slot] = {"mmis": [], "cap": 0, "count": 0}
		return
	var root := (load(path) as PackedScene).instantiate() as Node3D
	var mmis: Array = []
	var stack: Array = [root]
	while stack.size() > 0:
		var node: Node = stack.pop_back()
		for c in node.get_children(): stack.append(c)
		if node is MeshInstance3D:
			var mi := node as MeshInstance3D
			var rel := Transform3D.IDENTITY
			var anc: Node = mi
			while anc != null and anc != root:
				if anc is Node3D: rel = (anc as Node3D).transform * rel
				anc = anc.get_parent()
			var mesh := mi.mesh.duplicate() as Mesh
			for s in mesh.get_surface_count():
				mesh.surface_set_material(s, _flex_material(mi.mesh.surface_get_material(s), bend, height_ref))
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = mesh
			mm.instance_count = cap
			mm.visible_instance_count = 0
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi.extra_cull_margin = 3.0
			mmi.set_meta("part_xform", rel)
			add_child(mmi)
			mmis.append(mmi)
	root.free()
	slots[slot] = {"mmis": mmis, "cap": cap, "count": 0}

func _set_slot_instance(slot: String, idx: int, xform: Transform3D, tint: Color) -> void:
	for mmi_v in slots[slot].mmis:
		var mmi := mmi_v as MultiMeshInstance3D
		mmi.multimesh.set_instance_transform(idx, xform * (mmi.get_meta("part_xform") as Transform3D))
		mmi.multimesh.set_instance_color(idx, tint)

func _finish_slot(slot: String, count: int) -> void:
	slots[slot].count = count
	for mmi_v in slots[slot].mmis:
		(mmi_v as MultiMeshInstance3D).multimesh.visible_instance_count = count

func refresh(position: Vector3, overview: bool, current_season: int) -> void:
	overview_mode = overview
	visible = not overview
	if overview: return
	var c := Vector2i(floori(position.x/CELL), floori(position.z/CELL))
	var now := Time.get_ticks_msec()
	var revision: int = terrain.traffic.cover_revision
	if c == grass_cell and current_season == season and (revision == scattering_revision or now - last_scatter_update < 2200):
		return
	scattering_revision = revision
	last_scatter_update = now
	grass_cell = c
	season = current_season
	var near_count := 0
	var alta_count := 0
	var far_count := 0
	var cell_range := int(ceil(far_radius/CELL))
	# Near cells first so caps truncate the far field, not a strip.
	var cells: Array[Vector2i] = []
	for dz in range(-cell_range, cell_range+1):
		for dx in range(-cell_range, cell_range+1):
			cells.append(Vector2i(dx, dz))
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.length_squared() < b.length_squared())
	for cell in cells:
		var ci := c.x + cell.x
		var cj := c.y + cell.y
		var cell_center := Vector2((float(ci)+.5)*CELL, (float(cj)+.5)*CELL)
		var cell_dist := cell_center.distance_to(Vector2(position.x, position.z))
		if cell_dist > far_radius + CELL: continue
		var near := cell_dist <= near_radius
		var subs := 3 if near else 2
		for sz in range(subs):
			for sx in range(subs):
				var si := ci*3+sx
				var sj := cj*3+sz
				var x: float = (float(ci)+ (float(sx)+terrain.rand_at(si,sj,seed_value+611))/float(subs))*CELL
				var z: float = (float(cj)+ (float(sz)+terrain.rand_at(si,sj,seed_value+612))/float(subs))*CELL
				if x<1 or z<1 or x>1023 or z>1023 or terrain.depth(x,z)>.05: continue
				var lane: float = terrain.village_path(x, z)
				if lane > .58: continue
				var traffic: float = terrain.traffic.sample(x, z)
				var cover: float = terrain.ground_cover(x,z)*(1.0-smoothstep(-2.6,-.2,terrain.signed_depth(x,z)))
				var density := lerpf(.10, .96, smoothstep(.01, .58, cover))
				density *= (1.0 - smoothstep(.13, .77, traffic)) * (1.0 - smoothstep(.04, .61, lane))
				if terrain.rand_at(si,sj,seed_value+613) > density: continue
				var r: float = terrain.rand_at(si,sj,seed_value+614)
				var moisture: float = smoothstep(-5.0, -0.2, terrain.signed_depth(x,z))
				var biome: String = terrain.biome(x,z)
				var row := 2 if moisture > 0.55 or biome=="shore" else (1 if biome=="forest" else 0)
				if biome=="mountain" or (moisture < 0.28 and terrain.rand_at(si,sj,seed_value+616) > 0.76): row = 3
				var tint: Color = [Color("#7fae4e"),Color("#478554"),Color("#5c8f6e"),Color("#b39e5c")][row]
				if season==2: tint=tint.lerp(Color("#b18d47"),.34)
				elif season==3: tint=tint.lerp(Color("#a49b79"),.52)
				tint = tint.lerp(Color("#6d8a52"), .22) * lerpf(.85,1.12,r)
				var y: float = terrain.height(x,z) - .02
				if near:
					var use_alta: bool = r > .90 and alta_count < alta_cap
					if use_alta:
						var sc := lerpf(.9, 1.25, r)
						_set_slot_instance("alta", alta_count, Transform3D(Basis(Vector3.UP, r*TAU).scaled(Vector3(sc,sc,sc)), Vector3(x,y,z)), tint)
						alta_count += 1
					elif near_count < near_cap:
						var sc := lerpf(1.15, 1.7, r)
						_set_slot_instance("near", near_count, Transform3D(Basis(Vector3.UP, r*TAU).scaled(Vector3(sc,sc,sc)), Vector3(x,y,z)), tint)
						near_count += 1
				elif far_count < far_cap:
					var sc := lerpf(1.3, 1.9, r)
					_set_slot_instance("far", far_count, Transform3D(Basis(Vector3.UP, r*TAU).scaled(Vector3(sc,sc,sc)), Vector3(x,y,z)), tint)
					far_count += 1
	_finish_slot("near", near_count)
	_finish_slot("alta", alta_count)
	_finish_slot("far", far_count)

func invalidate() -> void:
	grass_cell = Vector2i(-999,-999)

func set_detail(fog: float, reduce: bool) -> void:
	var nr := 25.0
	var fr := 40.0
	if reduce:
		nr = lerpf(25.0, 17.0, fog)
		fr = lerpf(40.0, 22.0, fog)
	if absf(near_radius-nr) > .5 or absf(far_radius-fr) > .5:
		near_radius = nr
		far_radius = fr
		invalidate()

func set_pushers(player: Vector3, npcs: Array) -> void:
	player_pos = player
	npc_positions = npcs
	_write_pushers()

func update_motion(previous: Vector3, position: Vector3, time: float, wind: Vector2) -> void:
	player_pos = position
	var grounded: bool = terrain.depth(position.x, position.z) < .12
	var moved := Vector2(position.x-previous.x, position.z-previous.z).length()
	var step_dist := Vector2(position.x-last_ghost_step.x, position.z-last_ghost_step.z).length()
	if grounded and moved > .001 and step_dist > .55 and time-ghost_time > .22:
		trail_ghosts.push_front(Vector4(position.x, position.z, 0.0, time))
		if trail_ghosts.size() > 3: trail_ghosts.pop_back()
		last_ghost_step = position
		ghost_time = time
	_write_pushers(time)

func _write_pushers(time: float = -1.0) -> void:
	var arr: Array[Vector4] = []
	if player_pos != Vector3.INF:
		arr.append(Vector4(player_pos.x, player_pos.z, 1.15, 1.0))
	for p_v in npc_positions:
		if arr.size() >= 8: break
		var p := p_v as Vector3
		arr.append(Vector4(p.x, p.z, 1.05, .9))
	for g in trail_ghosts:
		if arr.size() >= 8: break
		var strength := 1.0
		if time >= 0.0: strength = clampf(1.0-(time-g.w)/2.6, 0.0, 1.0)
		if strength > .03: arr.append(Vector4(g.x, g.y, 1.0, strength*.8))
	while arr.size() < 8: arr.append(Vector4.ZERO)
	for m_v in flex_materials:
		(m_v as ShaderMaterial).set_shader_parameter("pushers", arr)

func update_light(_direction: Vector3, _tint: Color, _energy: float) -> void:
	pass  # flexao shader lights itself (toon bands); API kept for world.gd

func visible_blades() -> int:
	if overview_mode or not visible: return 0
	var total := 0
	for slot in slots: total += int(slots[slot].count)
	return total
