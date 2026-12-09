extends Node3D

const WeatherCycle = preload("res://scripts/weather_cycle.gd")
const Geo = preload("res://scripts/geometry.gd")
const Illustrated = preload("res://scripts/illustrated_vegetation.gd")
const CELL_SIZE := 7
const FRUITS = {
	"Morango silvestre": [0, 5, Color("#dc3144")],
	"Amora": [1, 7, Color("#593595")],
	"Araçá": [2, 9, Color("#efad43")],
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

func setup(ground: Node3D, village: Vector3, seed_number: int, houses: Array) -> void:
	terrain = ground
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
			cells[key].queue_free()
			cells.erase(key)
	for x in range(cell.x-radius,cell.x+radius+1):
		for z in range(cell.y-radius,cell.y+radius+1):
			var key := Vector2i(x,z)
			if cells.has(key): continue
			var p := Vector2(x+.2+sample(key,701)*.6,z+.2+sample(key,702)*.6)*CELL_SIZE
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
		node.position.y = terrain.height(p.x,p.z)
		node.visible = terrain.depth(p.x,p.z) <= .10

func sample(key: Vector2i,salt: int) -> float:
	return terrain.rand_at(key.x,key.y,world_seed+salt)

func choose_kind(p: Vector2, roll: float) -> String:
	var biome: String = terrain.biome(p.x,p.y)
	match biome:
		"shore":
			return "Junco" if roll>.18 else "Pedra"
		"mountain":
			return "Capim-dourado" if roll>.53 else "Pedra"
		"forest":
			if roll>.84: return "Amora"
			if roll>.67: return "Araçá"
			return "Samambaia" if roll>.17 else "Pedra"
	if roll>.89: return "Morango silvestre"
	if roll>.72: return "Flor silvestre"
	return "Erva" if roll>.22 else "Pedra"

func plant(key: Vector2i,p: Vector2,kind: String) -> void:
	var root := Node3D.new()
	add_child(root)
	root.position = Vector3(p.x,terrain.height(p.x,p.y),p.y)
	root.rotation.y = sample(key,704)*TAU
	root.set_meta("kind",kind)
	cells[key] = root
	var height := 0.65 + sample(key,705)*.45
	if kind=="Pedra":
		Geo.ball(root,Vector3(0,.18,0),height*.34,Color("#89867b"),5).scale = Vector3(1.45,.69,.98)
	elif FRUITS.has(kind):
		var low := kind=="Morango silvestre"
		var clump := .19 if low else .35
		var variation := 1+mini(6,floori(sample(key,706)*7.0))
		var name := "bush_%02d" % variation
		if not Illustrated.ground(root,name,.73 if low else 1.29,1.1,Color.WHITE,true):
			for i in range(3):
				var side := Vector3(cos(i*TAU/3.0),0,sin(i*TAU/3.0))
				var pos := side*.22 + Vector3.UP*(.23 if low else .52)
				Geo.ball(root,pos,clump,Color("#336348"),6).scale = Vector3(1.03,.80,1.12)
		var fruit := Node3D.new()
		fruit.name = "Fruit"
		root.add_child(fruit)
		var definition: Array = FRUITS[kind]
		for i in range(5):
			var angle := i * TAU / 5.0
			var side := Vector3(cos(angle),0,sin(angle))
			Geo.ball(fruit,side*(.31 if low else .43)+Vector3.UP*(.37 if low else .69),
				.085 if low else .12,definition[2],7)
	elif kind in ["Erva","Samambaia"]:
		var variation := 1+mini(6,floori(sample(key,707)*7.0))
		var name := "herb_%02d" % variation
		if not Illustrated.ground(root,name,height,.94,Color.WHITE,false):
			add_stems(root,kind,height)
	else:
		add_stems(root,kind,height)
	sync_harvestable(key,root)

func update_motion(position: Vector3, field: Vector2, world_time: float) -> void:
	Illustrated.update_motion(position,field,world_time)

func add_stems(root: Node3D,kind: String,height: float) -> void:
	if not plant_meshes.has(kind):
		plant_meshes[kind] = make_stems(kind)
	var mesh := MeshInstance3D.new()
	mesh.mesh = plant_meshes[kind]
	mesh.scale.y = height
	root.add_child(mesh)

func make_stems(kind: String) -> ArrayMesh:
	var fern := kind=="Samambaia"
	var reed := kind=="Junco"
	var flower := kind=="Flor silvestre"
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
			var head := Color("#644534") if reed else (Color("#e7a7d1") if flower else Color("#d7b85e"))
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
		root.get_child(0).visible = ready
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
	return kind
