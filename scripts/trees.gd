extends Node3D
const WeatherCycle = preload("res://scripts/weather_cycle.gd")
const Geo = preload("res://scripts/geometry.gd")
const BROADLEAF_VARIANTS := [
	preload("res://assets/village/tree_0.scn"),
	preload("res://assets/village/tree_1.scn"),
	preload("res://assets/village/tree_2.scn"),
	preload("res://assets/village/tree_3.scn"),
	preload("res://assets/village/tree_4.scn"),
	preload("res://assets/village/tree_5.scn"),
]
const Wood = preload("res://scripts/world_wood.gd")
const WorldScale=preload("res://scripts/world_scale.gd")
const BarkShader=preload("res://shaders/tree_bark.gdshader")
const CrownShader = preload("res://shaders/tree_crown.gdshader")
var bark_materials: Dictionary={}
var leaf_materials: Dictionary={}
const SurfaceSupport = preload("res://scripts/surface_support.gd")
const ForestDensity = preload("res://scripts/forest_density.gd")
# A5: Kit Exterior hero trees replace the primitive/.scn presentation.
# Simulation records are unchanged; species/biome pick the kit asset.
const KITDIR := "res://assets/biblioteca_3d/kits/kit_exterior/"
const AnimeMateriais = preload("res://assets/biblioteca_3d/anime_materiais.gd")
var kit_scenes: Dictionary = {}
var kit_sizes: Dictionary = {}
var observer_center := Vector3.ZERO
var impact_bursts: Array = []
var terrain
var records: Array = []
var shown: Dictionary = {}
var bird_branch_cache: Dictionary = {}
var rng = RandomNumberGenerator.new()
var harvested = 0
var radius = 65.0
var season = 0
var seed_value = 7241
var last_cell = Vector2i(-999,-999)
var last_season = -1
var day = 0
const SECTOR_SIZE: float=preload("res://scripts/terrain.gd").SECTOR_SIZE
var sector_records: Dictionary={}
var falling_ids: Dictionary={}
var indexed_count: int=-1
var clocks_initialized:=false
var last_daily_steps:=0
var last_falling_steps:=0
func sector_key(x: float,z: float) -> Vector2i:
	return Vector2i(floori(x/SECTOR_SIZE),floori(z/SECTOR_SIZE))
func index_tree(tree: Dictionary) -> void:
	var key:=sector_key(tree.x,tree.z)
	if not sector_records.has(key): sector_records[key]=[]
	sector_records[key].append(tree.id)
	if tree.state=="falling": falling_ids[tree.id]=true
func rebuild_index() -> void:
	sector_records.clear()
	falling_ids.clear()
	for tree in records: index_tree(tree)
	indexed_count=records.size()
func ensure_index() -> void:
	if indexed_count!=records.size(): rebuild_index()
func nearby_ids(center: Vector2,distance: float) -> Array:
	ensure_index()
	var lo:=sector_key(center.x-distance,center.y-distance)
	var hi:=sector_key(center.x+distance,center.y+distance)
	var ids: Array=[]
	for z in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			ids.append_array(sector_records.get(Vector2i(x,z),[]))
	ids.sort()
	return ids

func setup(t: Node3D,seed_number: int) -> void:
	terrain = t
	seed_value = seed_number
	rng.seed = seed_number
	# Fase 8 (Fase 6): com DENSE_FOREST_ENABLED desligado (padrão), o
	# sorteio é exatamente o de antes — 3000 tentativas uniformes, teto
	# 1150, floresta 100% / campo 14%. Ligado, sorteia em manchas.
	var cap: int = ForestDensity.tree_cap()
	var tries: int = ForestDensity.TREE_TRIES if ForestDensity.DENSE_FOREST_ENABLED else 3000
	for i in range(tries):
		if records.size()>=cap: break
		var point: Vector2
		if ForestDensity.DENSE_FOREST_ENABLED:
			point = ForestDensity.clustered_position(rng,seed_number)
		else:
			point = Vector2(rng.randf()*1024,rng.randf()*1024)
		var x: float = point.x
		var z: float = point.y
		var b = terrain.biome(x,z)
		if terrain.village_path(x,z) > 0.05 or Vector2(x,z).distance_to(terrain.VILLAGE) < 17.5: continue
		if ForestDensity.DENSE_FOREST_ENABLED:
			if not ForestDensity.should_spawn_tree(x,z,b,rng,seed_number): continue
		elif not (b=="forest" or (b=="field" and rng.randf()<.14)):
			continue
		records.append({"id":records.size(),"x":x,"z":z,"age":rng.randf_range(2,65),"species":rng.randi_range(0,2),"health":100.0,"water":terrain.wet(x,z),"state":"alive","direction":Vector2.RIGHT,"angle":0.0,"broken":0,"death":-1})

func tree_height(t: Dictionary) -> float:
	return .45+9.2*(1.-exp(-t.age/17.))

