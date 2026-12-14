extends Node3D

const FarmCycle = preload("res://scripts/farm_cycle.gd")
const Geo = preload("res://scripts/geometry.gd")
const Wood = preload("res://scripts/world_wood.gd")
const SurfaceSupport = preload("res://scripts/surface_support.gd")
const WORKBENCH = preload("res://assets/village/workbench.scn")
const BARREL = preload("res://assets/village/barrel.scn")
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
var stock_colliders: Dictionary = {}
var ground_footprints: Array[Rect2] = []
var signs: Dictionary = {}
# A5.1: nós das estações, para o setup poder ser refeito após um restore
# (plano recalculado -> estações mudam de lugar sem duplicar props).
var _station_nodes: Array = []
var mill_log: MeshInstance3D
var sprouts: Array[MeshInstance3D] = []
var last_stock := Vector4i(-1,-1,-1,-1)
var last_saw_input := false
var last_preserved := -1

func setup(society, scattered: bool = false) -> void:
	village = society
	for node in _station_nodes:
		if is_instance_valid(node): node.queue_free()
	_station_nodes.clear()
	sprouts.clear()
	ground_footprints.clear()
	piles.clear()
	stock_colliders.clear()
	signs.clear()
	# A5.1: serviços junto à praça/ruas do plano (antes: offsets fixos que
	# podiam cair no meio de uma encosta ou de uma rua).
	if not scattered and not village.plan.is_empty():
		var services: Dictionary = village.plan.services
		depot_position = station_at(services.depot)
		mill_position = station_at(services.mill)
		granary_position = station_at(services.granary)
		field_position = station_at(services.field)
	else:
		depot_position = station(Vector2(0,5.6))
		mill_position = station(Vector2(4.3,4.5))
		granary_position = station(Vector2(-4.7,-4.4))
		field_position = station(Vector2(0,-17.0))
	if scattered:
		field_food = 0
		return
	var bench := mill_position + Vector3(.85,0,0)
	var platform := place_prop(WORKBENCH, "BancadaDaSerraria", bench, Vector3(1.35,.73,.65))
	_station_nodes.append(platform)
	Geo.box(platform, Vector3(0,.75,0), Vector3(.65,.055,.12), Color("#839097"))
	mill_log = Wood.cylinder(platform, Vector3(0,.865,.14), 1.12, .13, Color("#815c43"), Wood.HORIZONTAL)
	_station_nodes.append(place_prop(BARREL, "BarrilDoCeleiro", granary_position + Vector3(-.90,0,-.80), Vector3(.62,.86,.62)))
	for row in [-1.0,1.0]:
		var plot := field_position + Vector3(row*.9,0,-.8)
		plot.y = village.terrain.height(plot.x,plot.z)
		_station_nodes.append(Geo.box(self,plot+Vector3(0,.05,0),Vector3(.66,.13,2.2),Color("#826144")))
		for i in range(4):
			var start := plot+Vector3(0,.19,-.74+float(i)*.49)
			sprouts.append(Geo.ball(self,start,.16,Color("#5f944c"),6))
			_station_nodes.append(sprouts[-1])
			sprouts[-1].hide()
	for key in ["logs","boards","food","crops"]:
		piles[key] = []
		stock_colliders[key] = []
		var at: Vector3 = {
			"logs": depot_position + Vector3(1.96, 0, 0),
			"boards": mill_position + Vector3(.95, 0, 1.12),
			"food": granary_position + Vector3(1.0, 0, 0),
			"crops": field_position + Vector3(0, 0, -.8),
		}[key]
		var anchor := Node3D.new()
		anchor.name = "Stock_" + key
		add_child(anchor)
		_station_nodes.append(anchor)
		var half := Vector2(.48, .65 if key in ["logs","boards"] else .22)
		var point := Vector2(at.x, at.z)
		if key != "crops":
			remember_ground(point, half)
		anchor.transform = SurfaceSupport.ground_pose(village.terrain, point, half)
		for i in range(8):
			var column := float(i % 3) - 1.0
			var level := floorf(i / 3.0)
			var offset := Vector3(column * .28, .13 + level * .23, 0.0)
			var item: MeshInstance3D
			var collider: StaticBody3D
			match key:
				"logs":
					offset.x += .055 * fposmod(level, 2.0)
					offset.z = sin(float(i) * 9.55) * .055
					var axis := Basis(Vector3.RIGHT, PI * .5)
					var length := 1.18 + .08 * cos(float(i) * 3.0)
					item = Wood.cylinder(anchor, offset, length, .132, Color("#815c43").darkened(float(i % 3) * .055), axis, .94)
					collider = StaticBody3D.new()
					collider.collision_mask = 0
					anchor.add_child(collider)
					Wood.collider(collider, length, .132, axis, offset)
				"boards":
					offset.y = .085 + level * .17
					item = Geo.box(anchor, offset, Vector3(.27,.17,1.10), Color("#bf9361"))
					Geo.pixel_surface(item, Color("#bf9361"), 1)
					collider = Geo.solid(item)
				"food":
					offset.y = .125 + level * .25
					item = Geo.box(anchor, offset, Vector3(.27,.25,.32), Color("#aa865a"))
					Geo.pixel_surface(item, Color("#aa865a"), 1)
					collider = Geo.solid(item)
				_:
					item = Geo.ball(anchor, Vector3((-.9 if i % 2 == 0 else .9),.18,-.9+float(i/2)*.55),.22,Color("#80a04c"),6)
			piles[key].append(item)
			if collider != null:
				collider.collision_layer = 0
				stock_colliders[key].append(collider)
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
		_station_nodes.append(label)
	sync_visuals()

