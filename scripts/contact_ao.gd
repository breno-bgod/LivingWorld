extends RefCounted
# A single small, generated local contact-occlusion map. No screen readback,
# no fullscreen pass and no dependency on SSAO/Forward+.
const RES=128
const SPAN=48.0
var image: Image
var texture: ImageTexture
var origin=Vector2.ZERO
var clock=1.0
var sources=0

func stamp(p: Vector3,radius: float,weight: float) -> void:
	var center=(Vector2(p.x,p.z)-origin)*float(RES)/SPAN
	var r=radius*float(RES)/SPAN
	var x0=maxi(0,floori(center.x-r))
	var x1=mini(RES-1,ceili(center.x+r))
	var y0=maxi(0,floori(center.y-r))
	var y1=mini(RES-1,ceili(center.y+r))
	if x0>x1 or y0>y1: return
	for y in range(y0,y1+1):
		for x in range(x0,x1+1):
			var d=Vector2(float(x)+.5,float(y)+.5).distance_to(center)/maxf(r,.1)
			if d>=1.0: continue
			var value=weight*(1.0-smoothstep(.10,1.0,d))
			var old=image.get_pixel(x,y).r
			image.set_pixel(x,y,Color(maxf(old,value),0,0,1))
	sources+=1

func sync(dt: float,enabled: bool,observer: Vector3,terrain,forest,society) -> void:
	if not terrain.terrain_material: return
	var mat: ShaderMaterial=terrain.terrain_material
	if not enabled:
		mat.set_shader_parameter("contact_ao_strength",0.0)
		clock=1.0
		sources=0
		return
	clock+=dt
	if clock<.30: return
	clock=0.0
	if image==null:
		image=Image.create(RES,RES,false,Image.FORMAT_R8)
		image.fill(Color.BLACK)
		texture=ImageTexture.create_from_image(image)
	origin=Vector2(observer.x,observer.z)-Vector2.ONE*SPAN*.5
	image.fill(Color.BLACK)
	sources=0
	if terrain.depth(observer.x,observer.z)<.15:
		stamp(observer,.75,.50)
	for person in society.people:
		if not person.alive or not is_instance_valid(person.actor): continue
		var pos: Vector3=person.actor.position
		if pos.distance_squared_to(observer)>24.0*24.0: continue
		if terrain.depth(pos.x,pos.z)>.15: continue
		stamp(pos,.70,.42)
	for id in forest.shown.keys():
		var rec: Dictionary=forest.records[id]
		if rec.state=="decayed": continue
		var p=Vector3(rec.x,terrain.height(rec.x,rec.z),rec.z)
		if p.distance_squared_to(observer)>27.0*27.0: continue
		stamp(p,.7+forest.tree_height(rec)*.12,.58)
	for home in society.houses:
		if not is_instance_valid(home): continue
		if home.position.distance_squared_to(observer)>29.0*29.0: continue
		# Stamp along foundations, not the middle of the roof.
		for dx in [-1.8,1.8]:
			for dz in [-1.45,0.0,1.45]:
				stamp(home.to_global(Vector3(dx,0,dz)),1.2,.65)
		for dx in [-.9,0.0,.9]:
			stamp(home.to_global(Vector3(dx,0,-1.5)),1.1,.55)
	texture.update(image)
	mat.set_shader_parameter("contact_ao_texture",texture)
	mat.set_shader_parameter("contact_ao_origin",origin)
	mat.set_shader_parameter("contact_ao_strength",.68)
