extends Node3D
const WeatherCycle = preload("res://scripts/weather_cycle.gd")
const Geo = preload("res://scripts/geometry.gd")
const Illustrated = preload("res://scripts/illustrated_vegetation.gd")
const WoodArt = preload("res://scripts/illustrated_wood.gd")
const WorldScale=preload("res://scripts/world_scale.gd")
const BarkShader=preload("res://shaders/tree_bark.gdshader")
var bark_materials: Dictionary={}
var last_shadow_cell := Vector2i(-999,-999)
var terrain
var records: Array = []
var shown: Dictionary = {}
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
	for i in range(3000):
		if records.size()>=1150: break
		var x = rng.randf()*1024
		var z = rng.randf()*1024
		var b = terrain.biome(x,z)
		if terrain.village_path(x,z) > 0.05 or Vector2(x,z).distance_to(terrain.VILLAGE) < 17.5: continue
		if b=="forest" or (b=="field" and rng.randf()<.14):
			records.append({"id":records.size(),"x":x,"z":z,"age":rng.randf_range(2,65),"species":rng.randi_range(0,2),"health":100.0,"water":terrain.wet(x,z),"state":"alive","direction":Vector2.RIGHT,"angle":0.0,"broken":0,"death":-1})

func tree_height(t: Dictionary) -> float:
	return .45+9.2*(1.-exp(-t.age/17.))

func build_tree(t: Dictionary) -> StaticBody3D:
	var body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	body.position = Vector3(t.x,terrain.height(t.x,t.z)+.05,t.z)
	var h = tree_height(t)
	var r = .16+h*.038
	if t.state in ["falling","fallen","processed"]:
		var stump = Node3D.new()
		add_child(stump)
		stump.position = body.position
		var stump_height := clampf(r*1.15,WorldScale.STUMP_MIN,WorldScale.STUMP_MAX)
		var stump_art := WoodArt.upright(stump,WoodArt.stump_name(int(t.id)),stump.global_position,stump_height,.88)
		if stump_art == null:
			Geo.limb(stump,Vector3.ZERO,Vector3(0,stump_height,0),r*1.1,r,Color(.43,.31,.20))
		var stump_body := StaticBody3D.new()
		stump_body.collision_mask=0
		stump.add_child(stump_body)
		var collider := CollisionShape3D.new()
		var stump_shape := CylinderShape3D.new()
		stump_shape.radius=r*1.06
		stump_shape.height=stump_height
		collider.shape=stump_shape
		stump_body.add_child(collider)
		collider.position.y=stump_height*.5
		if t.state=="processed" or int(t.broken)>0:
			add_branch_remnants(stump,t,h)
		body.set_meta("stump",stump)
	if t.state=="processed": return body
	var bark = Color(.52,.44,.32) if t.species==1 else Color(.32,.23,.15)
	var c = [Color(.29,.48,.22),Color(.48,.63,.28),Color(.19,.38,.26)][t.species]
	if season==2 and t.species!=2: c=Color(.72,.43,.18)
	c=c.lerp(Color(.53,.45,.24),1.-t.health/100.)
	var art_tint := Color(1.0,1.0,1.0)
	if season==2: art_tint = Color(1.0,.77,.48)
	art_tint = art_tint.lerp(Color(.78,.71,.50),1.0-t.health/100.0)
	var trunk := Geo.limb(body,Vector3.ZERO,Vector3(0,h*.80,0),r,r*.25,bark,true)
	trunk.material_override=bark_material(bark)
	var canopy := Node3D.new()
	body.add_child(canopy)
	canopy.position.y = h * .44
	body.set_meta("canopy",canopy)
	var green: bool = t.state not in ["dead","fallen","falling"] and (season!=3 or t.species==2)
	# One coherent painted silhouette instead of five intersecting cards.
	var painted := false
	if green and t.species!=2:
		var crown_center := Vector3(0,h*.31,0)
		painted=Illustrated.crown(canopy,crown_center,h*.61,1.20 if t.species==0 else .91,int(t.id),art_tint.darkened(.10))
		if painted:
			var proxy := Geo.ball(canopy,crown_center,h*.27,c,6)
			proxy.scale=Vector3(1.16,.78,1.06)
			proxy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			proxy.set_meta("bark_shadow_proxy",true)
	for k in range(4 if t.species!=2 else 5):
		if k<t.broken: continue
		var angle: float = t.id*2.39996+k*2.39996
		var y: float = h*(.50+k*.065)
		var reach: float = h * (.15 if painted else (.22 if t.species==0 else .15))
		var tip := Vector3(cos(angle)*reach,y+h*.09,sin(angle)*reach)
		var branch := Geo.limb(body,Vector3(0,y-h*.11,0),tip,r*.49,r*.15,bark,true)
		branch.material_override=bark_material(bark)
		if green and t.species!=2 and not painted:
			var leaf_pos := tip-Vector3.UP*canopy.position.y
			var leaves := Geo.foliage(canopy,leaf_pos,h*.19,c.lightened(k*.042))
			leaves.scale = Vector3(1.28,.70,1.12) if t.species==0 else Vector3(.84,1.30,.86)
	if green:
		if t.species==2:
			for tier in range(3):
				var breadth: float = h * (.29-tier*.061)
				var base := Vector3(0,h*(.15+tier*.14),0)
				var leaves := Geo.limb(canopy,base,base+Vector3.UP*h*.32,breadth,.025,c.lightened(tier*.095))
				leaves.rotation.y = tier * .47
		elif not painted:
			var top := Geo.foliage(canopy,Vector3(0,h*.43,0),h*.23,c.lightened(.07))
			top.scale = Vector3(1.24,.78,1.16) if t.species==0 else Vector3(.82,1.18,.80)
	if t.state in ["fallen","falling"]: apply_fall(t,body)
	if t.state=="fallen":
		var point := log_point(t)
		point.y = maxf(terrain.height(point.x,point.z)+r*.65,body.global_position.y)
		var art := WoodArt.log_card(body,WoodArt.log_name(int(t.id),int(t.species)),point,h*.86,r*2.0,Vector2(t.direction))
		if art != null:
			WoodArt.hide_procedural_meshes(body,art)
	elif t.state=="dead":
		# Retain collision and simulation; tall split-trunk sprite is an optional visual.
		var dead_art := WoodArt.upright(body,"dead_trunk_02",body.global_position,h*.69,.85)
		if dead_art != null:
			WoodArt.hide_procedural_meshes(body,dead_art)
		add_branch_remnants(body,t,h)
	return body

