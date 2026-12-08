extends Node3D
# Sparse additive fans; actual surface shadows are independent.
var terrain
var forest
var pool: Array[MeshInstance3D]=[]
var timer: float=2.0
var visible_count: int=0
var previous_mode: int=-1

func setup(t: Node3D,f: Node3D) -> void:
	terrain=t
	forest=f

func ensure_pool() -> void:
	if not pool.is_empty(): return
	var mesh=QuadMesh.new()
	mesh.size=Vector2.ONE
	var shader=preload("res://shaders/sun_shafts.gdshader")
	for i in range(6):
		var node=MeshInstance3D.new()
		node.mesh=mesh
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.layers=1
		var mat=ShaderMaterial.new()
		mat.shader=shader
		mat.render_priority=-2
		node.material_override=mat
		add_child(node)
		node.hide()
		pool.append(node)

func disable() -> void:
	for node in pool: node.hide()
	visible_count=0
	previous_mode=-1

func crown_blocks(origin: Vector3,direction: Vector3,length_m: float,crowns: Array[Dictionary]) -> bool:
	for crown in crowns:
		var delta: Vector3=crown.center-origin
		var u=clampf(delta.dot(direction),0.0,length_m)
		var r: float=crown.radius
		if (delta-direction*u).length_squared()<r*r: return true
	return false

func find_floor(origin: Vector3,direction: Vector3) -> Vector3:
	var previous=origin
	for k in range(1,33):
		var p=origin+direction*float(k)*.65
		if p.x<2.0 or p.z<2.0 or p.x>1022.0 or p.z>1022.0: break
		if p.y<=terrain.height(p.x,p.z)+.12:
			var lo=previous
			var hi=p
			for j in range(5):
				var mid=(lo+hi)*.5
				if mid.y>terrain.height(mid.x,mid.z)+.12: lo=mid
				else: hi=mid
			return lo
		previous=p
	return origin

func rebuild(observer: Vector3,sun_dir: Vector3,mode: int,view_range: float) -> void:
	previous_mode=mode
	var radius=minf(25.0,view_range*.65)
	var candidates: Array[Dictionary]=[]
	var crowns: Array[Dictionary]=[]
	for id in forest.shown.keys():
		if id<0 or id>=forest.records.size(): continue
		var rec: Dictionary=forest.records[id]
		if rec.state!="alive" or rec.age<4.0: continue
		if forest.season==3 and rec.species!=2: continue
		var root=Vector3(rec.x,terrain.height(rec.x,rec.z),rec.z)
		var d=Vector2(root.x-observer.x,root.z-observer.z).length()
		if d>radius+12.0: continue
		var height: float=forest.tree_height(rec)
		for k in range(6 if rec.species==2 else 3):
			if k<rec.broken: continue
			var a: float=rec.id*2.39996+k*2.39996
			var center=root+Vector3(cos(a)*height*.18,height*(.64+k*.065),sin(a)*height*.18)
			crowns.append({"center":center,"radius":height*.19})
		if d<=radius: candidates.append({"root":root,"height":height,"id":id,"distance":d})
	candidates.sort_custom(func(a: Dictionary,b: Dictionary): return a.distance<b.distance)
	for node in pool: node.hide()
	var direction=-sun_dir.normalized()
	var lateral=direction.cross(Vector3.UP)
	if lateral.length_squared()<.0001: lateral=Vector3.RIGHT
	lateral=lateral.normalized()
	var i=0
	var sources=0
	for candidate in candidates:
		if sources>=3: break
		var root: Vector3=candidate.root
		var height: float=candidate.height
		for k in range(8):
			var angle=float(candidate.id)*2.39996+float(k)*TAU/8.0
			var opening=root+Vector3(cos(angle),0,sin(angle))*height*.30+Vector3.UP*height*.82
			if crown_blocks(opening,sun_dir,14.0,crowns): continue
			var endpoint=find_floor(opening,direction)
			var distance=opening.distance_to(endpoint)
			if distance<2.0 or distance>19.0: continue
			if terrain.depth(endpoint.x,endpoint.z)>.18: continue
			if crown_blocks(opening,direction,distance*.90,crowns): continue
			for j in range(1 if mode==1 else 2):
				var side=lateral if j==0 else lateral.rotated(direction,PI*.5)
				var x=side*clampf(distance*.24,.9,3.8)
				var y=-direction*distance
				var z=side.cross(-direction).normalized()
				pool[i].global_transform=Transform3D(Basis(x,y,z),(opening+endpoint)*.5)
				pool[i].material_override.set_shader_parameter("seed",float(candidate.id%97)+float(j)*13.0)
				pool[i].show()
				i+=1
			sources+=1
			break
	visible_count=i

func sync(dt: float,t: float,observer: Vector3,sun_dir: Vector3,color: Color,energy: float,fog: float,storm: float,mode: int,overview: bool,view_range: float) -> void:
	if mode==0 or overview or sun_dir.y<.20 or energy<.12 or storm>.93:
		disable()
		return
	ensure_pool()
	timer+=dt
	if previous_mode!=mode or timer>=1.0:
		timer=0.0
		rebuild(observer,sun_dir,mode,view_range)
	var strength=energy*(.22+fog*.85)*(1.0-storm*.80)*smoothstep(.20,.40,sun_dir.y)
	for i in range(visible_count):
		var mat: ShaderMaterial=pool[i].material_override
		mat.set_shader_parameter("ray_color",color)
		mat.set_shader_parameter("intensity",strength*(.62 if mode==1 else .45))
		mat.set_shader_parameter("world_time",fmod(t,8192.0))
		mat.set_shader_parameter("haze",fog)
		mat.set_shader_parameter("quality",mode)
