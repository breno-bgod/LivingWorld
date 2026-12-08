extends Node3D
const Geo = preload("res://scripts/geometry.gd")
var terrain
var records: Array = []
var shown: Dictionary = {}
var rng = RandomNumberGenerator.new()
var harvested = 0
var radius = 65.0
var prop_radius=6
var season = 0
var seed_value = 7241
var last_cell = Vector2i(-999,-999)
var last_season = -1
var day = 0
var props: Node3D
var prop_cells: Dictionary = {}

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
	props = Node3D.new()
	add_child(props)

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
		Geo.limb(stump,Vector3.ZERO,Vector3(0,.52,0),r*1.1,r,Color(.43,.31,.20))
		body.set_meta("stump",stump)
	if t.state=="processed": return body
	var bark = Color(.71,.67,.55) if t.species==1 else Color(.40,.28,.18)
	var c = [Color(.29,.48,.22),Color(.48,.63,.28),Color(.19,.38,.26)][t.species]
	if season==2 and t.species!=2: c=Color(.72,.43,.18)
	c=c.lerp(Color(.53,.45,.24),1.-t.health/100.)
	Geo.limb(body,Vector3.ZERO,Vector3(0,h*.86,0),r,r*.25,bark,true)
	for k in range(3 if t.species!=2 else 6):
		if k<t.broken: continue
		var a = t.id*2.39996+k*2.39996
		var y = h*(.50+k*.065)
		var tip = Vector3(cos(a)*h*.18,y+h*.07,sin(a)*h*.18)
		Geo.limb(body,Vector3(0,y-h*.11,0),tip,r*.5,r*.18,bark,true)
		if t.state!="dead" and (season!=3 or t.species==2):
			Geo.foliage(body,tip+Vector3(0,h*.07,0),h*.19,c)
	if t.state in ["fallen","falling"]: apply_fall(t,body)
	return body

func remove_visual(id: int) -> void:
	if shown.has(id):
		var n = shown[id]
		n.hide()
		n.set_deferred("collision_layer",0)
		if n.has_meta("stump"): n.get_meta("stump").queue_free()
		n.queue_free()
		shown.erase(id)

func set_detail_range(tree_range: float,prop_range: int) -> void:
	if absf(radius-tree_range)<.5 and prop_radius==prop_range: return
	radius=tree_range
	prop_radius=prop_range
	last_cell=Vector2i(-999,-999)

func update_visible(center: Vector3) -> void:
	var cell = Vector2i(floori(center.x/12),floori(center.z/12))
	if cell==last_cell and season==last_season: return
	if season!=last_season:
		for id in shown.keys(): remove_visual(id)
	last_cell = cell
	last_season = season
	for t in records:
		var near = Vector2(t.x,t.z).distance_to(Vector2(center.x,center.z))<radius
		if near and t.state!="decayed" and not shown.has(t.id): shown[t.id]=build_tree(t)
		elif not near: remove_visual(t.id)
	update_props(center)

func update_props(center: Vector3) -> void:
	var cx = floori(center.x/7)
	var cz = floori(center.z/7)
	for key in prop_cells.keys():
		if absi(key.x-cx)>prop_radius or absi(key.y-cz)>prop_radius:
			prop_cells[key].queue_free()
			prop_cells.erase(key)
	for i in range(cx-prop_radius,cx+prop_radius+1):
		for j in range(cz-prop_radius,cz+prop_radius+1):
			var key = Vector2i(i,j)
			if prop_cells.has(key): continue
			var x = (i+.2+terrain.rand_at(i,j,seed_value+701)*.6)*7
			var z = (j+.2+terrain.rand_at(i,j,seed_value+702)*.6)*7
			if x<2 or z<2 or x>1022 or z>1022 or terrain.depth(x,z)>.08 or terrain.village_path(x,z)>.22: continue
			var root = Node3D.new()
			props.add_child(root)
			root.position = Vector3(x,terrain.height(x,z),z)
			prop_cells[key] = root
			var r = terrain.rand_at(i,j,seed_value+703)
			if r<.27:
				var radius: float = .23 + r * 2.5
				var tint := Color("#81867c").lerp(Color("#a28e74"), r * 3.5)
				var rock = Geo.ball(root,Vector3(0,radius*.33,0),radius,tint,5)
				rock.scale = Vector3(1.35,.62,.90)
				rock.rotation.y = r * 23.0
				if r > .13:
					Geo.ball(root, Vector3(radius,.10,-radius*.25),radius*.37,tint.darkened(.13),5)
				root.set_meta("resource","Pedra")
			elif r<.60:
				for k in range(3):
					Geo.ball(root,Vector3(sin(k*2.4)*.25,.30+float(k)*.07,cos(k*2.4)*.25),.27+r*.3,Color(.30,.49,.19))
				if r>.48:
					for k in range(4): Geo.ball(root,Vector3(sin(k*1.57)*.33,.5,cos(k*1.57)*.33),.07,Color(.85,.22,.12))
					root.set_meta("resource","Fruta")
				else: root.set_meta("resource","Erva")
			else:
				for k in range(4):
					var p = Vector3(sin(k*2.4)*.2,.32+r*.25,cos(k*2.4)*.2)
					Geo.limb(root,Vector3.ZERO,p,.023,.009,Color(.28,.46,.17))
					if r>.75: Geo.ball(root,p,.085,Color(.96,.71,.76))
				root.set_meta("resource","Flor" if r>.75 else "Erva")

func nearest(pos: Vector3, max_distance: float, state: String = "alive") -> Dictionary:
	var best: Dictionary = {}
	var dist = max_distance
	for t in records:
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
	remove_visual(t.id)
	shown[t.id]=build_tree(t)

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
	for t in records:
		if t.state!="falling": continue
		t.angle=minf(PI/2,t.angle+dt*(.18+t.angle*.65))
		if shown.has(t.id): apply_fall(t,shown[t.id])
		if t.angle>=PI/2-.001: t.state="fallen"

func daily(new_day: int, rain: float, temp: float) -> void:
	day=new_day
	season=floori(day/90.0)%4
	var babies: Array = []
	for t in records:
		if t.state=="alive":
			t.age+=1./360.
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
	records.append_array(babies)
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