func build_tree(t: Dictionary, previous_solids: Array[RID] = []) -> StaticBody3D:
	var body: StaticBody3D
	if t.state == "falling":
		var moving := AnimatableBody3D.new()
		moving.sync_to_physics = false
		body = moving
	else:
		body = StaticBody3D.new()
	body.collision_layer = Geo.STRUCTURE_LAYER
	body.collision_mask = 0
	add_child(body)
	var h := tree_height(t)
	var r := .16 + h * .038
	var point := Vector2(t.x, t.z)
	var base := SurfaceSupport.area(terrain, point, Vector2.ONE * r)
	body.position = Vector3(t.x, base + .008, t.z)
	var bark := Color("#937d62") if t.species == 1 else Color("#6f523e")
	if t.state in ["falling", "fallen", "processed"]:
		var stump := StaticBody3D.new()
		stump.name = "Stump"
		add_child(stump)
		stump.collision_layer = Geo.STRUCTURE_LAYER
		stump.collision_mask = 0
		var stump_radius := r * 1.04
		stump.global_transform = SurfaceSupport.ground_pose(
			terrain, point, Vector2.ONE * stump_radius, float(t.id) * 2.39996, deg_to_rad(26.0))
		var stump_height := clampf(r * 1.15, WorldScale.STUMP_MIN, WorldScale.STUMP_MAX)
		var center := Vector3.UP * stump_height * .5
		if not add_kit_stump(stump, h):
			Wood.cylinder(stump, center, stump_height, stump_radius, bark)
		Wood.collider(stump, stump_height, stump_radius, Basis.IDENTITY, center)
		body.set_meta("stump", stump)
		if t.state == "processed" or int(t.broken) > 0:
			add_branch_remnants(stump, t, h)
	if t.state == "processed":
		body.collision_layer = 0
		return body
	if t.state == "fallen":
		var exclude := previous_solids.duplicate()
		var stump: StaticBody3D = body.get_meta("stump")
		exclude.append(stump.get_rid())
		for child in stump.find_children("*", "StaticBody3D", true, false):
			exclude.append(child.get_rid())
		if not add_kit_log(body, t, h, r):
			Wood.grounded_log(body, terrain, log_point(t), h * .86, r, t.direction, bark, exclude)
		return body

	var c: Color = [Color("#4a7047"), Color("#66824a"), Color("#3b6955")][t.species]
	if season == 2 and t.species != 2:
		c = Color(.72, .43, .18)
	c = c.lerp(Color(.53,.45,.24), 1.0 - t.health / 100.0)
	if int(t.broken) == 0 and kit_tree_asset(t) != "":
		build_kit_tree(body, t, h, r, c)
		if t.state == "falling":
			apply_fall(t, body)
		else:
			add_root_extension(body, t, h, r, bark, base, point)
		if t.state == "dead":
			add_branch_remnants(body, t, h)
		return body
	var trunk_height := h * (.69 if t.state == "dead" else .80)
	var trunk := Geo.limb(body, Vector3.ZERO, Vector3.UP * trunk_height, r, r * .25, bark, true)
	trunk.material_override = bark_material(bark)
	var canopy := Node3D.new()
	body.add_child(canopy)
	canopy.position.y = h * .44
	body.set_meta("canopy", canopy)
	var green: bool = t.state != "dead" and (season != 3 or t.species == 2)
	if t.species != 2 and t.state != "dead" and int(t.broken) == 0:
		trunk.hide()
		add_broadleaf(body, canopy, t, h, r, bark, c, green)
	else:
		for k in range(int(t.broken), 4 if t.species != 2 else 5):
			var angle: float = float(t.id) * 2.39996 + k * 2.39996
			var y := h * (.46 + k * .059)
			var reach := h * (.22 if t.species == 0 else .15)
			var tip := Vector3(cos(angle) * reach, y + h * .09, sin(angle) * reach)
			var branch := Geo.limb(body, Vector3(0, y - h * .11, 0), tip, r * .49, r * .15, bark, true)
			branch.material_override = bark_material(bark)
			if green and t.species != 2:
				var leaf_pos := tip - Vector3.UP * canopy.position.y
				var leaves := Geo.foliage(canopy, leaf_pos, h * .19, c.lightened(k * .042))
				leaves.scale = Vector3(1.28,.70,1.12) if t.species == 0 else Vector3(.84,1.30,.86)
		if green:
			if t.species == 2:
				add_pine_crown(canopy, h, int(t.id), int(t.broken), c)
			else:
				var top := Geo.foliage(canopy, Vector3(0,h*.43,0), h * .23, c.lightened(.07))
				top.scale = Vector3(1.24,.78,1.16) if t.species == 0 else Vector3(.82,1.18,.80)
	if t.state == "falling":
		apply_fall(t, body)
	else:
		add_root_extension(body, t, h, r, bark, base, point)
	if t.state == "dead":
		add_branch_remnants(body, t, h)
	return body

func add_root_extension(body: Node3D, t: Dictionary, h: float, r: float, bark: Color, base: float, point: Vector2) -> void:
	# A vertical trunk extends into the slope below its visible root collar.
	var low := base
	for axis in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var edge: Vector2 = point + axis * r
		low = minf(low, terrain.height(edge.x, edge.y))
	var root := Geo.limb(body, Vector3.UP * (low - base - .03), Vector3.UP * minf(.24, h * .16),
		r, r * .88, bark)
	root.material_override = bark_material(bark)

func add_branch_remnants(parent: Node3D, t: Dictionary, h: float) -> void:
	for k in range(clampi(int(t.broken), 1, 2)):
		var angle := float(t.id) * 2.39996 + float(k) * 2.39996
		var direction := Vector2.from_angle(angle)
		var gap := minf(1.2, h * .19) + float(k) * .35
		var point := Vector3(t.x + direction.x * gap, 0, t.z + direction.y * gap)
		var branch := StaticBody3D.new()
		branch.name = "FallenBranch"
		parent.add_child(branch, true)
		Wood.grounded_log(branch, terrain, point, clampf(h * .18, .5, 1.6), .08, direction, Color("#725542"))

func add_broadleaf(body: Node3D, canopy: Node3D, tree: Dictionary, height: float, radius: float,
		bark: Color, leaves: Color, with_leaves: bool) -> void:
	var variant := int(tree.species) * 3 + posmod(int(tree.id), 3)
	var model := (BROADLEAF_VARIANTS[variant] as PackedScene).instantiate() as Node3D
	var wood := model.get_node("Trunk") as MeshInstance3D
	var crown := model.get_node("Foliage") as MeshInstance3D
	var yaw := Basis(Vector3.UP, float(tree.id) * 2.39996)
	# The generator uses a six-meter trunk and a 37 cm radius at the root.
	var width := radius / .37
	var rise := height * .86 / 6.0
	var shape := yaw.scaled_local(Vector3(width, rise, width))
	wood.owner = null
	wood.reparent(body, false)
	wood.basis = shape
	wood.material_override = bark_material(bark)
	wood.set_layer_mask_value(2, true)
	if with_leaves:
		crown.owner = null
		crown.reparent(canopy, false)
		crown.basis = shape
		crown.position.y = -canopy.position.y
		# Use the same seasonal palette for every copy, including streamed trees.
		if not leaf_materials.has(leaves):
			var material := ShaderMaterial.new()
			material.shader = CrownShader
			material.set_shader_parameter("leaf_color", leaves)
			leaf_materials[leaves] = material
		crown.material_override = leaf_materials[leaves]
		crown.set_layer_mask_value(2, true)
	model.free()


