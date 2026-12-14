extends Node3D
const Geo=preload("res://scripts/geometry.gd")
const Pixel=preload("res://scripts/pixel_character.gd")
const Motion=preload("res://scripts/animation/sprite_motion.gd")
const WorldArt=preload("res://scripts/pixel_style.gd")
const GroundSprite = preload("res://scripts/animation/ground_sprite.gd")
const RpgVisual = preload("res://scripts/animation/rpg_actor_visual.gd")
const SurfaceSupport = preload("res://scripts/surface_support.gd")
const Campfire = preload("res://scripts/frontier/campfire.gd")
const Races=preload("res://scripts/life/races.gd")
const CAP:=18
const TARGET_INTERVAL := .35

class Traveler extends GroundSprite:
	var skin: Color
	var shirt: Color
	var hair: Color
	var style: int
	var sex: int
	var age_group: int
	var height := 1.46
	var cargo := ""
	var task := "idle"
	var heading := 0
	var phase := 0.0
	var clock := 0.0
	var frame_key := ""
	var humanoid: RpgVisual
	var model_age := -1
	var race_id := "human"
	var model_facing := Vector3.BACK
var skinned_residents := false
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
	for i in range(int(region.get("built_lots",region.lots.size()))): spawn_house(root,region,i)
	var at:=Vector3(center.x,terrain.height(center.x,center.y),center.y)
	Geo.solid(Geo.box(root,at+Vector3(0,.6,0),Vector3(.18,1.2,.18),Color("#654934")))
	Geo.box(root,at+Vector3(.4,1.02,0),Vector3(.9,.52,.10),region.color)
	var sign:=Label3D.new()
	sign.text=region.name+"\n"+region.people_name
	sign.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	sign.font_size=32
	sign.pixel_size=.008
	sign.visibility_range_end=65.0
	root.add_child(sign)
	sign.position=at+Vector3(0,2.6,0)
	active[region.id]={"root":root,"sprites":{},"houses":root.get_children().filter(func(n): return n.has_meta("region_id")),"campsites":{}}
func despawn(id: String) -> void:
	var entry: Dictionary=active[id]
	entry.root.hide()
	Geo.disable_solids(entry.root)
	entry.root.queue_free()
	active.erase(id)
func update(region: Dictionary,entry: Dictionary,hour: float) -> void:
	if region.get("hearth", false) and not entry.campsites.has("fire"):
		var fire := Vector2(region.center)+Vector2(2.5, 1.6)
		Campfire.build(entry.root, Vector3(fire.x, terrain.height(fire.x,fire.y), fire.y))
		entry.campsites["fire"] = true
	for person in region.people:
		var supplies: Dictionary = person.get("wilderness", {})
		if not person.has("wild_home") or supplies.is_empty():
			continue
		var spot: Vector2 = person.wild_home
		var key := str(person.id) + ":fire"
		if supplies.fire and not entry.campsites.has(key):
			var fire := spot + Vector2(1.6, 0)
			Campfire.build(entry.root, Vector3(fire.x, terrain.height(fire.x,fire.y), fire.y))
			entry.campsites[key] = true
		key = str(person.id) + ":shelter"
		if supplies.shelter and not entry.campsites.has(key):
			primitive_shelter(entry.root, {"id":region.id, "lots":[spot], "color":region.color}, 0)
			entry.campsites[key] = true
	while entry.houses.size()<int(region.get("built_lots",region.lots.size())):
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
			var sprite:=Traveler.new()
			Pixel.configure(sprite)
			entry.root.add_child(sprite)
			sprites[id]=sprite
		var s: Traveler=sprites[id]
		var slot: int=int(p.home_slot)%region.lots.size()
		var center: Vector2=region.center
		var home: Vector2=center
		if p.has("wild_home"):
			home=Vector2(p.wild_home)+Vector2(0, 1.7)
		elif slot < int(region.get("built_lots",region.lots.size())) and not region.get("damaged_lots",{}).has(slot):
			home=region.lots[slot]+Vector2(0,4.5)
		else:
			# Keep the original ownership; use an intact shelter if present.
			for i in range(int(region.get("built_lots",region.lots.size()))):
				if not region.get("damaged_lots",{}).has(i):
					home=region.lots[i]+Vector2(0,4.5)
					break
		var offset:=Vector2(cos(float(id)*2.399),sin(float(id)*2.399))*(3.0+float(id%4))
		var phase:=clampf((hour-6.0)/2.0,0,1)*clampf((20.0-hour)/2.0,0,1)
		var dest:=home.lerp(center+offset,phase) if not p.has("wild_home") else home+offset*.59*phase
		if terrain.depth(dest.x,dest.y)>.10: dest=home
		if terrain.depth(dest.x,dest.y)>.10: dest=center
		s.age_group = 0 if p.age < 6 else (1 if p.age < 18 else (3 if p.age >= 65 else 2))
		# Fase 13: altura do sprite/modelo segue a raça do morador.
		s.race_id = Races.race_of_person(p)
		s.height = 1.46 * clampf(float(p.age) / 22.0 + .35, .35, 1.0) * Races.modifier(s.race_id, "height")
		s.task = "gather" if p.task in ["agricultor", "coletor", "cozinheiro"] and hour >= 8 and hour < 18 else "idle"
		s.skin = Pixel.SKIN[id % Pixel.SKIN.size()]
		s.hair = Color("#b7b0a3") if s.age_group == 3 else Pixel.HAIR[id % Pixel.HAIR.size()]
		s.shirt = region.color
		s.style = id
		s.sex = p.sex
		if not s.tracking:
			s.model_facing = Vector3(center.x - home.x, 0, center.y - home.y).normalized()
			s.heading = Pixel.direction(s.model_facing)
			s.clock = float(id % 121) * .29
		s.track(Motion.resolve(s, terrain, dest, .22, s.height), TARGET_INTERVAL)

