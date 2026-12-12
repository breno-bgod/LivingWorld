extends Node3D

const WeatherCycle = preload("res://scripts/weather_cycle.gd")
const Geo = preload("res://scripts/geometry.gd")
const CrownShader = preload("res://shaders/tree_crown.gdshader")
const SurfaceSupport = preload("res://scripts/surface_support.gd")
const CELL_SIZE := 7
const FRUITS = {
	"Morango silvestre": [0, 5, Color("#dc3144")],
	"Amora": [1, 7, Color("#593595")],
	"Araçá": [2, 9, Color("#efad43")],
	"Maçã": [2, 8, Color("#b84939")],
}

var terrain
var world_seed: int
var day := 0
var radius := 6
var cells: Dictionary = {}
var depleted_until: Dictionary = {}
var last_cell := Vector2i(-1000,-1000)
var garden: Dictionary = {}
var plant_meshes: Dictionary = {}
var bush_meshes: Dictionary = {}
var bush_materials: Dictionary = {}
var occupied_ground: Callable

func setup(ground: Node3D, village: Vector3, seed_number: int, houses: Array, occupied: Callable = Callable()) -> void:
	terrain = ground
	occupied_ground = occupied
	world_seed = seed_number
	# Forage close to the village as well as in the wild. Pick dry spots off the paths.
	var names := FRUITS.keys()
	var cursor := 0
	for i in range(32):
		if cursor >= names.size() * 3: break
		var angle := i * TAU / 32.0
		var q := Vector2(village.x,village.z) + Vector2.from_angle(angle) * (6.2 if i % 2 == 0 else 12.8)
		if terrain.depth(q.x,q.y) > 0.05 or terrain.village_path(q.x,q.y) > 0.20: continue
		if houses.any(func(house): return q.distance_squared_to(Vector2(house.position.x,house.position.z)) < 14.0):
			continue
		garden[Vector2i(i, -10000)] = {"point":q, "kind":names[cursor % names.size()]}
		cursor += 1
	plant_village_borders(village, houses)

func plant_village_borders(village: Vector3, houses: Array) -> void:
	# A handful of contrasting drifts along the path leave the village axis open.
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed + 418
	var center := Vector2(village.x, village.z)
	var offsets := [Vector2(-4.7,-2.1), Vector2(4.6,-2.9), Vector2(-4.0,3.7),
		Vector2(4.4,3.6), Vector2(-5.5,7.6), Vector2(5.75,-7.0)]
	for patch in offsets.size():
		for i in 25:
			var drift := Vector2.from_angle(rng.randf_range(0, TAU)) * sqrt(rng.randf())
			var q: Vector2 = center + offsets[patch] + drift * Vector2(1.48, .85)
			if terrain.depth(q.x,q.y) > .05 or terrain.village_path(q.x,q.y) > .15:
				continue
			if houses.any(func(house): return q.distance_squared_to(Vector2(house.position.x, house.position.z)) < 11.0):
				continue
			var variety: String = ["Flor creme", "Flor rosada", "Flor lilás"][patch % 3]
			garden[Vector2i(patch * 25 + i, -10001)] = {"point": q, "kind": variety}

func set_radius(rings: int) -> void:
	if radius != rings:
		radius = rings
		invalidate()

func invalidate() -> void:
	last_cell = Vector2i(-1000,-1000)

func daily(new_day: int) -> void:
	day = new_day
	for key in depleted_until.keys():
		if depleted_until[key] <= day:
			depleted_until.erase(key)
	for key in cells:
		sync_harvestable(key,cells[key])