func remember_ground(point: Vector2, half: Vector2) -> void:
	ground_footprints.append(Rect2(point - half, half * 2.0))

func occupies_plant_spot(point: Vector2, clearance: float) -> bool:
	for footprint in ground_footprints:
		if footprint.grow(clearance).has_point(point):
			return true
	return false

func place_prop(scene: PackedScene, prop_name: String, at: Vector3, dimensions: Vector3) -> StaticBody3D:
	var half := Vector2(dimensions.x, dimensions.z) * .5
	var footprint := Vector2(at.x, at.z)
	remember_ground(footprint, half)
	var body := StaticBody3D.new()
	body.name = prop_name
	body.collision_layer = Geo.STRUCTURE_LAYER
	body.collision_mask = 0
	add_child(body)
	body.transform = SurfaceSupport.ground_pose(village.terrain, footprint, half, 0.0, deg_to_rad(18.0))
	var model := scene.instantiate() as Node3D
	body.add_child(model)
	model.scale = dimensions
	var shape := BoxShape3D.new()
	shape.size = dimensions
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = dimensions.y * .5
	body.add_child(collider)
	return body

func station(offset: Vector2) -> Vector3:
	var point: Vector3 = village.center + Vector3(offset.x,0,offset.y)
	point.y = village.terrain.height(point.x,point.z)
	return point

func station_at(point2: Vector2) -> Vector3:
	return Vector3(point2.x, village.terrain.height(point2.x, point2.y), point2.y)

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
	var actor = person.actor
	if not nearby(actor.position, field_position, 1.2):
		person.erase("farm_pick_time")
		return village.move(person, field_position, dt)
	if not dry(field_position) or field_food <= 0:
		person.erase("farm_pick_time")
		return 0.0
	var time := float(person.get("farm_pick_time", 0.0)) + dt
	person.farm_pick_time = time
	actor.orient(field_position - actor.position)
	actor.activity = "gather"
	actor.set_work_pose(field_position + Vector3.UP * .18, time, 1.1)
	if time >= 1.1:
		person.erase("farm_pick_time")
		var amount := mini(LOAD_SIZE, field_food)
		field_food -= amount
		person.food_cargo = amount
		actor.set_carrying(true, "food")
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
	if mill_log == null:
		return
	var stock := Vector4i(village.timber,planks,floori(village.food),field_food)
	if stock==last_stock and saw_input==last_saw_input and farm.preserved==last_preserved: return
	last_stock=stock
	last_saw_input=saw_input
	last_preserved=farm.preserved
	mill_log.visible = saw_input
	var counts := {"logs":village.timber,"boards":planks,"food":ceili(village.food/13.0),"crops":field_food}
	for key in piles:
		for i in piles[key].size():
			piles[key][i].visible = i < counts[key]
			if key != "crops":
				stock_colliders[key][i].set_deferred("collision_layer", Geo.STRUCTURE_LAYER if i < counts[key] else 0)
	set_sign("depot","Depósito · %d toras" % village.timber)
	set_sign("mill","Serraria · %d tábuas%s" % [planks," · serrando" if saw_input else ""])
	set_sign("granary","Celeiro · %d frescas · %d em conserva" % [floori(village.food),farm.preserved])
	sync_field()

func set_sign(key: String, text: String) -> void:
	if signs.has(key) and signs[key].text!=text: signs[key].text=text