func animate_traveler(sprite: Traveler, dt: float, tint: Color, observer: Vector3) -> void:
	if not sprite.visible:
		return
	var move := sprite.advance(dt)
	var distance := move.length()
	var walking := distance > maxf(.00001, dt * .06)
	sprite.clock += dt
	if walking:
		sprite.phase = fposmod(sprite.phase + distance / (1.1 * sprite.height / 1.46), 1.0)
		sprite.model_facing = Vector3(move.x, 0, move.y).normalized()
		sprite.heading = Pixel.direction(sprite.model_facing)
	var point := sprite.point
	var close := skinned_residents and point.distance_squared_to(Vector2(observer.x, observer.z)) < 26.0 * 26.0
	if close:
		if not is_instance_valid(sprite.humanoid) or sprite.model_age != sprite.age_group:
			if is_instance_valid(sprite.humanoid):
				sprite.humanoid.hide()
				sprite.humanoid.queue_free()
			sprite.humanoid = RpgVisual.new()
			sprite.add_child(sprite.humanoid)
			sprite.humanoid.top_level = true
			sprite.humanoid.setup(sprite.shirt, sprite.skin, sprite.hair, sprite.style, sprite.sex, sprite.age_group, sprite.height / 1.46 / Races.modifier(sprite.race_id, "height"))
			sprite.humanoid.set_race(sprite.race_id)
			sprite.humanoid.orient(sprite.model_facing, true)
			sprite.model_age = sprite.age_group
		sprite.humanoid.show()
		sprite.humanoid.set_body_size(sprite.height / 1.46 / Races.modifier(sprite.race_id, "height"))
		var ground := walk_height(point.x, point.y, terrain.height(point.x, point.y))
		sprite.humanoid.global_position = Vector3(point.x, ground, point.y)
		sprite.humanoid.orient(sprite.model_facing)
		sprite.humanoid.animate(dt, distance, false, "idle" if walking else sprite.task, not sprite.cargo.is_empty(), false)
		if sprite.texture != null:
			sprite.texture = null
			sprite.frame_key = ""
		return
	if is_instance_valid(sprite.humanoid):
		sprite.humanoid.hide()
	var clip := "walk" if walking else sprite.task
	var progress := sprite.phase if walking else fposmod(sprite.clock / (1.1 if clip == "gather" else 2.5), 1.0)
	var frame := floori(progress * Pixel.STEPS)
	var key := "%s/%d/%d/%s/%s/%d/%d" % [clip, frame, sprite.heading, sprite.shirt.to_html(false), sprite.hair.to_html(false), sprite.age_group, sprite.sex]
	if sprite.frame_key != key:
		sprite.texture = Pixel.get_frame(sprite.shirt, sprite.skin, sprite.hair, sprite.style, sprite.sex, sprite.age_group, sprite.heading, clip, frame, sprite.cargo)
		sprite.frame_key = key
	sprite.pixel_size = Pixel.art_pixel_size(sprite.height)
	sprite.basis = Pixel.upright_basis()
	sprite.position = Vector3(point.x, terrain.height(point.x, point.y), point.y) + Pixel.upright_offset(sprite.height)
	var dimensions := Vector2(Pixel.W, Pixel.H) * sprite.pixel_size
	sprite.position.y += SurfaceSupport.sprite_lift(terrain, sprite.texture, sprite.global_transform, dimensions)
	sprite.modulate = tint