func refresh(position: Vector3) -> void:
	var cell := Vector2i(floori(position.x/CELL_SIZE),floori(position.z/CELL_SIZE))
	if cell == last_cell: return
	last_cell = cell
	for key in cells.keys():
		var keep: bool
		if garden.has(key):
			keep = Vector2(position.x,position.z).distance_to(garden[key].point) < (radius+1)*CELL_SIZE
		else:
			keep = absi(key.x-cell.x) <= radius and absi(key.y-cell.y) <= radius
		if not keep:
			cells[key].hide()
			Geo.disable_solids(cells[key])
			cells[key].queue_free()
			cells.erase(key)
	for x in range(cell.x-radius,cell.x+radius+1):
		for z in range(cell.y-radius,cell.y+radius+1):
			var key := Vector2i(x,z)
			if cells.has(key): continue
			var p := scatter_point(key)
			if p.x<2 or p.y<2 or p.x>1022 or p.y>1022: continue
			if terrain.depth(p.x,p.y)>.08 or terrain.village_path(p.x,p.y)>.23: continue
			plant(key,p,choose_kind(p,sample(key,703)))
	for key in garden:
		if cells.has(key): continue
		var p: Vector2 = garden[key].point
		if Vector2(position.x,position.z).distance_to(p)<(radius+1)*CELL_SIZE:
			plant(key,p,garden[key].kind)
	for key in cells:
		var node: Node3D = cells[key]
		var p := node.position
		place_on_ground(node, Vector2(p.x,p.z))
		node.visible = terrain.depth(p.x,p.z) <= .10
		if node.has_node("RockCollision"):
			sync_harvestable(key, node)

func scatter_point(key: Vector2i) -> Vector2:
	return (Vector2(key) + Vector2(.2 + sample(key, 701) * .6, .2 + sample(key, 702) * .6)) * CELL_SIZE

func blocks_unloaded_rock(previous: Vector2, next: Vector2, padding: float) -> bool:
	var key := Vector2i((next / CELL_SIZE).floor())
	if cells.has(key) or day < int(depleted_until.get(key, 0)):
		return false
	var at := scatter_point(key)
	var radius := (.65 + sample(key, 705) * .45) * .34 * 1.45 + padding
	if next.distance_squared_to(at) >= radius * radius or next.distance_squared_to(at) >= previous.distance_squared_to(at):
		return false
	if at.x < 2.0 or at.y < 2.0 or at.x > 1022.0 or at.y > 1022.0:
		return false
	return (terrain.depth(at.x, at.y) <= .08 and terrain.village_path(at.x, at.y) <= .23
		and choose_kind(at, sample(key, 703)) == "Pedra"
		and (not occupied_ground.is_valid() or not occupied_ground.call(at, .43)))

func sample(key: Vector2i,salt: int) -> float:
	return terrain.rand_at(key.x,key.y,world_seed+salt)

func choose_kind(p: Vector2, roll: float) -> String:
	var biome: String = terrain.biome(p.x,p.y)
	if biome in ["forest", "field", "shore"] and roll < .15:
		return "Graveto"
	match biome:
		"shore":
			# Fase 11: a margem entrega Sal (recurso da costa).
			if roll>.82: return "Sal"
			return "Junco" if roll>.18 else "Pedra"
		"mountain":
			return "Capim-dourado" if roll>.53 else "Pedra"
		"forest":
			if roll>.95: return "Maçã"
			if roll>.84: return "Amora"
			if roll>.67: return "Araçá"
			return "Samambaia" if roll>.17 else "Pedra"
	if roll>.89: return "Morango silvestre"
	if roll>.72: return "Flor silvestre"
	return "Erva" if roll>.22 else "Pedra"

