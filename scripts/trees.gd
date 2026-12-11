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
		Wood.grounded_log(body, terrain, log_point(t), h * .86, r, t.direction, bark, exclude)
		return body

	var c: Color = [Color("#4a7047"), Color("#66824a"), Color("#3b6955")][t.species]
	if season == 2 and t.species != 2:
		c = Color(.72, .43, .18)
	c = c.lerp(Color(.53,.45,.24), 1.0 - t.health / 100.0)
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
		# A vertical trunk extends into the slope below its visible root collar.
		var low := base
		for axis in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var edge: Vector2 = point + axis * r
			low = minf(low, terrain.height(edge.x, edge.y))
		var root := Geo.limb(body, Vector3.UP * (low - base - .03), Vector3.UP * minf(.24, h * .16),
			r, r * .88, bark)
		root.material_override = bark_material(bark)
	if t.state == "dead":
		add_branch_remnants(body, t, h)
	return body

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
	# Only unfinished falls are scheduled, including already-started remote work.
	for id in falling_ids.keys():
		var t: Dictionary=records[id]
		if t.state!="falling":
			falling_ids.erase(id)
			continue
		last_falling_steps+=1
		t.angle=minf(PI/2,t.angle+dt*(.18+t.angle*.65))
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
	tree.state = "processed"
	tree.death = day
	remove_visual(tree.id)
	last_cell = Vector2i(-999,-999)
	return 10


var canopy_wind_elapsed: float=0.0
const CANOPY_WIND_INTERVAL: float=1.0/30.0
func apply_wind(dt: float, field: Vector2) -> void:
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
