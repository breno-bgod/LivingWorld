extends Node3D

const FarmCycle = preload("res://scripts/farm_cycle.gd")
const Geo = preload("res://scripts/geometry.gd")
const WoodArt = preload("res://scripts/illustrated_wood.gd")
const LOAD_SIZE := 4
const SAW_TIME := 9.0
const PLANKS_PER_LOG := 2
const LOG_PRICE := 4
const FIELDS = ["planks","field_food","saw_input","saw_progress"]

var village
var farm := FarmCycle.new()
var planks := 0
var field_food := 16
var saw_input := false
var saw_progress := 0.0
var depot_position: Vector3
var mill_position: Vector3
var granary_position: Vector3
var field_position: Vector3
var piles: Dictionary = {}
var illustrated_log_piles: Array[MeshInstance3D] = []
var signs: Dictionary = {}
var mill_log: MeshInstance3D
var sprouts: Array[MeshInstance3D] = []
var last_stock := Vector4i(-1,-1,-1,-1)
var last_saw_input := false
var last_preserved := -1

func setup(society) -> void:
	village = society
	depot_position = station(Vector2(0,5.6))
	mill_position = station(Vector2(4.3,4.5))
	granary_position = station(Vector2(-4.7,-4.4))
	field_position = station(Vector2(0,-17.0))
	var bench := mill_position + Vector3(.85,0,0)
	Geo.box(self,bench+Vector3(0,.66,0),Vector3(1.35,.14,.65),Color("#9b7145"))
	for side in [-1.0,1.0]:
		Geo.box(self,bench+Vector3(side*.49,.33,0),Vector3(.12,.66,.50),Color("#624731"))
	Geo.box(self,bench+Vector3(0,.83,0),Vector3(.65,.055,.12),Color("#839097"))
	mill_log = Geo.limb(self,bench+Vector3(-.55,.82,.18),bench+Vector3(.55,.82,.18),.14,.12,Color("#815331"))
	for row in [-1.0,1.0]:
		var plot := field_position + Vector3(row*.9,0,-.8)
		plot.y = village.terrain.height(plot.x,plot.z)
		Geo.box(self,plot+Vector3(0,.05,0),Vector3(.66,.13,2.2),Color("#826144"))
		for i in range(4):
			var start := plot+Vector3(0,.19,-.74+float(i)*.49)
			sprouts.append(Geo.ball(self,start,.16,Color("#5f944c"),6))
			sprouts[-1].hide()
	for key in ["logs","boards","food","crops"]:
		piles[key] = []
		var at: Vector3 = {"logs":depot_position+Vector3(1.65,0,0),"boards":mill_position+Vector3(.8,0,1.0),"food":granary_position+Vector3(.7,0,0),"crops":field_position+Vector3(0,0,-.8)}[key]
		at.y = village.terrain.height(at.x,at.z)
		for i in range(8):
			var offset := Vector3(float(i%3)*.31,.13+floorf(i/3.0)*.21,0)
			var item: MeshInstance3D
			match key:
				"logs":
					item = Geo.limb(self,at+offset-Vector3(0,0,.58),at+offset+Vector3(0,0,.58),.13,.115,Color("#815331"))
				"boards":
					item = Geo.box(self,at+offset,Vector3(.29,.17,1.10),Color("#c68b52"))
				"food":
					item = Geo.box(self,at+offset,Vector3(.28,.25,.32),Color("#bb9661"))
				_:
					item = Geo.ball(self,at+Vector3((-.9 if i%2==0 else .9),.18,-.9+float(i/2)*.55),.22,Color("#80a04c"),6)
			piles[key].append(item)
	# Small stock uses the original single logs. Larger stock uses one illustrated pile.
	var pile_anchor := depot_position+Vector3(1.96,0,0)
	pile_anchor.y=village.terrain.height(pile_anchor.x,pile_anchor.z)
	for i in range(4):
		var art := WoodArt.upright(self,"wood_pile_%02d" % (i+1),pile_anchor,.65+float(i)*.075,1.05)
		if art != null: art.hide()
		illustrated_log_piles.append(art)
	for key in ["depot","mill","granary","field"]:
		var label := Label3D.new()
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.font_size = 27
		label.pixel_size = .006
		label.visibility_range_end = 28.0
		add_child(label)
		var at: Vector3 = {"depot":depot_position,"mill":mill_position,"granary":granary_position,"field":field_position}[key]
		label.position = at + Vector3(0,1.45,0)
		signs[key] = label
	sync_visuals()

func station(offset: Vector2) -> Vector3:
	var point: Vector3 = village.center + Vector3(offset.x,0,offset.y)
	point.y = village.terrain.height(point.x,point.z)
	return point

func nearby(observer: Vector3, at: Vector3, radius: float = 3.0) -> bool:
	return Vector2(observer.x-at.x,observer.z-at.z).length_squared() <= radius*radius

func dry(at: Vector3) -> bool:
	return village.terrain.depth(at.x,at.z) <= .15

func reserves_plot(at: Vector3) -> bool:
	for marker in [depot_position,mill_position,granary_position,field_position]:
		if nearby(at,marker,4.0): return true
	return false

