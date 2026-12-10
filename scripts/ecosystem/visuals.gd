extends Node3D
const Pixel=preload("res://scripts/pixel_character.gd")
const Motion=preload("res://scripts/animation/sprite_motion.gd")
const MAX_VISIBLE:=24
var terrain
var nodes: Dictionary={}
var textures: Dictionary={}
var elapsed:=0.0
func texture(kind: String,frame: int,flip: bool) -> Texture2D:
	var key:=kind+str(frame)+str(flip)
	if textures.has(key): return textures[key]
	var im:=Image.create(32,24,false,Image.FORMAT_RGBA8)
	im.fill(Color.TRANSPARENT)
	var ink:=Color("#302c2a")
	var body: Color={"rabbit":Color("#9c8d77"),"deer":Color("#a87145"),"wolf":Color("#777e85"),"goat":Color("#ddd2b7"),"hen":Color("#bd7845")}[kind]
	var light:=body.lightened(.18)
	var stride:=roundi(sin(float(frame%4)*TAU/4.0)*2.0)
	if kind=="hen":
		im.fill_rect(Rect2i(8,10,13,10),ink)
		im.fill_rect(Rect2i(9,11,11,8),body)
		im.fill_rect(Rect2i(17,6,8,9),ink)
		im.fill_rect(Rect2i(18,7,6,7),light)
		im.fill_rect(Rect2i(19,4,3,3),Color("#b74d3d"))
		im.fill_rect(Rect2i(25,10,3,2),Color("#dfa34f"))
		im.fill_rect(Rect2i(21,9,2,2),ink)
		im.fill_rect(Rect2i(5,8,4,7),body.darkened(.25))
		Pixel.articulated_limb(im,Vector2i(13,18),Vector2i(13+stride,22),2,Color("#be8546"),.55)
		Pixel.articulated_limb(im,Vector2i(18,18),Vector2i(18-stride,22),2,Color("#be8546"),-.55)
	else:
		var y:=13 if kind=="rabbit" else 9
		var height:=7 if kind=="rabbit" else 10
		im.fill_rect(Rect2i(5,y,19,height),ink)
		im.fill_rect(Rect2i(6,y+1,17,height-2),body)
		im.fill_rect(Rect2i(8,y+1,12,2),light)
		im.fill_rect(Rect2i(20,y-3,8,9),ink)
		im.fill_rect(Rect2i(21,y-2,6,7),light)
		im.fill_rect(Rect2i(25,y,2,2),ink)
		var foot_y:=mini(23,y+height+3)
		for i in range(4):
			var root_x:=8 if i<2 else 20
			var shift:=stride if i%2==0 else -stride
			var tint:=body.darkened(.38 if i%2==0 else .14)
			Pixel.articulated_limb(im,Vector2i(root_x+(i%2)*2,y+height-2),Vector2i(root_x+(i%2)*2+shift,foot_y),2,tint,.65 if i<2 else -.65,.3)
		if kind=="rabbit":
			im.fill_rect(Rect2i(20,y-9,3,7),ink)
			im.fill_rect(Rect2i(24,y-8,3,6),body)
			im.fill_rect(Rect2i(2,y+1,4,4),light)
		elif kind=="deer" or kind=="goat":
			im.fill_rect(Rect2i(21,2,2,5),ink)
			im.fill_rect(Rect2i(25,1,2,6),ink)
			im.fill_rect(Rect2i(20,2,3,2),body.darkened(.35))
			im.fill_rect(Rect2i(2,y,4,3),light)
		else:
			im.fill_rect(Rect2i(20,3,3,5),ink)
			im.fill_rect(Rect2i(25,3,3,5),ink)
			im.fill_rect(Rect2i(1,y+2,5,3),body.darkened(.2))
	if flip: im.flip_x()
	var result:=ImageTexture.create_from_image(im)
	textures[key]=result
	return result
func clear() -> void:
	for n in nodes.values():
		if is_instance_valid(n): n.free()
	nodes.clear()
func tick(habitats: Dictionary,observer: Vector3,dt: float,overview: bool,hour: float,light: float) -> void:
	elapsed+=dt
	if elapsed<.35: return
	elapsed=0
	var candidates: Array=[]
	var q:=Vector2(observer.x,observer.z)
	if not overview:
		for h in habitats.values():
			if q.distance_squared_to(h.center)>170.0*170.0: continue
			for a in h.animals:
				var p: Vector2=a.position+Vector2.from_angle(hour*.8+float(a.id))*sin(hour*.6+float(a.id))*3.0
				if terrain.depth(p.x,p.y)>.12: p=a.position
				if terrain.depth(p.x,p.y)>.12 or p.distance_squared_to(q)>65.0*65.0: continue
				candidates.append({"animal":a,"point":p,"distance":p.distance_squared_to(q)})
	candidates.sort_custom(func(a,b): return a.distance<b.distance)
	var seen: Dictionary={}
	for item in candidates.slice(0,MAX_VISIBLE):
		var a: Dictionary=item.animal
		var p: Vector2=item.point
		seen[a.id]=true
		if not nodes.has(a.id):
			var sprite:=Sprite3D.new()
			Pixel.configure(sprite)
			add_child(sprite)
			nodes[a.id]=sprite
		var s: Sprite3D=nodes[a.id]
		var size: float={"rabbit":.68,"deer":1.75,"wolf":1.35,"goat":1.18,"hen":.62}[a.kind]
		if a.age<preload("res://scripts/ecosystem/species.gd").DATA[a.kind].adult: size*=.65
		p=Motion.resolve(s,terrain,p,clampf(size*.16,.10,.30),size*.55)
		s.visible=p.is_finite()
		if not s.visible: continue
		s.texture=texture(a.kind,floori(hour*20.0)%4,a.id%2==0)
		s.pixel_size=size/32.0
		s.position=Vector3(p.x,terrain.height(p.x,p.y),p.y)+Pixel.FRAME.y*size*.375
		s.modulate=Color(.62,.75,1.0).lerp(Color(1.0,.97,.88),light)*lerpf(.42,1.0,light)
		s.modulate.a=1.0
	for id in nodes.keys():
		if seen.has(id): continue
		nodes[id].queue_free()
		nodes.erase(id)
