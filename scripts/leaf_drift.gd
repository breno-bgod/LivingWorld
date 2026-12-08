extends Node3D
const CelStyle=preload("res://scripts/cel_style.gd")
# Local falling-leaf effect inspired by the supplied particle motion shader.
# One MultiMesh, fixed simulation budget, no GPU particle shader or textures.
const CAPACITY: int=144
const STEP: float=1.0/30.0
var terrain
var forest
var rng=RandomNumberGenerator.new()
var batch: MultiMeshInstance3D
var particles: Array[Dictionary]=[]
var sources: Array[Dictionary]=[]
var source_clock: float=1.0
var elapsed: float=0.0
var spawn_credit: float=0.0
var visible_count: int=0

func setup(t: Node3D,f: Node3D,seed_value: int) -> void:
	terrain=t
	forest=f
	rng.seed=seed_value+4801

func create_batch() -> void:
	if is_instance_valid(batch): return
	# Six-triangle folded silhouette plus a shallow central rib.
	# Vertex color adds the vein without any texture or additional material.
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var perimeter: Array[Vector3]=[
		Vector3(0,0,.5),Vector3(.20,0,.22),Vector3(.24,0,-.11),
		Vector3(0,0,-.5),Vector3(-.24,0,-.11),Vector3(-.20,0,.22)]
	var ridge=Vector3(0,.065,0)
	for i in range(perimeter.size()):
		st.set_color(Color(1.0,1.0,.90))
		st.add_vertex(ridge)
		st.set_color(Color(.72,.78,.65))
		st.add_vertex(perimeter[i])
		st.set_color(Color(.72,.78,.65))
		st.add_vertex(perimeter[(i+1)%perimeter.size()])
	st.generate_normals()
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.mesh=st.commit()
	mm.instance_count=CAPACITY
	mm.visible_instance_count=0
	batch=MultiMeshInstance3D.new()
	batch.multimesh=mm
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.9
	CelStyle.apply_standard(mat)
	batch.material_override=mat
	batch.extra_cull_margin=1.0
	add_child(batch)

func clear_effect() -> void:
	particles.clear()
	sources.clear()
	source_clock=1.0
	elapsed=0.0
	spawn_credit=0.0
	visible_count=0
	if is_instance_valid(batch):
		batch.hide()
		batch.multimesh.visible_instance_count=0

func refresh_sources(observer: Vector3,radius: float,season: int) -> void:
	sources.clear()
	# Only trees already in the local visual set may emit leaves.
	for id in forest.shown.keys():
		if id<0 or id>=forest.records.size(): continue
		var tree: Dictionary=forest.records[id]
		if tree.state!="alive" or tree.age<4.0: continue
		if season==3 and tree.species!=2: continue
		var offset=Vector2(tree.x-observer.x,tree.z-observer.z)
		if offset.length_squared()>radius*radius: continue
		sources.append(tree)

func spawn_leaf(season: int,storm: float) -> void:
	if sources.is_empty(): return
	var tree: Dictionary=sources[rng.randi_range(0,sources.size()-1)]
	# Recheck state in case the tree was cut between source refreshes.
	if tree.state!="alive": return
	var height: float=forest.tree_height(tree)
	var a=rng.randf_range(0.0,TAU)
	var radius=height*rng.randf_range(.07,.22)
	var x: float=clampf(tree.x+cos(a)*radius,1.0,1023.0)
	var z: float=clampf(tree.z+sin(a)*radius,1.0,1023.0)
	var center=Vector3(tree.x,0.0,tree.z)
	var p=Vector3(x,terrain.height(tree.x,tree.z)+height*rng.randf_range(.56,.83),z)
	var tint: Color=[Color(.29,.52,.18),Color(.48,.65,.27),Color(.23,.42,.23)][tree.species]
	if season==2 and tree.species!=2:
		tint=Color(.78,.38,.10).lerp(Color(.89,.67,.19),rng.randf())
	elif season==0:
		tint=tint.lerp(Color(.64,.77,.35),rng.randf_range(.0,.4))
	tint=tint.lerp(Color(.56,.35,.15),clampf(1.0-tree.health/100.0,0.0,1.0))
	particles.append({
		"position":p,"anchor":center,"velocity":Vector3(rng.randf_range(-.3,.3),-.15,rng.randf_range(-.3,.3)),
		"rotation":Vector3(rng.randf_range(-.5,.5),a,rng.randf_range(-.5,.5)),
		"spin":Vector3(rng.randf_range(-2.2,2.2),rng.randf_range(-2.8,2.8),rng.randf_range(-3.0,3.0)),
		"phase":rng.randf_range(0.0,TAU),"age":0.0,"life":rng.randf_range(9.0,14.0),
		"size":rng.randf_range(.14,.28),"color":tint,"state":0,"settled":0.0
	})