# --- A5 Kit Exterior trees ---------------------------------------------------
func kit_scene(path: String) -> PackedScene:
	if kit_scenes.has(path): return kit_scenes[path]
	var scene: PackedScene = null
	if ResourceLoader.exists(path): scene = load(path)
	kit_scenes[path] = scene
	return scene

func kit_native_size(path: String) -> Vector3:
	if kit_sizes.has(path): return kit_sizes[path]
	var size := Vector3(6, 9.4, 6)
	var scene := kit_scene(path)
	if scene != null:
		var probe := scene.instantiate() as Node3D
		add_child(probe)
		var merged := AABB()
		var first := true
		for mi in probe.find_children("*", "MeshInstance3D", true, false):
			var box: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			merged = box if first else merged.merge(box)
			first = false
		if not first: size = merged.size
		probe.queue_free()
	kit_sizes[path] = size
	return size

func kit_tree_asset(t: Dictionary) -> String:
	# Presentation mapping only: record species stays the simulation truth.
	if t.state == "dead":
		return "arvore_seca" if kit_scene(KITDIR+"arvore_seca/arvore_seca.glb") != null else ""
	var asset := "arvore_hero"
	if int(t.species) == 2:
		asset = "arvore_pinheiro"
	elif int(t.species) == 1:
		asset = "arvore_frutifera"
	else:
		var b: String = terrain.biome(t.x, t.z)
		if b == "mountain":
			asset = "arvore_pinheiro"
		elif b == "shore" or terrain.signed_depth(t.x, t.z) > -3.0:
			asset = "arvore_salgueiro"
		elif tree_height(t) < 3.4:
			asset = "arvore_jovem"
	if kit_scene(KITDIR+asset+"/"+asset+".glb") == null:
		return "arvore_hero" if kit_scene(KITDIR+"arvore_hero/arvore_hero.glb") != null else ""
	return asset

func build_kit_tree(body: StaticBody3D, t: Dictionary, h: float, r: float, c: Color) -> void:
	var asset := kit_tree_asset(t)
	var dist := Vector2(observer_center.x-t.x, observer_center.z-t.z).length()
	var lod := 1 if dist > 38.0 else 0
	var path := KITDIR+asset+"/"+asset+("_lod1.glb" if lod == 1 else ".glb")
	var scene := kit_scene(path)
	if scene == null:
		path = KITDIR+asset+"/"+asset+".glb"
		scene = kit_scene(path)
		lod = 0
	body.set_meta("lod", lod)
	var native := kit_native_size(KITDIR+asset+"/"+asset+".glb")
	var s := clampf(h/maxf(native.y, .1), .25, 1.7)
	var visual := scene.instantiate() as Node3D
	visual.name = "Visual"
	body.add_child(visual)
	visual.basis = Basis(Vector3.UP, float(t.id) * 2.39996).scaled(Vector3(s, s, s))
	AnimeMateriais.apply(visual)
	# Canopy pivot keeps the legacy wind contract (meta "canopy" at h*.44).
	var canopy := Node3D.new()
	canopy.name = "CanopyPivot"
	visual.add_child(canopy)
	canopy.position.y = native.y * .44
	body.set_meta("canopy", canopy)
	var green: bool = t.state != "dead" and (season != 3 or int(t.species) == 2)
	var tint := Color(clampf(c.r/.35, .55, 1.5), clampf(c.g/.49, .55, 1.5), clampf(c.b/.27, .55, 1.5))
	var canopy_mats: Array = []
	var meshes: Array = visual.find_children("*", "MeshInstance3D", true, false)
	for mi_v in meshes:
		var mi := mi_v as MeshInstance3D
		var lname := mi.name.to_lower()
		if lname.contains("copa") or lname.contains("folha"):
			mi.reparent(canopy, false)
			mi.position.y -= native.y * .44
			if not green: mi.hide()
			for surf in range(mi.mesh.get_surface_count()):
				var mat := mi.get_surface_override_material(surf)
				if mat == null: mat = mi.mesh.surface_get_material(surf)
				if mat is ShaderMaterial:
					var dup := (mat as ShaderMaterial).duplicate() as ShaderMaterial
					var base_tint: Color = dup.get_shader_parameter("albedo_tint")
					dup.set_shader_parameter("albedo_tint", Color(base_tint.r*tint.r, base_tint.g*tint.g, base_tint.b*tint.b, base_tint.a))
					mi.set_surface_override_material(surf, dup)
					canopy_mats.append(dup)
		elif lname.contains("fruto"):
			mi.visible = t.state == "alive" and season in [0, 1]
		elif lname.contains("galho") or lname.contains("tronco"):
			mi.name = "Trunk"
	body.set_meta("canopy_mats", canopy_mats)
	# Trunk collider from the simulation radius (gameplay reservation radius).
	var shape := CylinderShape3D.new()
	shape.radius = r * .92
	shape.height = 3.4
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 1.7
	body.add_child(collision)
	if t.state == "alive" and int(t.get("chops", 0)) > 0:
		add_notch(body, t, s)
	if t.state == "alive":
		add_base_twigs(body, t)

func add_base_twigs(body: Node3D, t: Dictionary) -> void:
	# Decorative twig scatter under the canopy (harvestable ones live in flora).
	var count := 1 + posmod(int(t.id) * 7, 2)
	for k in range(count):
		var variant: String = ["galho_quebrado_a", "galho_quebrado_b", "galho_quebrado_c"][posmod(int(t.id) + k, 3)]
		var scene := kit_scene(KITDIR+variant+"/"+variant+".glb")
		if scene == null: return
		var twig := scene.instantiate() as Node3D
		body.add_child(twig)
		var angle := float(t.id) * 1.7 + float(k) * 2.4
		var dist := 1.1 + .5 * float(posmod(int(t.id) * 3 + k, 3))
		var px: float = t.x + cos(angle) * dist
		var pz: float = t.z + sin(angle) * dist
		twig.position = Vector3(cos(angle) * dist, terrain.height(px, pz) - body.position.y + .03, sin(angle) * dist)
		twig.rotation.y = angle * 2.3
		AnimeMateriais.apply(twig)

