extends Node3D
# Regional stocks, not one CPU agent per individual. All counts are simulated
# expected population units; the nearby MultiMesh is only a representative school.
const CELL=16.0
const VISUAL_CAP=64
const SPECIES=["Lambari","Traíra","Sardinha","Robalo"]
var terrain
var seed_value=0
var stocks: Dictionary={}
var rng=RandomNumberGenerator.new()
var visual: MultiMeshInstance3D
var visual_material: ShaderMaterial
var visual_timer=1.0
var habitat_revision=-1
var habitat_refresh_row=-1
var habitat_refresh_revision=-1
var last_day=0
var total_population=0
var total_caught=0
var total_births=0.0
var total_deaths=0.0
var oxygen_index=1.0
var quality_index=1.0
var shore_cache: Dictionary={}
var visual_members: Array[Dictionary]=[]
var last_daily_steps:=0
const SECTOR_SIZE: float=preload("res://scripts/terrain.gd").SECTOR_SIZE

func key_at(x: float,z: float) -> Vector2i:
	return Vector2i(floori(x/CELL),floori(z/CELL))

func center_at(k: Vector2i) -> Vector2:
	return (Vector2(k)+Vector2(.5,.5))*CELL

func habitat(k: Vector2i) -> Dictionary:
	var p=center_at(k)
	var best_depth=0.0
	var point=p
	# Sample center and quarters so narrower rivers are represented.
	for offset in [Vector2.ZERO,Vector2(-4,-4),Vector2(4,-4),Vector2(-4,4),Vector2(4,4)]:
		var q=p+offset
		var depth: float=terrain.depth(q.x,q.y)
		if depth>best_depth:
			best_depth=depth
			point=q
	var f: float=terrain.sample(terrain.factors,point.x,point.y)
	var salinity=1.0-smoothstep(.15,.65,f)
	var capacity=0.0
	if best_depth>.22:
		capacity=lerpf(10.0,34.0,smoothstep(.22,2.0,best_depth))*lerpf(.60,1.0,terrain.wet(point.x,point.y))
	return {"point":point,"depth":best_depth,"salt":salinity,"capacity":capacity}

func setup(t: Node3D,seed_number: int) -> void:
	terrain=t
	seed_value=seed_number
	rng.seed=seed_value+3201
	refresh_habitats(true)
	build_visuals()
	update_totals()

func refresh_habitat_rows(first: int,last: int,initial: bool) -> void:
	for z in range(first,last):
		for x in range(64):
			var k=Vector2i(x,z)
			var h=habitat(k)
			if h.capacity<=0.0 and not stocks.has(k): continue
			if not stocks.has(k):
				var n=PackedFloat32Array([0.0,0.0,0.0,0.0])
				if initial:
					var c: float=h.capacity*(.45+terrain.rand_at(x,z,seed_value+3202)*.35)
					n[0]=c*(1.0-h.salt)*.82
					n[1]=c*(1.0-h.salt)*.18
					n[2]=c*h.salt*.82
					n[3]=c*h.salt*.18
				stocks[k]={"n":n,"point":h.point,"depth":h.depth,"salt":h.salt,"capacity":h.capacity}
			else:
				var rec: Dictionary=stocks[k]
				for prop in ["point","depth","salt","capacity"]: rec[prop]=h[prop]

func refresh_habitats(initial: bool=false) -> void:
	habitat_revision=terrain.water_revision
	shore_cache.clear()
	refresh_habitat_rows(0,64,initial)

func begin_habitat_refresh() -> void:
	if habitat_refresh_row>=0: return
	habitat_refresh_row=0
	habitat_refresh_revision=terrain.water_revision
	shore_cache.clear()

func step_habitat_refresh() -> void:
	if habitat_refresh_row<0: return
	var end=mini(64,habitat_refresh_row+2)
	refresh_habitat_rows(habitat_refresh_row,end,false)
	habitat_refresh_row=end
	if end>=64:
		habitat_revision=habitat_refresh_revision
		habitat_refresh_row=-1
		shore_cache.clear()

func update_totals() -> void:
	var sum=0.0
	for rec in stocks.values():
		for n in rec.n: sum+=n
	total_population=roundi(sum)