func plant(key: Vector2i,p: Vector2,kind: String) -> void:
	var clearance := .54 if FRUITS.has(kind) else (.43 if kind == "Pedra" else .12)
	if occupied_ground.is_valid() and occupied_ground.call(p, clearance):
		return
	var root := Node3D.new()
	add_child(root)
	root.position = Vector3(p.x,terrain.height(p.x,p.y),p.y)
	root.set_meta("ground_heading", sample(key,704)*TAU)
	root.set_meta("kind",kind)
	cells[key] = root
	var height := 0.65 + sample(key,705)*.45
	if kind=="Pedra":
		var radius := height * .34
		root.set_meta("support_footprint", Vector2(radius * 1.30, radius * .84))
		var rock := Geo.ball(root, Vector3(0, radius * .69 + .01, 0), radius, Color("#89867b"), 5)
		rock.scale = Vector3(1.45, .69, .98)
		rock.name = "Rock"
		Geo.pixel_surface(rock, Color("#89867b"))
		var hull := rock.mesh.create_convex_shape(true)
		var points := hull.points
		for i in points.size():
			points[i] = rock.transform * points[i]
		hull.points = points
		var solid := Geo.solid_shape(root, hull)
		solid.name = "RockCollision"
	elif kind == "Graveto":
		Geo.limb(root, Vector3(-.21,.06,-.12), Vector3(.23,.12,.12), .039, .025, Color("#886044"))
		Geo.limb(root, Vector3(.03,.09,0), Vector3(.19,.15,-.18), .026, .014, Color("#a27a52"))
	elif FRUITS.has(kind):
		var low := kind=="Morango silvestre"
		root.set_meta("support_footprint", Vector2(.40,.34) if low else Vector2(.55,.43))
		var variety := mini(6, floori(sample(key,706)*7.0))
		if kind == "Maçã":
			Geo.limb(root, Vector3.ZERO, Vector3(.04, 1.2, 0), .095, .053, Color("#6d4c33"))
			for shift in [Vector3(-.28,1.21,0), Vector3(.24,1.24,.1), Vector3(0,1.54,-.07)]:
				Geo.foliage(root, shift, .46, Color("#648a51"))
			Geo.box_collider(root, Vector3.UP*.52, Vector3(.20,1.0,.20))
		else:
			add_bush(root, variety, low)
		var fruit := Node3D.new()
		fruit.name = "Fruit"
		root.add_child(fruit)
		var definition: Array = FRUITS[kind]
		for i in range(5):
			var angle := i * TAU / 5.0
			var side := Vector3(cos(angle),0,sin(angle))
			var fruit_height := 1.18 if kind == "Maçã" else (.37 if low else .69)
			Geo.ball(fruit,side*(.31 if low else .43)+Vector3.UP*fruit_height,
				.085 if low else .12,definition[2],7)
	else:
		add_stems(root,kind,height)
	place_on_ground(root, p)
	sync_harvestable(key,root)

func update_motion(_position: Vector3, field: Vector2, world_time: float) -> void:
	for material: ShaderMaterial in bush_materials.values():
		material.set_shader_parameter("plant_wind", field)
		material.set_shader_parameter("plant_clock", world_time)

func place_on_ground(root: Node3D, point: Vector2) -> void:
	var half: Vector2 = root.get_meta("support_footprint", Vector2(.11,.11))
	var heading: float = root.get_meta("ground_heading")
	root.transform = SurfaceSupport.ground_pose(terrain, point, half, heading)


func add_bush(root: Node3D, variety: int, low: bool) -> void:
	if not bush_meshes.has(variety):
		bush_meshes[variety] = make_bush(variety)
	var bush := MeshInstance3D.new()
	bush.name = "Bush"
	bush.mesh = bush_meshes[variety] as Mesh
	bush.scale = Vector3(.82,.76,.82) if low else Vector3(1.15,1.06,1.0)
	if not bush_materials.has(variety):
		var material := ShaderMaterial.new()
		material.shader = CrownShader
		material.set_shader_parameter("leaf_color", Color("#517442").lerp(Color("#386957"), float(variety) / 6.0))
		material.set_shader_parameter("small_plant", true)
		bush_materials[variety] = material
	bush.material_override = bush_materials[variety]
	bush.set_layer_mask_value(2, true)
	root.add_child(bush)