func chops_needed(t: Dictionary) -> int:
	return clampi(3 + int(tree_height(t) / 3.2), 3, 6)

func chop(t: Dictionary, pos: Vector3) -> Dictionary:
	# One axe hit: deepens the notch; fells when the notch is complete.
	if t.is_empty() or t.state != "alive": return {"felled": false, "chops": 0, "needed": 0}
	var needed := chops_needed(t)
	var chops := int(t.get("chops", 0)) + 1
	t.chops = chops
	if chops == 1:
		t.notch_side = atan2(pos.z - t.z, pos.x - t.x)
	if chops >= needed:
		cut(t, pos)
		return {"felled": true, "chops": chops, "needed": needed}
	if shown.has(t.id):
		var body: Node3D = shown[t.id]
		if body.has_meta("notch"):
			(body.get_meta("notch") as Node).queue_free()
			body.remove_meta("notch")
		var s := clampf(tree_height(t)/maxf(kit_native_size(KITDIR+kit_tree_asset(t)+"/"+kit_tree_asset(t)+".glb").y, .1), .25, 1.7)
		add_notch(body, t, s)
		spawn_chips(body, t)
	return {"felled": false, "chops": chops, "needed": needed}

func add_notch(body: Node3D, t: Dictionary, s: float) -> void:
	# Visible axe notch: fresh-wood disc + dark wedge, growing per chop.
	var frac := clampf(float(int(t.get("chops", 0))) / float(chops_needed(t)), 0.0, 1.0)
	var side := float(t.get("notch_side", 0.0))
	var trunk_r := .33 * s # raio medido do tronco hero a 1,0 m ≈ 0,31 (ficha A5)
	var notch := Node3D.new()
	notch.name = "Notch"
	body.add_child(notch)
	notch.position = Vector3(cos(side) * trunk_r * .94, 1.02, sin(side) * trunk_r * .94)
	notch.basis = Basis(Vector3.UP, -side + PI/2.0)
	body.set_meta("notch", notch)
	var disc_r := lerpf(.055, .175, frac)
	var disc_mesh := CylinderMesh.new()
	disc_mesh.top_radius = disc_r
	disc_mesh.bottom_radius = disc_r
	disc_mesh.height = .03
	disc_mesh.radial_segments = 14
	var disc := MeshInstance3D.new()
	disc.mesh = disc_mesh
	disc.rotation.x = PI/2.0
	var disc_mat := StandardMaterial3D.new()
	disc_mat.albedo_color = Color("#eccf9a")
	disc_mat.roughness = .9
	disc_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	disc_mat.specular_mode = BaseMaterial3D.SPECULAR_TOON
	disc.material_override = disc_mat
	notch.add_child(disc)
	var wedge_mesh := BoxMesh.new()
	wedge_mesh.size = Vector3(disc_r * 1.8, .085, .04 + frac * trunk_r * .85)
	var wedge := MeshInstance3D.new()
	wedge.mesh = wedge_mesh
	wedge.position = Vector3(0, disc_r * .55, -wedge_mesh.size.z * .18)
	wedge.rotation.x = -.55
	var wedge_mat := StandardMaterial3D.new()
	wedge_mat.albedo_color = Color("#2a1a0e")
	wedge_mat.roughness = 1.0
	wedge_mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	wedge_mat.specular_mode = BaseMaterial3D.SPECULAR_TOON
	wedge.material_override = wedge_mat
	notch.add_child(wedge)

func spawn_chips(body: Node3D, t: Dictionary) -> void:
	var chips: GPUParticles3D
	if body.has_meta("chips"):
		chips = body.get_meta("chips")
	else:
		chips = GPUParticles3D.new()
		chips.amount = 12
		chips.one_shot = true
		chips.explosiveness = .9
		chips.lifetime = .45
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0, .6, 1)
		pm.spread = 38.0
		pm.initial_velocity_min = 1.2
		pm.initial_velocity_max = 2.2
		pm.gravity = Vector3(0, -6.0, 0)
		pm.scale_min = .5
		pm.scale_max = 1.1
		chips.process_material = pm
		var quad := BoxMesh.new()
		quad.size = Vector3(.05, .02, .09)
		var qmat := StandardMaterial3D.new()
		qmat.albedo_color = Color("#c9a86a")
		qmat.roughness = .95
		quad.material = qmat
		chips.draw_pass_1 = quad
		body.add_child(chips)
		body.set_meta("chips", chips)
	var side := float(t.get("notch_side", 0.0))
	chips.position = Vector3(cos(side) * .4, 1.05, sin(side) * .4)
	chips.basis = Basis(Vector3.UP, -side + PI/2.0)
	chips.restart()

func spawn_impact_burst(at: Vector3) -> void:
	var burst := GPUParticles3D.new()
	burst.amount = 42
	burst.one_shot = true
	burst.explosiveness = .85
	burst.lifetime = 1.1
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 65.0
	pm.initial_velocity_min = 1.4
	pm.initial_velocity_max = 3.2
	pm.gravity = Vector3(0, -3.4, 0)
	pm.scale_min = .8
	pm.scale_max = 1.8
	pm.color_ramp = _burst_ramp()
	burst.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(.16, .16)
	var qmat := StandardMaterial3D.new()
	qmat.vertex_color_use_as_albedo = true
	qmat.roughness = 1.0
	qmat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = qmat
	burst.draw_pass_1 = quad
	burst.position = at
	add_child(burst)
	burst.emitting = true
	impact_bursts.append({"node": burst, "t": 1.4})