func daily(day: int,temp: float,rain: float,turbidity: float,scope: Variant=null) -> void:
	if day<=last_day: return
	last_day=day
	last_daily_steps=0
	# Water quality and dissolved oxygen are gameplay indices (not chemistry).
	quality_index=clampf(1.0-turbidity*.65,0.15,1.0)
	oxygen_index=clampf(1.0-maxf(0.0,temp-24.0)*.025-turbidity*.27+rain*.12,.15,1.0)
	var comfort=clampf(1.0-absf(temp-23.0)/35.0,.35,1.0)*quality_index*oxygen_index
	var migration: Dictionary={}
	var empty: Array[Vector2i]=[]
	var keys: Array=[]
	if scope==null: keys=stocks.keys()
	else:
		var cells_per_sector:=roundi(SECTOR_SIZE/CELL)
		for sector in scope:
			for z in range(sector.y*cells_per_sector,(sector.y+1)*cells_per_sector):
				for x in range(sector.x*cells_per_sector,(sector.x+1)*cells_per_sector):
					var key:=Vector2i(x,z)
					if stocks.has(key): keys.append(key)
	var active_keys: Dictionary={}
	for key in keys: active_keys[key]=true
	for k in keys:
		last_daily_steps+=1
		var rec: Dictionary=stocks[k]
		var n: PackedFloat32Array=rec.n
		var cap: float=rec.capacity
		var salt: float=rec.salt
		for i in range(4):
			var affinity=1.0-salt if i<2 else salt
			var limit=cap*affinity*(.78 if i%2==0 else .22)
			var before=n[i]
			var survival=clampf(.994-(1.0-comfort)*.025-(1.0-affinity)*.04-(.18 if cap<=0.0 else 0.0),0.0,1.0)
			n[i]*=survival
			total_deaths+=before-n[i]
			if limit>.01 and n[i]>0.001:
				var born=maxf(0.0,n[i]*(.095 if i%2==0 else .045)*comfort*(1.0-n[i]/limit))
				n[i]+=born
				total_births+=born
		# Predator/prey balance within freshwater and marine groups.
		for i in [0,2]:
			var prey=n[i]
			var predators=n[i+1]
			var eaten=minf(prey,predators*.018)
			n[i]-=eaten
			n[i+1]+=eaten*.18
			total_deaths+=eaten
			total_births+=eaten*.18
			if prey<.12: n[i+1]*=.985
		# Move a small stock fraction to a compatible neighboring wet habitat.
		for i in range(4):
			if n[i]<.001: continue
			var best_key=k
			var affinity_here=1.0-salt if i<2 else salt
			var best=cap*affinity_here-n[i]*1.8
			for off in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
				var dest=k+off
				if not active_keys.has(dest): continue
				var other: Dictionary=stocks[dest]
				if other.capacity<=0.0: continue
				var affinity=1.0-other.salt if i<2 else other.salt
				if affinity<.15: continue
				var score: float=other.capacity*affinity-other.n[i]*1.8
				if score>best+.2:
					best=score
					best_key=dest
			if best_key!=k:
				var amount=n[i]*(.25 if cap<=0.0 else .06)
				n[i]-=amount
				if not migration.has(best_key): migration[best_key]=PackedFloat32Array([0.0,0.0,0.0,0.0])
				var incoming: PackedFloat32Array=migration[best_key]
				incoming[i]+=amount
				migration[best_key]=incoming
		rec.n=n
		if cap<=0.0 and n[0]+n[1]+n[2]+n[3]<.001: empty.append(k)
	for k in migration:
		var rec: Dictionary=stocks[k]
		var n: PackedFloat32Array=rec.n
		var incoming: PackedFloat32Array=migration[k]
		for i in range(4): n[i]+=incoming[i]
		rec.n=n
	for k in empty:
		if not migration.has(k): stocks.erase(k)
	update_totals()

func stock_at(p: Vector2) -> float:
	var rec: Dictionary=stocks.get(key_at(p.x,p.y),{})
	if rec.is_empty() or terrain.depth(p.x,p.y)<.22: return 0.0
	var amount=0.0
	for n in rec.n: amount+=n
	return amount

func catch_at(p: Vector2,sustainable: bool=false) -> String:
	if terrain.depth(p.x,p.y)<.22: return ""
	var k=key_at(p.x,p.y)
	if not stocks.has(k): return ""
	var rec: Dictionary=stocks[k]
	var n: PackedFloat32Array=rec.n
	var sum=0.0
	for count in n: sum+=count
	if sustainable and sum<maxf(3.0,rec.capacity*.30): return ""
	var available=0.0
	for count in n: available+=floorf(count)
	if available<1.0 or rng.randf()>clampf(sum/12.0,.08,.95): return ""
	var r=rng.randf()*available
	for i in range(4):
		r-=floorf(n[i])
		if r<0.0 and n[i]>=1.0:
			n[i]-=1.0
			rec.n=n
			total_caught+=1
			update_totals()
			return SPECIES[i]
	return ""