func make_bush(variety: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 39079 + variety * 113
	var shape := SphereMesh.new()
	shape.radius = 1.0
	shape.height = 2.0
	shape.radial_segments = 10
	shape.rings = 5
	var data := shape.surface_get_arrays(0)
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for lobe in range(7):
		var direction := Vector2.from_angle(float(lobe) * TAU / 6.0 + rng.randf_range(-.24,.24))
		var width := rng.randf_range(.25,.34)
		var center := Vector3(direction.x * .33, rng.randf_range(.30,.43), direction.y * .30)
		if lobe == 6:
			center = Vector3(0,.48,0)
			width = .35
		var axes := Vector3(width, rng.randf_range(.29,.39), width * rng.randf_range(.85,1.12))
		for index in indices:
			var unit := vertices[index]
			var irregularity := 1.0 + sin(unit.x * 8.0 + unit.y * 4.0 + lobe) * cos(unit.z * 6.0 + variety) * .095
			var point := center + unit * axes * irregularity
			point.y = maxf(.015, point.y)
			mesh.set_normal((unit / axes).normalized())
			mesh.add_vertex(point)
	return mesh.commit()

func add_stems(root: Node3D,kind: String,height: float) -> void:
	if not plant_meshes.has(kind):
		plant_meshes[kind] = make_stems(kind)
	var mesh := MeshInstance3D.new()
	mesh.mesh = plant_meshes[kind]
	mesh.scale.y = height * (.67 if kind in ["Flor creme", "Flor rosada", "Flor lilás"] else 1.0)
	root.add_child(mesh)

func make_stems(kind: String) -> ArrayMesh:
	var fern := kind=="Samambaia"
	var reed := kind=="Junco"
	var flower := kind.begins_with("Flor ")
	var tinted_tip := reed or flower or kind=="Capim-dourado"
	var tint := Color("#477e49") if fern else (Color("#a89149") if kind=="Capim-dourado" else Color("#638e51"))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(5):
		var angle := i*TAU/5.0
		var side := Vector3(cos(angle),0,sin(angle))
		var tangent := Vector3(-side.z,0,side.x)
		var tip := side*(.47 if fern else .24)+Vector3.UP*(1.22 if reed else .63)
		blade(st,Vector3.ZERO,tip*.48,tip,tangent*.056,tint)
		if fern:
			for j in range(1,4):
				var center := tip*float(j)/4.0
				for sign_value in [-1.0,1.0]:
					var spread: Vector3 = tangent*sign_value*(.25-float(j)*.048)
					blade(st,center,center+spread*.48,center+spread+side*.078,Vector3.UP*.025,tint.lightened(.10))
		elif tinted_tip:
			var head := Color("#644534") if reed else Color("#d7b85e")
			if flower:
				var petals := {"Flor creme": Color("#ebe1b4"), "Flor rosada": Color("#ce91a5"), "Flor lilás": Color("#9f9cca")}
				head = petals.get(kind, Color("#d9a4c2"))
			var bottom := tip - Vector3.UP * .11
			var top := tip + Vector3.UP * (.16 if reed else .045)
			blade(st,bottom,tip,top,tangent*.074,head)
			blade(st,bottom,tip,top,side*.074,head.lightened(.08))
	st.generate_normals()
	var material := StandardMaterial3D.new()
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	material.roughness = .93
	st.set_material(material)
	return st.commit()

func blade(st: SurfaceTool,base: Vector3,mid: Vector3,tip: Vector3,width: Vector3,tint: Color) -> void:
	st.set_color(tint)
	for p in [base,mid-width,mid+width,mid-width,tip,mid+width]:
		st.add_vertex(p)

func sync_harvestable(key: Vector2i, root: Node3D) -> void:
	var kind: String = root.get_meta("kind")
	var ready := day >= int(depleted_until.get(key,0))
	if FRUITS.has(kind):
		ready = ready and WeatherCycle.season(day) == FRUITS[kind][0]
		root.get_node("Fruit").visible = ready
	elif kind=="Pedra":
		root.get_node("Rock").visible = ready
		root.get_node("RockCollision").set_deferred("collision_layer", Geo.STRUCTURE_LAYER if root.visible and ready else 0)
	if kind == "Graveto":
		for piece in root.get_children():
			piece.visible = ready
	root.set_meta("ready",ready)

func nearby(position: Vector3, ready_only: bool = true) -> Dictionary:
	var target := {}
	var distance := 2.8
	for key in cells:
		var root: Node3D = cells[key]
		var gap := position.distance_to(root.position)
		if root.visible and gap < distance and (root.get_meta("ready") or not ready_only):
			distance=gap
			target={"key":key,"point":root.position,"kind":root.get_meta("kind")}
	return target

func collect(target: Dictionary) -> String:
	var key: Vector2i = target.key
	var root: Node3D = cells.get(key)
	if not is_instance_valid(root) or not root.visible or not root.get_meta("ready"): return ""
	var kind: String = target.kind
	var days: int = FRUITS[kind][1] if FRUITS.has(kind) else (360 if kind=="Pedra" else 3)
	depleted_until[key] = day + days
	sync_harvestable(key,root)
	return "Madeira" if kind == "Graveto" else kind