func advance(dt: float,t: float,storm: float,rain: float,observer: Vector3,radius: float) -> void:
	# Shared dominant wind direction with the grass shader, plus slow gusts.
	var wind_dir=Vector3(1.0,0.0,.35).normalized()
	var gust=(sin(t*.123)*sin(t*.456)+1.0)*.5
	var wind=wind_dir*(.35+gust*.70+storm*1.65)
	for i in range(particles.size()-1,-1,-1):
		var leaf: Dictionary=particles[i]
		leaf.age+=dt
		var p: Vector3=leaf.position
		if leaf.age>=leaf.life or Vector2(p.x-observer.x,p.z-observer.z).length_squared()>radius*radius*1.45:
			particles.remove_at(i)
			continue
		var v: Vector3=leaf.velocity
		var rotation: Vector3=leaf.rotation
		var state: int=leaf.state
		var phase: float=leaf.phase
		if state==0:
			var radial=p-Vector3(leaf.anchor.x,p.y,leaf.anchor.z)
			var radial_len=radial.length()
			var tangent=Vector3.ZERO
			var inward=Vector3.ZERO
			if radial_len>.03 and radial_len<7.0:
				var unit=radial/radial_len
				tangent=Vector3.UP.cross(unit)*(.18+storm*.35)*(1.0-radial_len/7.0)
				inward=-unit*.10
			var flutter=Vector3(cos(t*2.1+phase)*.28,0,sin(t*1.8+phase)*.28)
			var target=wind+tangent+inward+flutter
			# Effective gravity and air drag. Keep the previous velocity
			# instead of resetting it every frame as in the source.
			var horizontal=Vector3(v.x,0,v.z).lerp(target,1.0-exp(-dt*1.7))
			v.x=horizontal.x
			v.z=horizontal.z
			v.y=maxf(-1.15-rain*.45,v.y-(.75+rain*.25)*dt)
			v.y+=sin(t*5.0+phase)*.08*dt
			p+=v*dt
			p.x=clampf(p.x,1.0,1023.0)
			p.z=clampf(p.z,1.0,1023.0)
			rotation+=Vector3(leaf.spin.x,leaf.spin.y,leaf.spin.z)*dt*(.65+gust*.55)
		var ground: float=terrain.height(p.x,p.z)
		var depth: float=terrain.depth(p.x,p.z)
		var surface: float=ground+.025
		if depth>.06: surface=terrain.water_level(p.x,p.z)+.035
		if state==0 and p.y<=surface:
			state=2 if depth>.06 else 1
			leaf.settled=0.0
			v=Vector3.ZERO
		if state!=0:
			leaf.settled+=dt
			if depth>.06:
				state=2
				var flow: Vector3=terrain.water_current(p.x,p.z,t,storm)
				p+=Vector3(flow.x,0.0,flow.z)*dt*.65
				p.x=clampf(p.x,1.0,1023.0)
				p.z=clampf(p.z,1.0,1023.0)
				if terrain.depth(p.x,p.z)>.06:
					p.y=terrain.water_level(p.x,p.z)+.04+terrain.wave_lift(p.x,p.z,t,storm)
				else:
					state=1
					p.y=terrain.height(p.x,p.z)+.025
			else:
				state=1
				p.y=ground+.025
			rotation.x=lerp_angle(rotation.x,0.0,1.0-exp(-dt*5.0))
			rotation.z=lerp_angle(rotation.z,0.0,1.0-exp(-dt*5.0))
			if leaf.settled>3.0:
				particles.remove_at(i)
				continue
		leaf.position=p
		leaf.velocity=v
		leaf.rotation=rotation
		leaf.state=state

func simulate(real_dt: float,sim_dt: float,t: float,storm: float,rain: float,season: int,observer: Vector3,mode: int,overview: bool,detail_range: float) -> void:
	if mode==0 or overview:
		if not particles.is_empty() or visible_count>0: clear_effect()
		return
	create_batch()
	batch.show()
	var base_budget=48 if mode==1 else CAPACITY
	var budget=clampi(roundi(float(base_budget)*clampf(detail_range/65.0,.45,1.0)),16,CAPACITY)
	var radius=minf(26.0 if mode==1 else 36.0,maxf(12.0,detail_range*.65))
	while particles.size()>budget: particles.pop_front()
	source_clock+=real_dt
	if source_clock>=.60:
		source_clock=0.0
		refresh_sources(observer,radius,season)
	elapsed+=real_dt
	if elapsed<STEP: return
	var speed=clampf(sim_dt/maxf(real_dt,.0001),0.0,8.0)
	var dt=minf(elapsed,.10)*speed
	elapsed=0.0
	var seasonal: float=[.65,.42,1.65,.22][season%4]
	var per_second=(2.0 if mode==1 else 5.0)*seasonal*(1.0+storm*1.5)
	spawn_credit=minf(4.0,spawn_credit+dt*per_second)
	while spawn_credit>=1.0 and particles.size()<budget:
		spawn_credit-=1.0
		spawn_leaf(season,storm)
	# Bound the integration step even when the world clock is accelerated.
	var steps=clampi(ceili(dt/.05),1,16)
	for k in range(steps):
		advance(dt/steps,t-dt+dt*float(k+1)/steps,storm,rain,observer,radius)
	var mm=batch.multimesh
	for i in range(particles.size()):
		var leaf: Dictionary=particles[i]
		var remaining=1.0-smoothstep(.90,1.0,float(leaf.age)/float(leaf.life))
		if leaf.state!=0:
			remaining*=1.0-smoothstep(2.2,3.0,leaf.settled)
		var basis=Basis.from_euler(leaf.rotation).scaled(Vector3.ONE*maxf(.001,float(leaf.size)*remaining))
		mm.set_instance_transform(i,Transform3D(basis,leaf.position))
		mm.set_instance_color(i,leaf.color)
	visible_count=particles.size()
	mm.visible_instance_count=visible_count