func tick(regions: Dictionary,observer: Vector3,dt: float,overview: bool,hour: float,daylight: float) -> void:
	refresh_clock += dt
	if overview or refresh_clock >= TARGET_INTERVAL:
		refresh_clock = 0.0
		for id in regions:
			var region: Dictionary = regions[id]
			var vicinity := Vector2(observer.x, observer.z)
			var distance: float = vicinity.distance_to(region.center)
			if region.get("frontier",false):
				for resident in region.people:
					if resident.alive and resident.has("wild_home"):
						distance = minf(distance,vicinity.distance_to(resident.wild_home))
			if not overview and distance < 72.0:
				if not active.has(id):
					spawn(region)
				update(region, active[id], hour)
			elif active.has(id):
				if overview or distance > 92.0:
					despawn(id)
				else:
					update(region, active[id], hour)
	var tint := WorldArt.sprite_light(daylight)
	for entry in active.values():
		for sprite: Traveler in entry.sprites.values():
			animate_traveler(sprite, dt, tint, observer)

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
	if region.get("frontier",false):
		return primitive_shelter(root,region,i)
	var p: Vector2=region.lots[i]
	var low: float=terrain.height(p.x,p.y)
	var high:=low
	for off in [Vector2(-2.8,-2.8),Vector2(2.8,-2.8),Vector2(-2.8,2.8),Vector2(2.8,2.8)]:
		var q: Vector2=p+off
		var y: float=terrain.height(q.x,q.y)
		low=minf(low,y)
		high=maxf(high,y)
	high = maxf(high, SurfaceSupport.area(terrain, p, Vector2(3.5,3.5)))
	var house:=Geo.house(root,Vector3(p.x,high+.04,p.y),i%3)
	house.set_meta("region_id",region.id)
	Geo.foundation(house,low,terrain.height(p.x,p.y+4.0),1.2,terrain)
	for piece in house.get_children():
		# Kit Casa: materiais regionais vem da receita, sem tinte pixel.
		if piece is MeshInstance3D and piece.get_meta("roof",false) and not house.get_meta("kit_casa", false): Geo.pixel_surface(piece,region.color.darkened(.22),2)
	var damaged: bool=region.get("damaged_lots",{}).has(i)
	house.set_meta("ruined",damaged)
	Geo.show_house_phase(house,1 if damaged else 3)
	return house

func primitive_shelter(root: Node3D, region: Dictionary, i: int) -> Node3D:
	var house := Node3D.new()
	root.add_child(house)
	var point: Vector2 = region.lots[i]
	var span := Vector2(1.15,1.05)
	house.position = Vector3(point.x,SurfaceSupport.area(terrain,point,span)+.04,point.y)
	house.set_meta("footprint",span*2.0)
	house.set_meta("region_id",region.id)
	var wood := Color("#896848")
	var floor := Geo.box(house,Vector3(0,-.10,0),Vector3(span.x*2,.20,span.y*2),wood.darkened(.17))
	Geo.pixel_surface(floor,wood.darkened(.17),1)
	floor.set_meta("phase",0)
	Geo.solid(floor)
	for x in [-span.x,span.x]:
		for z in [-span.y,span.y]:
			var post := Geo.box(house,Vector3(x,.83,z),Vector3(.115,1.66,.115),wood)
			post.set_meta("phase",1)
			Geo.solid(post)
	for side in [-1.0,1.0]:
		var roof := Geo.box(house,Vector3(side*.63,1.74,0),Vector3(1.48,.14,2.37),region.color.darkened(.18))
		roof.rotation.z = -side*.42
		Geo.pixel_surface(roof,region.color.darkened(.18),1)
		roof.set_meta("phase",3)
	return house

func tick_caravans(shipments: Array, observer: Vector3, dt: float, overview: bool, day: int, hour: float, daylight: float) -> void:
	caravan_clock += dt
	if overview or caravan_clock >= TARGET_INTERVAL:
		caravan_clock = 0.0
		refresh_caravans(shipments, observer, overview, day, hour)
	var tint := WorldArt.sprite_light(daylight)
	for sprite: Traveler in caravan_nodes.values():
		animate_traveler(sprite, dt, tint, observer)

func refresh_caravans(shipments: Array, observer: Vector3, overview: bool, day: int, hour: float) -> void:
	var shown: Dictionary = {}
	if not overview:
		for shipment in shipments:
			var progress := clampf((float(day - int(shipment.depart)) + hour / 24.0) / maxf(1.0, float(shipment.arrive - shipment.depart)), 0, 1)
			var point := Routes.position_at(shipment.path, progress)
			if point.distance_squared_to(Vector2(observer.x, observer.z)) > 65.0 * 65.0:
				continue
			var id: int = shipment.id
			shown[id] = true
			if not caravan_nodes.has(id):
				var sprite := Traveler.new()
				sprite.shirt = Color("#94734e")
				sprite.skin = Pixel.SKIN[2]
				sprite.hair = Pixel.HAIR[0]
				sprite.age_group = 2
				sprite.cargo = "cargo"
				Pixel.configure(sprite)
				add_child(sprite)
				caravan_nodes[id] = sprite
			var sprite: Traveler = caravan_nodes[id]
			if not sprite.tracking:
				var ahead := Routes.position_at(shipment.path, minf(1.0, progress + .005))
				sprite.heading = Pixel.direction(Vector3(ahead.x - point.x, 0, ahead.y - point.y))
			sprite.track(Motion.resolve(sprite, terrain, point, .22, sprite.height), TARGET_INTERVAL)
	for id in caravan_nodes.keys():
		if not shown.has(id):
			caravan_nodes[id].queue_free()
			caravan_nodes.erase(id)
