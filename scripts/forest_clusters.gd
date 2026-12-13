extends Node3D

# A5: forest volume clusters (Kit Exterior CLU assets). Deterministic
# placement from the world seed; streamed by distance with LOD0/LOD1/
# impostor. Physical trunk colliders only near the camera (camera-observer
# rule); far clusters are visual volume. Derived state: nothing is saved.
const KITDIR := "res://assets/biblioteca_3d/kits/kit_exterior/"
const AnimeMateriais = preload("res://assets/biblioteca_3d/anime_materiais.gd")
const ForestDensity = preload("res://scripts/forest_density.gd")
const Geo = preload("res://scripts/geometry.gd")
const GRID_STEP := 16.0
var terrain
var forest
var seed_value := 0
var occupied_ground: Callable
var placements: Array = []  # {pos: Vector2, asset: String, yaw: float, scale: float, id: int}
var shown: Dictionary = {}
var last_cell := Vector2i(-9999, -9999)
var last_overview := false
var scenes: Dictionary = {}
# Trunk offsets (x,z) per cluster asset for colliders; filled from the
# tech sheets, with a deterministic fallback pattern.
const TRUNKS := {
	"cluster_arvores": [Vector2(-2.4, 1.8), Vector2(0.4, 2.6), Vector2(2.6, 1.2), Vector2(-1.6, -1.4), Vector2(1.8, -2.2), Vector2(-0.2, -0.2), Vector2(3.0, -0.6)],
	"cluster_pinheiral": [Vector2(-3.4, 2.8), Vector2(-0.6, 3.6), Vector2(2.8, 3.0), Vector2(-3.8, -0.6), Vector2(0.2, 0.4), Vector2(3.6, -0.8), Vector2(-2.2, -3.2), Vector2(1.2, -3.4), Vector2(4.0, -3.6)],
	"cluster_borda": [Vector2(-1.9, 1.4), Vector2(0.6, 2.0), Vector2(2.2, 0.8), Vector2(-1.2, -1.6), Vector2(1.8, -1.8)],
	"cluster_12x12": [Vector2(-4.4, 3.8), Vector2(-1.4, 4.4), Vector2(1.8, 4.0), Vector2(4.6, 3.2), Vector2(-4.8, 0.4), Vector2(-1.8, 0.8), Vector2(1.4, 0.2), Vector2(4.4, -0.6), Vector2(-3.6, -3.0), Vector2(-0.6, -3.6), Vector2(2.4, -3.2), Vector2(4.8, -3.8), Vector2(0.4, -0.8)],
}

func setup(ground: Node3D, tree_system: Node3D, seed_number: int, occupied: Callable = Callable()) -> void:
	terrain = ground
	forest = tree_system
	seed_value = seed_number
	occupied_ground = occupied
	placements.clear()
	var dense: bool = ForestDensity.DENSE_FOREST_ENABLED
	var step := 12.0 if dense else GRID_STEP
	var id := 0
	var gx := step * .5
	while gx < 1024.0:
		var gz := step * .5
		while gz < 1024.0:
			var x: float = gx + (terrain.rand_at(int(gx), int(gz), seed_value+801)-.5) * step * .7
			var z: float = gz + (terrain.rand_at(int(gx), int(gz), seed_value+802)-.5) * step * .7
			_try_place(x, z, id, dense)
			id += 1
			gz += step
		gx += step

func _try_place(x: float, z: float, id: int, dense: bool) -> void:
	if x < 8 or z < 8 or x > 1016 or z > 1016: return
	var p := Vector2(x, z)
	if p.distance_to(terrain.VILLAGE) < 27.0: return
	if terrain.village_path(x, z) > .05: return
	if terrain.signed_depth(x, z) > -0.6: return
	var biome: String = terrain.biome(x, z)
	var cover: float = terrain.ground_cover(x, z)
	if biome not in ["forest", "mountain"] and cover < .5: return
	var accept := .8 if dense else .55
	if biome != "forest": accept *= .6
	if terrain.rand_at(id, 7, seed_value+803) > accept: return
	# Slope limit: clusters sit on gentle ground.
	var h: float = terrain.height(x, z)
	var gx: float = terrain.height(x+3, z) - terrain.height(x-3, z)
	var gz: float = terrain.height(x, z+3) - terrain.height(x, z-3)
	if Vector2(gx, gz).length() > 3.4: return
	if forest != null and forest.occupies_plant_spot(p, 3.2): return
	if occupied_ground.is_valid() and occupied_ground.call(p, 3.4): return
	var roll: float = terrain.rand_at(id, 11, seed_value+804)
	var asset := "cluster_arvores"
	if biome == "mountain" or h > 78.0:
		asset = "cluster_pinheiral"
	elif cover > .62 and roll < .3:
		asset = "cluster_12x12"
	elif cover < .5 or terrain.signed_depth(x, z) > -6.0:
		asset = "cluster_borda"
	if _scene(asset) == null:
		asset = "cluster_arvores"
		if _scene(asset) == null: return
	placements.append({
		"pos": p, "asset": asset, "id": id,
		"yaw": terrain.rand_at(id, 13, seed_value+805) * TAU,
		"scale": lerpf(.85, 1.25, terrain.rand_at(id, 17, seed_value+806)),
	})