func _burst_ramp() -> GradientTexture1D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(.45, .62, .30, 1))
	gradient.set_color(1, Color(.62, .52, .34, 0))
	var tex := GradientTexture1D.new()
	tex.gradient = gradient
	return tex

func add_kit_stump(stump: StaticBody3D, h: float) -> bool:
	var scene := kit_scene(KITDIR+"toco_hero/toco_hero.glb")
	if scene == null: return false
	var visual := scene.instantiate() as Node3D
	stump.add_child(visual)
	# Toco derivado do tronco hero: mesma escala visual da árvore em pé.
	var native_h: float = kit_native_size(KITDIR+"arvore_hero/arvore_hero.glb").y
	var s := clampf(h / maxf(native_h, .1), .25, 1.7)
	visual.scale = Vector3(s, s, s)
	AnimeMateriais.apply(visual)
	return true

func add_kit_log(body: StaticBody3D, t: Dictionary, h: float, r: float) -> bool:
	var scene := kit_scene(KITDIR+"tronco_caido_hero/tronco_caido_hero.glb")
	if scene == null: return false
	var native := kit_native_size(KITDIR+"tronco_caido_hero/tronco_caido_hero.glb")
	var dir: Vector2 = t.direction
	var length := h * .86
	var base3 := Vector3(t.x, terrain.height(t.x, t.z) + r * .55, t.z)
	var tip_x: float = t.x + dir.x * length
	var tip_z: float = t.z + dir.y * length
	var tip3 := Vector3(tip_x, terrain.height(tip_x, tip_z) + r * .4, tip_z)
	var x_axis := (tip3 - base3).normalized()
	var z_axis := x_axis.cross(Vector3.UP)
	if z_axis.length_squared() < .001: z_axis = Vector3(0, 0, 1)
	z_axis = z_axis.normalized()
	var y_axis := z_axis.cross(x_axis).normalized()
	var sx := length / maxf(native.x, .1)
	var syz := clampf(r / .35, .5, 1.25)
	var seg_frac := clampf(float(int(t.get("log_segments", 5))) / 5.0, .08, 1.0)
	var log_visual := scene.instantiate() as Node3D
	log_visual.name = "LogVisual"
	body.add_child(log_visual)
	log_visual.transform = Transform3D(Basis(x_axis, y_axis, z_axis).scaled(Vector3(sx * seg_frac, syz, syz)), base3 - body.position)
	AnimeMateriais.apply(log_visual)
	body.set_meta("log_visual", log_visual)
	body.set_meta("log_base_sx", sx)
	body.set_meta("log_basis", Basis(x_axis, y_axis, z_axis))
	body.set_meta("log_syz", syz)
	var shape := CapsuleShape3D.new()
	shape.radius = r * .85
	shape.height = length
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.transform = Transform3D(Basis(x_axis, y_axis, z_axis) * Basis(Vector3(0, 0, 1), PI/2.0), base3 - body.position + x_axis * length * .5)
	body.add_child(collision)
	return true

func _refresh_log_visual(t: Dictionary) -> void:
	if not shown.has(t.id): return
	var body: Node3D = shown[t.id]
	if not body.has_meta("log_visual"): return
	var log_visual: Node3D = body.get_meta("log_visual")
	var seg_frac := clampf(float(int(t.get("log_segments", 5))) / 5.0, .08, 1.0)
	var basis: Basis = body.get_meta("log_basis")
	log_visual.basis = basis.scaled(Vector3(float(body.get_meta("log_base_sx")) * seg_frac, float(body.get_meta("log_syz")), float(body.get_meta("log_syz"))))

func set_log_progress(t: Dictionary, frac: float) -> void:
	# Presentation-only shrink while an NPC gathers the trunk (take_log at end).
	if not shown.has(t.id): return
	var body: Node3D = shown[t.id]
	if not body.has_meta("log_visual"): return
	var log_visual: Node3D = body.get_meta("log_visual")
	var basis: Basis = body.get_meta("log_basis")
	log_visual.basis = basis.scaled(Vector3(float(body.get_meta("log_base_sx")) * maxf(.08, 1.0 - frac * .92), float(body.get_meta("log_syz")), float(body.get_meta("log_syz"))))

func chop_log(t: Dictionary, pos: Vector3) -> int:
	# One hit on the fallen trunk: +2 wood, trunk shrinks one segment.
	if t.is_empty() or t.state != "fallen": return 0
	var seg := int(t.get("log_segments", 5))
	if seg <= 0: return 0
	seg -= 1
	t.log_segments = seg
	if shown.has(t.id): spawn_chips(shown[t.id], t)
	if seg <= 0:
		_process_trunk(t)
	else:
		_refresh_log_visual(t)
	return 2

func _process_trunk(t: Dictionary) -> void:
	t.state = "processed"
	t.death = day
	remove_visual(t.id)
	last_cell = Vector2i(-999,-999)

func bark_material(color: Color) -> ShaderMaterial:
	if not bark_materials.has(color):
		var mat := ShaderMaterial.new()
		mat.shader=BarkShader
		mat.set_shader_parameter("bark_color",color)
		bark_materials[color]=mat
	return bark_materials[color] as ShaderMaterial

