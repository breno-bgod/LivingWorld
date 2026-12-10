extends Node3D
const Geo=preload("res://scripts/geometry.gd")
const Pixel=preload("res://scripts/pixel_character.gd")
const Motion=preload("res://scripts/animation/sprite_motion.gd")
const CAP:=18
var terrain
var active: Dictionary={}
var refresh_clock:=0.0
var caravan_clock:=0.0
var caravan_nodes: Dictionary={}
const Routes=preload("res://scripts/civilization/routes.gd")
func setup(t) -> void:
	terrain=t
func clear() -> void:
	for entry in active.values():
		if is_instance_valid(entry.root): entry.root.free()
	active.clear()
	for node in caravan_nodes.values():
		if is_instance_valid(node): node.free()
	caravan_nodes.clear()
func spawn(region: Dictionary) -> void:
	var root:=Node3D.new()
	root.name="Territorio_"+region.id
	add_child(root)
	var center: Vector2=region.center
	for i in range(region.lots.size()): spawn_house(root,region,i)
	var at:=Vector3(center.x,terrain.height(center.x,center.y),center.y)
	Geo.box(root,at+Vector3(0,.6,0),Vector3(.18,1.2,.18),Color("#654934"))
	Geo.box(root,at+Vector3(.4,1.02,0),Vector3(.9,.52,.10),region.color)
	var sign:=Label3D.new()
	sign.text=region.name+"\n"+region.people_name
	sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	sign.font_size=32
	sign.pixel_size=.008
	sign.visibility_range_end=65.0
	root.add_child(sign)
	sign.position=at+Vector3(0,2.6,0)
	active[region.id]={"root":root,"sprites":{},"houses":root.get_children().filter(func(n): return n.has_meta("region_id"))}
func despawn(id: String) -> void:
	var entry: Dictionary=active[id]
	entry.root.hide()
	entry.root.queue_free()
	active.erase(id)
func update(region: Dictionary,entry: Dictionary,hour: float,daylight: float) -> void:
	while entry.houses.size()<region.lots.size():
		entry.houses.append(spawn_house(entry.root,region,entry.houses.size()))
	for i in range(entry.houses.size()):
		var house: Node3D=entry.houses[i]
		var damaged: bool=region.get("damaged_lots",{}).has(i)
		if house.get_meta("ruined",false)!=damaged:
			house.set_meta("ruined",damaged)
			Geo.show_house_phase(house,1 if damaged else 3)
	var ids: Array=[]
	for p in region.people:
		if not p.alive: continue
		ids.append(p.id)
		if ids.size()>=CAP: break
	var sprites: Dictionary=entry.sprites
	for id in sprites.keys():
		if not id in ids:
			sprites[id].queue_free()
			sprites.erase(id)
	for id in ids:
		var p: Dictionary=region.people[id]
		if not sprites.has(id):
			var sprite:=Sprite3D.new()
			Pixel.configure(sprite)
			entry.root.add_child(sprite)
			sprites[id]=sprite
		var s: Sprite3D=sprites[id]
		var slot: int=int(p.home_slot)%region.lots.size()
		var center: Vector2=region.center
		var home: Vector2=center
		if not region.get("damaged_lots",{}).has(slot):
			home=region.lots[slot]+Vector2(0,4.5)
		else:
			# Keep the original ownership; use an intact shelter if present.
			for i in range(region.lots.size()):
				if not region.get("damaged_lots",{}).has(i):
					home=region.lots[i]+Vector2(0,4.5)
					break
		var offset:=Vector2(cos(float(id)*2.399),sin(float(id)*2.399))*(3.0+float(id%4))
		var phase:=clampf((hour-6.0)/2.0,0,1)*clampf((20.0-hour)/2.0,0,1)
		var dest:=home.lerp(center+offset,phase)
		if terrain.depth(dest.x,dest.y)>.10: dest=home
		if terrain.depth(dest.x,dest.y)>.10: dest=center
		var age_group:=0 if p.age<6 else (1 if p.age<18 else (3 if p.age>=65 else 2))
		var h: float=1.46*clampf(float(p.age)/22.0+.35,.35,1.0)
		var facing:=Vector3(center.x-home.x,0,center.y-home.y)
		var action: String="walk" if hour>=6 and hour<8 or hour>=18 and hour<20 else ("gather" if p.task in ["agricultor","coletor"] and hour>=8 and hour<18 else "idle")
		var frame:=floori(hour*20.0)%4
		var skin: Color=Pixel.SKIN[id%Pixel.SKIN.size()]
		var hair: Color=Color("#b7b0a3") if age_group==3 else Pixel.HAIR[id%Pixel.HAIR.size()]
		dest=Motion.resolve(s,terrain,dest,.22,h)
		s.visible=dest.is_finite()
		if not s.visible: continue
		s.texture=Pixel.get_frame(region.color,skin,hair,id,p.sex,age_group,Pixel.direction(facing),action,frame,"")
		s.pixel_size=h/float(Pixel.H)
		s.position=Vector3(dest.x,terrain.height(dest.x,dest.y),dest.y)+Pixel.FRAME.y*h*.5+Vector3(0,.025,0)
		s.modulate=Color(.62,.75,1.0).lerp(Color(1.0,.97,.88),daylight)*lerpf(.42,1.0,daylight)
		s.modulate.a=1.0