func add_branch_remnants(parent: Node3D,t: Dictionary,h: float) -> void:
	# Decorative remnants use existing tree state, not extra collectible inventory.
	var count := clampi(int(t.broken),1,2)
	for k in range(count):
		var angle := float(t.id)*2.39996+float(k)*2.39996
		var direction := Vector2.from_angle(angle)
		var distance := minf(1.2,h*.19)+float(k)*.35
		var point := Vector3(t.x+direction.x*distance,0,t.z+direction.y*distance)
		point.y=terrain.height(point.x,point.z)+.13
		var name := "branch_dead_%02d" % (posmod(int(t.id)+k,7)+1)
		WoodArt.log_card(parent,name,point,clampf(h*.18,.5,1.6),.16,direction)

func bark_material(color: Color) -> ShaderMaterial:
	if not bark_materials.has(color):
		var mat := ShaderMaterial.new()
		mat.shader=BarkShader
		mat.set_shader_parameter("bark_color",color)
		bark_materials[color]=mat
	return bark_materials[color] as ShaderMaterial

func set_shadow_detail(center: Vector3) -> void:
	var cell := Vector2i(floori(center.x/8.0),floori(center.z/8.0))
	if cell==last_shadow_cell: return
	last_shadow_cell=cell
	for id in shown:
		var body: Node3D=shown[id]
		if not body.has_meta("canopy"): continue
		var crown: Node3D=body.get_meta("canopy")
		var near := Vector2(center.x-body.position.x,center.z-body.position.z).length_squared()<44.0*44.0
		for child in crown.get_children():
			if child is MeshInstance3D and child.get_meta("bark_shadow_proxy",false):
				child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if near else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				child.visible=near

func remove_visual(id: int) -> void:
	if shown.has(id):
		var n = shown[id]
		n.hide()
		n.set_deferred("collision_layer",0)
		if n.has_meta("stump"):
			var stump: Node3D = n.get_meta("stump")
			if is_instance_valid(stump):
				stump.hide()
				for child in stump.get_children():
					if child is StaticBody3D: child.set_deferred("collision_layer",0)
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
	last_shadow_cell=Vector2i(-999,-999)
	var point:=Vector2(center.x,center.z)
	for id in shown.keys():
		var tree: Dictionary=records[id]
		if tree.state=="decayed" or point.distance_squared_to(Vector2(tree.x,tree.z))>=radius*radius: remove_visual(id)
	for id in nearby_ids(point,radius):
		var tree: Dictionary=records[id]
		if tree.state!="decayed" and not shown.has(id) and point.distance_squared_to(Vector2(tree.x,tree.z))<radius*radius:
			shown[id]=build_tree(tree)
	set_shadow_detail(center)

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
	var base = terrain.height(t.x,t.z)+.05
	var lift = 0.0
	for k in range(1,9):
		var p = body.quaternion*Vector3(0,h*k/9.,0)
		lift=maxf(lift,terrain.height(t.x+p.x,t.z+p.z)-base-p.y+.15)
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
				remove_visual(t.id)
				shown[t.id]=build_tree(t)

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
			elif season==0 and t.age>12 and t.health>80 and rng.randf()<.00016 and records.size()+babies.size()<2000:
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
	return 2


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