func add_pine_crown(parent: Node3D, height: float, seed_id: int, broken: int, tint: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tier in range(mini(broken, 2), 4):
		var width := height * (.274 - tier * .045)
		var y := height * (.13 + tier * .145)
		var origin := Vector3(sin(seed_id + tier) * width * .10, y, cos(seed_id - tier) * width * .11)
		var tier_tint := tint.lerp(Color("#89a467"), tier * .13)
		var leaves: Array[PackedVector3Array] = []
		for band in 4:
			var ring := PackedVector3Array()
			for i in 13:
				ring.append(pine_ring_point(height, seed_id, tier, band, i))
			leaves.append(ring)
		for j in 3:
			for i in 13:
				var k := (i + 1) % 13
				var lower := leaves[j]
				var upper := leaves[j+1]
				var color := tier_tint.darkened((2 - j) * .095).lightened((.5 + .5 * sin(i * 4.7 + seed_id)) * .10)
				add_pine_face(st, lower[i], lower[k], upper[i], origin, color)
				add_pine_face(st, lower[k], upper[k], upper[i], origin, color)
	st.index()
	var crown := MeshInstance3D.new()
	crown.mesh = st.commit()
	crown.material_override = pine_material()
	crown.set_layer_mask_value(2, true)
	parent.add_child(crown)

func pine_ring_point(height: float, seed_id: int, tier: int, band: int, i: int) -> Vector3:
	var width := height*(.274-tier*.045)
	var y := height*(.13+tier*.145)
	var origin := Vector3(sin(seed_id+tier)*width*.10,y,cos(seed_id-tier)*width*.11)
	var theta := TAU*i/13.0+tier*.37
	var direction := Vector3(cos(theta),0.0,sin(theta))
	var jitter := .97+sin(theta*5.0+seed_id*.82)*.16+cos(theta*3.0+tier)*.09
	var spread: float = [.56,1.0,.55,.05][band]
	var rise: float = [0.0,.048,.17,.28][band]
	var droop := sin(theta*4.0+tier+seed_id)*spread*width*.17
	return origin+direction*width*spread*jitter+Vector3.UP*(height*rise+droop)

func add_pine_face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, origin: Vector3, tint: Color) -> void:
	var n := (c - a).cross(b - a).normalized()
	var facing := n.dot((a + b + c) / 3.0 - origin)
	st.set_color(tint)
	st.set_normal(n if facing >= 0 else -n)
	st.add_vertex(a)
	st.add_vertex(b if facing >= 0 else c)
	st.add_vertex(c if facing >= 0 else b)

var pine_surface: StandardMaterial3D
func pine_material() -> StandardMaterial3D:
	if pine_surface == null:
		pine_surface = StandardMaterial3D.new()
		pine_surface.vertex_color_use_as_albedo = true
		pine_surface.vertex_color_is_srgb = true
		pine_surface.roughness = .96
		pine_surface.metallic_specular = .12
	return pine_surface

func remove_visual(id: int) -> void:
	if shown.has(id):
		var n = shown[id]
		n.hide()
		Geo.disable_solids(n)
		if n.has_meta("stump"):
			var stump: Node3D = n.get_meta("stump")
			if is_instance_valid(stump):
				stump.hide()
				Geo.disable_solids(stump)
				stump.queue_free()
		n.queue_free()
		shown.erase(id)

func set_detail_range(tree_range: float) -> void:
	if absf(radius-tree_range)<.5: return
	radius=tree_range
	last_cell=Vector2i(-999,-999)

func update_visible(center: Vector3) -> void:
	observer_center = center
	var cell = Vector2i(floori(center.x/12),floori(center.z/12))
	if cell==last_cell and season==last_season: return
	if season!=last_season:
		for id in shown.keys(): remove_visual(id)
	last_cell = cell
	last_season = season
	var point:=Vector2(center.x,center.z)
	for id in shown.keys():
		var tree: Dictionary=records[id]
		if tree.state=="decayed" or point.distance_squared_to(Vector2(tree.x,tree.z))>=radius*radius: remove_visual(id)
		elif tree.state in ["alive","dead"]:
			var want_lod := 1 if point.distance_to(Vector2(tree.x,tree.z)) > 38.0 else 0
			if int((shown[id] as Node).get_meta("lod", 0)) != want_lod:
				remove_visual(id)
	for id in nearby_ids(point,radius):
		var tree: Dictionary=records[id]
		if tree.state!="decayed" and not shown.has(id) and point.distance_squared_to(Vector2(tree.x,tree.z))<radius*radius:
			shown[id]=build_tree(tree)

# Keep the trunk footprint reserved even while no geometry is streamed there.
func blocks_unloaded_trunk(previous: Vector2, next: Vector2, padding: float) -> bool:
	for id in nearby_ids(next, 12.0):
		if shown.has(id):
			continue
		var tree: Dictionary = records[id]
		if tree.state == "decayed":
			continue
		var origin := Vector2(tree.x, tree.z)
		var height := tree_height(tree)
		var radius := .16 + height * .038 + padding
		if next.distance_squared_to(origin) < radius * radius and next.distance_squared_to(origin) < previous.distance_squared_to(origin):
			return true
		if tree.state == "fallen":
			var end := origin + Vector2(tree.direction) * height * .86
			var next_gap := next.distance_squared_to(Geometry2D.get_closest_point_to_segment(next, origin, end))
			var prior_gap := previous.distance_squared_to(Geometry2D.get_closest_point_to_segment(previous, origin, end))
			if next_gap < radius * radius and next_gap < prior_gap:
				return true
	return false

func occupies_plant_spot(point: Vector2, clearance: float) -> bool:
	for id in nearby_ids(point, 11.0 + clearance):
		var tree: Dictionary = records[id]
		if tree.state == "decayed":
			continue
		var base := Vector2(tree.x, tree.z)
		var h := tree_height(tree)
		var reach := .16 + h * .038 + clearance
		if point.distance_squared_to(base) < reach * reach:
			return true
		if tree.state == "fallen":
			var tip := base + Vector2(tree.direction) * h * .86
			var near := Geometry2D.get_closest_point_to_segment(point, base, tip)
			if point.distance_squared_to(near) < reach * reach:
				return true
	return false

func nearest(pos: Vector3, max_distance: float, state: String = "alive") -> Dictionary:
	var best: Dictionary = {}
	var dist = max_distance
	# Fallen trunks may extend beyond their original cell.
	for id in nearby_ids(Vector2(pos.x,pos.z),max_distance+30.0 if state=="fallen" else max_distance):
		var t: Dictionary=records[id]
		if t.state!=state: continue
		var point := log_point(t) if state=="fallen" else Vector3(t.x,0,t.z)
		var d := Vector2(point.x-pos.x,point.z-pos.z).length()
		if state=="fallen":
			var start := Vector2(t.x,t.z)
			var end := start + Vector2(t.direction) * tree_height(t) * .82
			d = Vector2(pos.x,pos.z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(pos.x,pos.z),start,end))
		if d<dist:
			dist=d
			best=t
	return best