func tick(regions: Dictionary,observer: Vector3,dt: float,overview: bool,hour: float,daylight: float) -> void:
	refresh_clock+=dt
	if refresh_clock<.35: return
	refresh_clock=0.0
	for id in regions:
		var region: Dictionary=regions[id]
		var d: float=Vector2(observer.x,observer.z).distance_to(region.center)
		if not overview and d<72.0:
			if not active.has(id): spawn(region)
			update(region,active[id],hour,daylight)
		elif active.has(id):
			if overview or d>92.0: despawn(id)
			else: update(region,active[id],hour,daylight)
func walk_height(x: float,z: float,ground: float) -> float:
	var y:=ground
	for entry in active.values():
		for house in entry.houses:
			if not is_instance_valid(house) or house.get_meta("ruined",false): continue
			var p: Vector3=house.position
			var size: Vector2=house.get_meta("footprint")
			if absf(x-p.x)<size.x*.5 and absf(z-p.z)<size.y*.5 and p.y-y<1.6: y=maxf(y,p.y)
	return y

func spawn_house(root: Node3D,region: Dictionary,i: int) -> Node3D:
	var p: Vector2=region.lots[i]
	var low: float=terrain.height(p.x,p.y)
	var high:=low
	for off in [Vector2(-2.8,-2.8),Vector2(2.8,-2.8),Vector2(-2.8,2.8),Vector2(2.8,2.8)]:
		var q: Vector2=p+off
		var y: float=terrain.height(q.x,q.y)
		low=minf(low,y)
		high=maxf(high,y)
	var house:=Geo.house(root,Vector3(p.x,high+.04,p.y),i%3)
	house.set_meta("region_id",region.id)
	Geo.foundation(house,low,terrain.height(p.x,p.y+4.0),1.2,terrain)
	for piece in house.get_children():
		if piece is MeshInstance3D and piece.get_meta("roof",false): Geo.pixel_surface(piece,region.color.darkened(.22),2)
	var damaged: bool=region.get("damaged_lots",{}).has(i)
	house.set_meta("ruined",damaged)
	Geo.show_house_phase(house,1 if damaged else 3)
	return house

func tick_caravans(shipments: Array,observer: Vector3,dt: float,overview: bool,day: int,hour: float,daylight: float) -> void:
	caravan_clock+=dt
	if caravan_clock<.35: return
	caravan_clock=0.0
	var shown: Dictionary={}
	if not overview:
		for shipment in shipments:
			var progress:=clampf((float(day-int(shipment.depart))+hour/24.0)/maxf(1.0,float(shipment.arrive-shipment.depart)),0,1)
			var q:=Routes.position_at(shipment.path,progress)
			if q.distance_squared_to(Vector2(observer.x,observer.z))>65.0*65.0: continue
			var id: int=shipment.id
			shown[id]=true
			if not caravan_nodes.has(id):
				var sprite:=Sprite3D.new()
				Pixel.configure(sprite)
				add_child(sprite)
				caravan_nodes[id]=sprite
			var s: Sprite3D=caravan_nodes[id]
			var ahead:=Routes.position_at(shipment.path,minf(1.0,progress+.005))
			var dir:=Pixel.direction(Vector3(ahead.x-q.x,0,ahead.y-q.y))
			q=Motion.resolve(s,terrain,q,.22,1.46)
			s.visible=q.is_finite()
			if not s.visible: continue
			s.texture=Pixel.get_frame(Color("#94734e"),Pixel.SKIN[2],Pixel.HAIR[0],0,0,2,dir,"walk",floori(hour*20.0)%4,"cargo")
			s.pixel_size=1.46/float(Pixel.H)
			s.position=Vector3(q.x,terrain.height(q.x,q.y),q.y)+Pixel.FRAME.y*.73
			s.modulate=Color(.62,.75,1.0).lerp(Color(1.0,.97,.88),daylight)*lerpf(.42,1.0,daylight)
			s.modulate.a=1.0
	for id in caravan_nodes.keys():
		if shown.has(id): continue
		caravan_nodes[id].queue_free()
		caravan_nodes.erase(id)