func harvest_day(rain: float) -> void:
	var farmers: int = village.people.filter(func(p): return p.alive and p.career=="agricultor" and p.age>=18.0 and p.age<65.0).size()
	field_food = mini(40,field_food+farm.advance(village.day,rain,not dry(field_position),farmers))
	var spoilage := floori(maxf(0.0,village.food-16.0)*.055)
	if spoilage>0:
		village.food -= spoilage
		village.events.append("%d porções frescas estragaram no celeiro." % spoilage)
	sync_field()

func sync_field() -> void:
	set_sign("field",field_label())
	var planted := not farm.crop.is_empty()
	var progress := farm.growth/float(FarmCycle.CROPS[farm.crop].days) if planted else 0.0
	var tint: Color = {"Abóbora":Color("#aa7c32"),"Feijão":Color("#4a884a"),"Nabo":Color("#6c8b69")}.get(farm.crop,Color("#5f944c"))
	for sprout in sprouts:
		sprout.visible = planted
		if planted:
			sprout.scale = Vector3(.76,lerpf(.45,1.30,progress),.76)
			sprout.material_override = Geo.material(tint)

func field_label() -> String:
	return "Horta · %d para colher\n%s" % [field_food,farm.description()]

func has_meal() -> bool:
	return village.food>=1.0 or farm.preserved>0

func take_meal() -> bool:
	if village.food>=1.0:
		village.food -= 1.0
	elif farm.preserved>0:
		farm.preserved -= 1
	else:
		return false
	return true

func farm_work(person: Dictionary, dt: float) -> float:
	if not nearby(person.actor.position,field_position,1.2):
		return village.move(person,field_position,dt)
	if not dry(field_position): return 0.0
	var amount := mini(LOAD_SIZE,field_food)
	if amount>0:
		field_food -= amount
		person.food_cargo = amount
		person.actor.set_carrying(true,"food")
	return 0.0

func deliver_food(person: Dictionary,dt: float) -> float:
	var berth := granary_position+Vector3(0,0,float(person.id%3-1)*1.3)
	if not nearby(person.actor.position,berth,1.2):
		return village.move(person,berth,dt)
	if not dry(granary_position): return 0.0
	village.food += int(person.food_cargo)
	village.commerce.claim(person,int(person.food_cargo))
	if person.get("fish_cargo",false):
		village.community_fish += 1
		village.commerce.claim(person,1)
		person.erase("fish_cargo")
	person.food_cargo = 0
	person.actor.set_carrying(false)
	return 0.0

func sawmill_worker() -> int:
	if (village.timber<1 and not saw_input) or not dry(mill_position):
		return -1
	var substitute := -1
	for person in village.people:
		if person.alive and person.get("mill_cargo",false): return person.id
	for person in village.people:
		if not person.alive or person.age<18.0 or person.age>=65.0: continue
		if person.get("cargo",0)>0 or person.get("food_cargo",0)>0: continue
		if not village.sites.is_empty() and person.id in village.sites[0].crew: continue
		if person.career=="artesão": return person.id
		if person.career=="desempregado": substitute=person.id
	return substitute

func saw_work(person: Dictionary,dt: float) -> float:
	var counter := mill_position+Vector3(-.85,0,-.62)
	if not saw_input and not person.get("mill_cargo",false):
		if village.timber<1 or not dry(depot_position): return 0.0
		if not nearby(person.actor.position,depot_position,1.1):
			return village.move(person,depot_position,dt)
		village.timber -= 1
		person.mill_cargo = true
		person.actor.set_carrying(true,"log")
		return 0.0
	if not nearby(person.actor.position,counter,1.1):
		return village.move(person,counter,dt)
	if not dry(mill_position): return 0.0
	if person.get("mill_cargo",false):
		person.mill_cargo = false
		person.actor.set_carrying(false)
		saw_input = true
	person.actor.orient(mill_position-person.actor.position)
	person.actor.activity = "build"
	saw_progress += dt
	if saw_progress>=SAW_TIME:
		saw_progress=0.0
		saw_input=false
		planks += PLANKS_PER_LOG
		village.commerce.claim(person,2)
	return 0.0

func take_board() -> bool:
	if planks<1 or not dry(mill_position): return false
	planks -= 1
	return true

func sync_visuals() -> void:
	var stock := Vector4i(village.timber,planks,floori(village.food),field_food)
	if stock==last_stock and saw_input==last_saw_input and farm.preserved==last_preserved: return
	last_stock=stock
	last_saw_input=saw_input
	last_preserved=farm.preserved
	mill_log.visible = saw_input
	var counts := {"logs":village.timber,"boards":planks,"food":ceili(village.food/13.0),"crops":field_food}
	for key in piles:
		for i in piles[key].size():
			piles[key][i].visible = i<counts[key]
	var pile_index := clampi(floori(float(village.timber-3)/2.0),0,3) if village.timber>=3 else -1
	var has_art := false
	for i in range(illustrated_log_piles.size()):
		var art := illustrated_log_piles[i]
		if is_instance_valid(art):
			art.visible = i==pile_index
			has_art = has_art or art.visible
	if has_art:
		for item in piles["logs"]: item.hide()
	set_sign("depot","Depósito · %d toras" % village.timber)
	set_sign("mill","Serraria · %d tábuas%s" % [planks," · serrando" if saw_input else ""])
	set_sign("granary","Celeiro · %d frescas · %d em conserva" % [floori(village.food),farm.preserved])
	sync_field()

func set_sign(key: String, text: String) -> void:
	if signs[key].text!=text: signs[key].text=text