func cut(t: Dictionary, pos: Vector3) -> void:
	if t.is_empty() or t.state!="alive": return
	var d = Vector2(t.x-pos.x,t.z-pos.z).normalized()
	if d.length_squared()<.01: d=Vector2.RIGHT
	t.direction=d
	t.state="falling"
	t.angle=0.0
	t.death=day
	t.health=0.0
	t.chops=chops_needed(t)
	t.log_segments=5
	harvested+=1
	ensure_index()
	falling_ids[t.id]=true
	# Remote workers change the same record without creating a visual node.
	if shown.has(t.id):
		remove_visual(t.id)
		shown[t.id]=build_tree(t)
	last_cell=Vector2i(-999,-999)

func apply_fall(t: Dictionary, body: Node3D) -> void:
	var dir = Vector3(t.direction.x,0,t.direction.y)
	var axis = Vector3.UP.cross(dir).normalized()
	body.quaternion=Quaternion(axis,t.angle)
	var h = tree_height(t)
	if body.has_meta("canopy"):
		# Canopy shudder grows as the fall accelerates.
		var canopy: Node3D = body.get_meta("canopy")
		var frac: float = t.angle/(PI/2.0)
		canopy.rotation.z = sin(t.angle*22.0)*.05*frac
		canopy.rotation.x = cos(t.angle*17.0)*.035*frac
	var radius: float = .16 + h * .038
	var base := SurfaceSupport.area(terrain, Vector2(t.x,t.z), Vector2.ONE * radius * .78) + .012
	var lift = 0.0
	for k in range(0,13):
		var p = body.quaternion*Vector3(0,h*.83*k/12.0,0)
		lift=maxf(lift,terrain.height(t.x+p.x,t.z+p.z)-base-p.y+radius*sin(t.angle))
	body.position.y = base+lift

func simulate(dt: float) -> void:
	ensure_index()
	last_falling_steps=0
	for i in range(impact_bursts.size()-1, -1, -1):
		impact_bursts[i].t -= dt
		if impact_bursts[i].t <= 0.0:
			(impact_bursts[i].node as Node).queue_free()
			impact_bursts.remove_at(i)
	# Impact bounce: the fresh trunk settles with a short squash.
	for id in shown:
		var body: Node3D = shown[id]
		if body.has_meta("bounce_t"):
			var bt := float(body.get_meta("bounce_t")) + dt
			if bt >= .35:
				body.remove_meta("bounce_t")
				if body.has_meta("log_visual"):
					_refresh_log_visual(records[id])
			else:
				body.set_meta("bounce_t", bt)
				if body.has_meta("log_visual"):
					var log_visual: Node3D = body.get_meta("log_visual")
					var basis: Basis = body.get_meta("log_basis")
					var squash := 1.0 - .09*sin(bt/.35*PI)
					log_visual.basis = basis.scaled(Vector3(float(body.get_meta("log_base_sx")), float(body.get_meta("log_syz"))*squash, float(body.get_meta("log_syz"))))
	# Only unfinished falls are scheduled, including already-started remote work.
	for id in falling_ids.keys():
		var t: Dictionary=records[id]
		if t.state!="falling":
			falling_ids.erase(id)
			continue
		last_falling_steps+=1
		# Ease-in fall: ~1.4 s from first tilt to ground impact.
		t.angle=minf(PI/2,t.angle+dt*(.4+t.angle*1.25))
		if shown.has(t.id): apply_fall(t,shown[t.id])
		if t.angle>=PI/2-.001:
			t.angle=PI/2
			t.state="fallen"
			falling_ids.erase(id)
			if shown.has(t.id):
				var moving: StaticBody3D = shown[t.id]
				var exclude: Array[RID] = [moving.get_rid()]
				if moving.has_meta("stump"):
					var stump: StaticBody3D = moving.get_meta("stump")
					exclude.append(stump.get_rid())
					for child in stump.find_children("*", "StaticBody3D", true, false):
						exclude.append(child.get_rid())
				remove_visual(t.id)
				shown[t.id]=build_tree(t, exclude)
				shown[t.id].set_meta("bounce_t", 0.0)
				var dir: Vector2 = t.direction
				var hx: float = t.x + dir.x * tree_height(t) * .8
				var hz: float = t.z + dir.y * tree_height(t) * .8
				spawn_impact_burst(Vector3(hx, terrain.height(hx, hz) + .7, hz))

func daily(new_day: int, rain: float, temp: float,scope: Variant=null) -> void:
	if new_day<=day: return
	var previous_day: int=day
	day=new_day
	if not clocks_initialized:
		for tree in records:
			if not tree.has("last_day"): tree.last_day=previous_day
		clocks_initialized=true
	season=WeatherCycle.season(day)
	ensure_index()
	last_daily_steps=0
	var babies: Array = []
	var ids: Array=[]
	if scope==null:
		for tree in records: ids.append(tree.id)
	else:
		for key in scope: ids.append_array(sector_records.get(key,[]))
	ids.sort()
	for id in ids:
		var t: Dictionary=records[id]
		if t.state=="decayed": continue
		last_daily_steps+=1
		var elapsed: int=maxi(1,day-int(t.get("last_day",previous_day)))
		t.last_day=day
		if t.state=="alive":
			# Reconcile age without replaying every missed growth/health tick.
			t.age+=float(elapsed)/360.0
			t.water=lerpf(t.water,clampf(terrain.wet(t.x,t.z)*.64+rain*.43-maxf(0,temp-30)*.018,0,1),.045)
			t.health=clampf(t.health-maxf(0,.32-t.water)*5.4+(t.water-.32)*.22-(1.5 if terrain.depth(t.x,t.z)>.5 else 0.),0,100)
			if t.health<=0 or t.age>100:
				t.state="dead"
				t.death=day
				remove_visual(t.id)
			elif season==0 and t.age>12 and t.health>80 and rng.randf()<.00016 and records.size()+babies.size()<ForestDensity.tree_cap():
				var x=t.x+rng.randf_range(-12,12)
				var z=t.z+rng.randf_range(-12,12)
				if x>2 and z>2 and x<1022 and z<1022 and terrain.depth(x,z)<.05:
					babies.append({"id":records.size()+babies.size(),"x":x,"z":z,"age":0.,"species":t.species,"health":100.,"water":terrain.wet(x,z),"state":"alive","direction":Vector2.RIGHT,"angle":0.,"broken":0,"death":-1})
		elif t.state == "processed" and t.death >= 0 and day-t.death > 120 and rng.randf() < .004:
			# Stump regrowth hook: a living stump can sprout a new sapling.
			t.state = "alive"
			t.age = .4
			t.health = 55.0
			t.chops = 0
			t.broken = 0
			t.death = -1
			remove_visual(t.id)
		elif t.state in ["dead","processed"] and t.death>=0 and day-t.death>(540 if t.state=="dead" else 300):
			t.state="decayed"
			remove_visual(t.id)
	for baby in babies:
		baby.last_day=day
		records.append(baby)
		index_tree(baby)
	indexed_count=records.size()
	last_cell=Vector2i(-999,-999)