# Bounded search for an accessible dry bank. Cached for NPCs by local region.
func find_bank(origin: Vector3) -> Dictionary:
	var key=key_at(origin.x,origin.z)
	if shore_cache.has(key): return shore_cache[key]
	var best=INF
	var result={}
	for radius in [3.0,6.0,10.0,15.0,22.0,32.0,46.0,65.0]:
		for i in range(24):
			var a=float(i)*TAU/24.0
			var dir=Vector2(cos(a),sin(a))
			var q=Vector2(origin.x,origin.z)+dir*radius
			if q.x<3.0 or q.y<3.0 or q.x>1021.0 or q.y>1021.0: continue
			if terrain.depth(q.x,q.y)>.10: continue
			for off in [dir,-dir,Vector2(-dir.y,dir.x),Vector2(dir.y,-dir.x)]:
				var wet=q+off*3.0
				if stock_at(wet)<3.0: continue
				var score=radius
				if score<best:
					best=score
					result={"bank":Vector3(q.x,terrain.height(q.x,q.y),q.y),"water":wet}
		if not result.is_empty(): break
	shore_cache[key]=result
	return result

func build_visuals() -> void:
	# Low-poly fish mesh with body, tail and fins, all generated in code.
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var head=Vector3(0,0,.30)
	var tail=Vector3(0,0,-.24)
	var ring=[Vector3(.095,0,.02),Vector3(0,.105,.02),Vector3(-.095,0,.02),Vector3(0,-.075,.02)]
	for i in range(4):
		for p in [head,ring[i],ring[(i+1)%4],tail,ring[(i+1)%4],ring[i]]:
			st.set_uv(Vector2(0.0,clampf((-p.z+.03)/.54,0.0,1.0)))
			st.add_vertex(p)
	for p in [tail,Vector3(0,.14,-.48),Vector3(0,-.14,-.48),Vector3(0,.07,.05),Vector3(0,.20,-.11),Vector3(0,.03,-.18)]:
		st.set_uv(Vector2(0.0,clampf((-p.z+.03)/.54,0.0,1.0)))
		st.add_vertex(p)
	st.generate_normals()
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=st.commit()
	mm.instance_count=VISUAL_CAP
	mm.visible_instance_count=0
	visual=MultiMeshInstance3D.new()
	visual.multimesh=mm
	visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual_material=ShaderMaterial.new()
	visual_material.shader=preload("res://shaders/fish_school.gdshader")
	visual.material_override=visual_material
	visual.extra_cull_margin=1.0
	add_child(visual)

func render_near(observer: Vector3,dt: float,t: float,enabled: bool,overview: bool,view_range: float=65.0) -> void:
	visual.visible=enabled and not overview
	if not visual.visible: return
	visual_material.set_shader_parameter("world_time",fmod(t,8192.0))
	visual_timer+=dt
	if visual_timer<.12: return
	visual_timer=0.0
	var mm=visual.multimesh
	var center_key=key_at(observer.x,observer.z)
	var budget=clampi(roundi(float(VISUAL_CAP)*view_range/65.0),24,VISUAL_CAP)
	var count=0
	for x in range(center_key.x-2,center_key.x+3):
		for z in range(center_key.y-2,center_key.y+3):
			var k=Vector2i(x,z)
			if not stocks.has(k): continue
			var rec: Dictionary=stocks[k]
			var base: Vector2=rec.point
			if base.distance_to(Vector2(observer.x,observer.z))>minf(31.0,view_range*.65): continue
			for species in range(4):
				var num=mini(4,floori(rec.n[species]/2.0))
				for i in range(num):
					if count>=budget: break
					var phase=terrain.rand_at(x*17+i,z*13+species,seed_value+3210)*TAU
					var a=phase+t*(.18+species*.025)
					var radius=1.0+float(i)*.55
					var q=base+Vector2(cos(a),sin(a))*radius
					var depth: float=terrain.depth(q.x,q.y)
					if depth<.35: continue
					var y: float=maxf(terrain.height(q.x,q.y)+.18,terrain.water_level(q.x,q.y)-.22-float(i%2)*.16)
					var direction=Vector2(-sin(a),cos(a))
					var size=.75 if species%2==0 else 1.2
					mm.set_instance_transform(count,Transform3D(Basis(Vector3.UP,atan2(direction.x,direction.y)).scaled(Vector3.ONE*size),Vector3(q.x,y,q.y)))
					mm.set_instance_color(count,[Color(.54,.65,.43),Color(.28,.43,.24),Color(.51,.70,.75),Color(.40,.55,.61)][species])
					count+=1
	mm.visible_instance_count=count