func _scene(asset: String, lod: int = 0) -> PackedScene:
	var suffix := "" if lod == 0 else ("_lod1" if lod == 1 else "_impostor")
	var path := KITDIR + asset + "/" + asset + suffix + ".glb"
	if scenes.has(path): return scenes[path]
	var scene: PackedScene = load(path) if ResourceLoader.exists(path) else null
	scenes[path] = scene
	return scene

func refresh(center: Vector3, overview: bool) -> void:
	var cell := Vector2i(floori(center.x/16), floori(center.z/16))
	if cell == last_cell and overview == last_overview: return
	last_cell = cell
	last_overview = overview
	var view_radius := 420.0 if overview else 115.0
	var point := Vector2(center.x, center.z)
	for id in shown.keys():
		var pl: Dictionary = placements[id]
		var d := point.distance_to(pl.pos)
		var want := -1
		if d < view_radius: want = 0 if d < 45.0 else (1 if d < 115.0 else 2)
		if want < 0 or int((shown[id] as Node).get_meta("lod", -1)) != want:
			(shown[id] as Node).queue_free()
			shown.erase(id)
	for i in placements.size():
		if shown.has(i): continue
		var pl: Dictionary = placements[i]
		var d := point.distance_to(pl.pos)
		if d >= view_radius: continue
		var lod := 0 if d < 45.0 else (1 if d < 115.0 else 2)
		shown[i] = _build(pl, lod)

func _build(pl: Dictionary, lod: int) -> Node3D:
	var scene := _scene(pl.asset, lod)
	if scene == null: scene = _scene(pl.asset, 0)
	var body := StaticBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 0
	add_child(body)
	var p: Vector2 = pl.pos
	body.position = Vector3(p.x, terrain.height(p.x, p.y) - .05, p.y)
	body.rotation.y = pl.yaw
	body.scale = Vector3.ONE * float(pl.scale)
	body.set_meta("lod", lod)
	var visual := scene.instantiate() as Node3D
	body.add_child(visual)
	AnimeMateriais.apply(visual)
	# Canopy fade materials (per-instance duplicates, updated near player).
	var mats: Array = []
	for mi_v in visual.find_children("*", "MeshInstance3D", true, false):
		var mi := mi_v as MeshInstance3D
		if mi.name.to_lower().contains("folha") or mi.name.to_lower().contains("copa"):
			for s in mi.mesh.get_surface_count():
				var mat := mi.get_surface_override_material(s)
				if mat is ShaderMaterial:
					var dup := (mat as ShaderMaterial).duplicate() as ShaderMaterial
					mi.set_surface_override_material(s, dup)
					mats.append(dup)
	body.set_meta("canopy_mats", mats)
	if lod > 0:
		for mi_v in visual.find_children("*", "MeshInstance3D", true, false):
			(mi_v as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if lod < 2:
		# Trunk colliders: forest stays traversable between trunks.
		body.collision_layer = Geo.STRUCTURE_LAYER
		var trunks: Array = TRUNKS.get(pl.asset, [Vector2.ZERO])
		for off_v in trunks:
			var off: Vector2 = off_v
			var shape := CylinderShape3D.new()
			shape.radius = .30
			shape.height = 3.2
			var collision := CollisionShape3D.new()
			collision.shape = shape
			collision.position = Vector3(off.x, 1.6, off.y)
			body.add_child(collision)
	return body

func update_fade(player_pos: Vector3) -> void:
	for id in shown:
		var body: Node3D = shown[id]
		if not body.has_meta("canopy_mats"): continue
		var pl: Dictionary = placements[id]
		var near := Vector2(player_pos.x-pl.pos.x, player_pos.z-pl.pos.y).length() < 13.0
		for mat_v in body.get_meta("canopy_mats"):
			var mat := mat_v as ShaderMaterial
			if near:
				mat.set_shader_parameter("fade_center", Vector2(player_pos.x, player_pos.z))
				mat.set_shader_parameter("fade_radius", 6.0)
				mat.set_shader_parameter("fade_min_y", player_pos.y + 1.1)
			elif mat.get_shader_parameter("fade_radius") != null and float(mat.get_shader_parameter("fade_radius")) > 0.0:
				mat.set_shader_parameter("fade_radius", 0.0)

func invalidate() -> void:
	last_cell = Vector2i(-9999, -9999)