func log_point(tree: Dictionary) -> Vector3:
	var dir: Vector2 = tree.direction
	var offset := dir * tree_height(tree) * .43
	return Vector3(tree.x+offset.x,0,tree.z+offset.y)

func take_log(tree: Dictionary) -> int:
	if tree.is_empty() or tree.state!="fallen": return 0
	var wood := 2 * int(tree.get("log_segments", 5))
	_process_trunk(tree)
	return wood


var canopy_wind_elapsed: float=0.0
const CANOPY_WIND_INTERVAL: float=1.0/30.0
func apply_wind(dt: float, field: Vector2, player_pos: Vector3 = Vector3.INF) -> void:
	# Visual canopy only; retain shared input and accumulated time.
	canopy_wind_elapsed+=maxf(0.0,dt)
	if canopy_wind_elapsed+.000001<CANOPY_WIND_INTERVAL: return
	var weight := 1.0-exp(-canopy_wind_elapsed*1.15)
	canopy_wind_elapsed=0.0
	for id in shown:
		var body: Node3D = shown[id]
		if not body.has_meta("canopy") or records[id].state!="alive": continue
		var canopy: Node3D = body.get_meta("canopy")
		var response := .055 if records[id].species==2 else .084
		var local := field*response*(.85+.15*sin(id*2.39996))
		canopy.rotation.x = lerpf(canopy.rotation.x,local.y,weight)
		canopy.rotation.z = lerpf(canopy.rotation.z,-local.x,weight)
		# Canopy fade: never hide the player under a crown (top-down camera).
		if body.has_meta("canopy_mats"):
			var near := player_pos != Vector3.INF and Vector2(player_pos.x-records[id].x, player_pos.z-records[id].z).length() < 10.0
			for mat_v in body.get_meta("canopy_mats"):
				var mat := mat_v as ShaderMaterial
				if near:
					mat.set_shader_parameter("fade_center", Vector2(player_pos.x, player_pos.z))
					mat.set_shader_parameter("fade_radius", 5.5)
					mat.set_shader_parameter("fade_min_y", player_pos.y + 1.1)
				elif mat.get_shader_parameter("fade_radius") != null and float(mat.get_shader_parameter("fade_radius")) > 0.0:
					mat.set_shader_parameter("fade_radius", 0.0)

# A distant fire changes the existing forest, without materializing trees.
# Limit the affected records to a small area and the event's severity.
func damage_fire(center: Vector2,limit: int,event_day: int) -> int:
	var damaged:=0
	for id in nearby_ids(center,64.0):
		if damaged>=limit: break
		var tree: Dictionary=records[id]
		if tree.state!="alive" or center.distance_squared_to(Vector2(tree.x,tree.z))>64.0*64.0: continue
		tree.state="dead"
		tree.health=0.0
		tree.death=event_day
		tree.last_day=event_day
		remove_visual(id)
		damaged+=1
	if damaged>0: last_cell=Vector2i(-999,-999)
	return damaged


func bird_perch(tree: Dictionary, variation: int) -> Vector3:
	if tree.is_empty() or tree.state != "alive" or not shown.has(tree.id):
		return Vector3.INF
	var body: Node3D = shown[tree.id]
	if not is_instance_valid(body):
		return Vector3.INF
	if tree.species==2:
		var crown: Node3D = body.get_meta("canopy")
		var point := pine_ring_point(tree_height(tree),tree.id,3,3,posmod(variation+12,13))
		return crown.to_global(point)+Vector3.UP*.045
	var wood := body.get_node_or_null("Trunk") as MeshInstance3D
	if wood != null:
		var mesh: Mesh = wood.mesh
		if not bird_branch_cache.has(mesh):
			var options: Array[Vector3] = []
			var faces := mesh.get_faces()
			for i in range(0, faces.size(), 3):
				var a := faces[i]
				var b := faces[i+1]
				var c := faces[i+2]
				var center := (a+b+c)/3.0
				var normal := (b-a).cross(c-a).normalized()
				if center.y > 2.1 and center.y < 5.3 and Vector2(center.x,center.z).length() > .95 and absf(normal.y) > .48:
					options.append(center)
			options.sort_custom(func(a, b): return Vector2(a.x,a.z).length_squared() > Vector2(b.x,b.z).length_squared())
			bird_branch_cache[mesh] = options.slice(0, 8)
		var points: Array = bird_branch_cache[mesh]
		if not points.is_empty():
			return wood.to_global(points[posmod(variation, points.size())]) + Vector3.UP*.08
		return Vector3.INF
	var limb := clampi(1+posmod(variation, 2), int(tree.broken), 3)
	var height := tree_height(tree)
	var angle := float(tree.id+limb)*2.39996
	var reach := height*(.22 if tree.species==0 else .15)*.92
	return body.to_global(Vector3(cos(angle)*reach, height*(.46+.059*limb+.084), sin(angle)*reach)) + Vector3.UP*.08
