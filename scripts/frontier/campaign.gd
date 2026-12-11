extends Node3D

const Works = preload("res://scripts/frontier/works.gd")
const Goals = preload("res://scripts/life/goals.gd")
const Chronicle = preload("res://scripts/life/chronicle.gd")
const Talk = preload("res://scripts/life/conversation.gd")
const Items = preload("res://scripts/inventory/item_catalog.gd")
const PlayerProfile = preload("res://scripts/life/player_profile.gd")
const Profile = preload("res://scripts/life/profile.gd")
const Survival = preload("res://scripts/player_survival.gd")
const STARTING_NAMES := ["Grupo dos Salgueiros","Grupo das Pedras","Acampamento de viagem","Abrigo de passagem"]
const MAX_EVENTS := 96
const RESOURCES := ["food","water","wood","stone","coins","goods"]
var world
var terrain
var works := Works.new()
var camps: Array[Dictionary] = []
var journal: Array[Dictionary] = []
var player_camp := -1
var last_day := -1
var placement := ""
var first := Vector2.INF
var player_work := -1
var panel: Control
var hunt_cache: Dictionary = {}

static func beginning(ground) -> Vector2:
	var candidates: Array[Vector2] = []
	for radius in [63.0,70.0,77.0,84.0,91.0]:
		for i in range(24):
			var p: Vector2 = ground.lake + Vector2.from_angle(i*TAU/24.0)*radius
			if p.distance_to(Vector2(512,533)) > 118.0 or ground.depth(p.x,p.y) > .04:
				continue
			if not water_bank(ground,p,20.0).is_finite():
				continue
			var h: float = ground.height(p.x,p.y)
			if absf(ground.height(p.x+3.0,p.y)-h) < 1.25 and absf(ground.height(p.x,p.y+3.0)-h) < 1.25:
				candidates.append(p)
	if candidates.is_empty():
		for r in [8.0,18.0,30.0,44.0,64.0]:
			for i in range(24):
				var p: Vector2 = Vector2(512,533) + Vector2.from_angle(i*TAU/24.0)*float(r)
				if ground.depth(p.x,p.y) <= .05:
					return p
		return Vector2(512,533)
	candidates.sort_custom(func(a: Vector2,b: Vector2):
		return a.distance_squared_to(Vector2(512,533)) < b.distance_squared_to(Vector2(512,533)))
	return candidates[0]

static func water_bank(ground, origin: Vector2, limit: float = 48.0) -> Vector2:
	for radius in [0.0,3.0,6.0,10.0,16.0,22.0,32.0,46.0,58.0]:
		if radius > limit:
			break
		var samples := 1 if radius == 0.0 else 24
		for i in range(samples):
			var p: Vector2 = origin + Vector2.from_angle(float(i)*TAU/samples)*float(radius)
			if not Works.on_map(p) or ground.depth(p.x,p.y) > .08:
				continue
			for sector in range(8):
				var wet: Vector2 = p + Vector2.from_angle(sector*TAU/8.0)*3.3
				if ground.depth(wet.x,wet.y) > .28 and ground.sample(ground.factors,wet.x,wet.y) >= .65:
					return p
	return Vector2.INF

func setup(game) -> void:
	world = game
	terrain = game.terrain
	add_child(works)
	works.terrain = terrain

func seed_residents(village) -> void:
	var origin := Vector2(village.center.x,village.center.z)
	for i in range(4):
		var size := 3 if i < 2 else 1
		var center := camp_spot(origin,i)
		var camp := new_camp(STARTING_NAMES[i],center)
		for member in range(size):
			var id: int = village.people.size()
			village.add_person(25.0+float(id*3%24),id%2,"morador")
			var person: Dictionary = village.people[-1]
			person["camp"] = camp.id
			Talk.seed(person, village.rng)
			person.hunger = 27.0 + id * 1.75
			person.thirst = 31.0 + id * 1.8
			var spot := center + Vector2.from_angle(float(member)*2.39996)*float(member)*1.2
			person.actor.position = dry_position(spot,center)
			person.home = person.actor.position
			person.goal = person.home
			Goals.choose_ambition(person)
		if size > 1 and i == 0:
			village.pair(village.people.size()-3,village.people.size()-2)
	note("início",-1,"Você chegou sem moradia. Pequenos grupos e viajantes procuram água, alimento e terreno seco.")

func camp_spot(origin: Vector2, index: int) -> Vector2:
	var best := Vector2.INF
	var score := -INF
	for radius in ([15.0,22.0,29.0] if index < 2 else [35.0,43.0,55.0,67.0]):
		for i in range(22):
			var turn := i*TAU/22.0 + index*1.87
			var point := origin + Vector2.from_angle(turn)*float(radius)
			if not Works.on_map(point) or terrain.depth(point.x,point.y) > .05:
				continue
			if camps.any(func(c): return point.distance_to(c.center) < 19.0):
				continue
			var h: float = terrain.height(point.x,point.y)
			var rough := absf(terrain.height(point.x+2.0,point.y)-h)+absf(terrain.height(point.x,point.y+2.0)-h)
			var rank: float = -rough*8.0 + rand_at(point,index)*3.0
			if rank <= score or not water_bank(terrain,point,32.0).is_finite():
				continue
			best = point
			score = rank
	if best.is_finite():
		return best
	var fallback := dry_position(origin + Vector2.from_angle(index*2.1)*(13.0+index*12.0),origin)
	return Vector2(fallback.x,fallback.z)

func dry_position(near: Vector2, fallback: Vector2) -> Vector3:
	for radius in [0.0,1.0,2.8,5.0,8.0,15.0]:
		for i in range(12):
			var p := near + Vector2.from_angle(i*TAU/12.0)*float(radius)
			if Works.on_map(p) and terrain.depth(p.x,p.y) < .09:
				return at(p)
	return at(fallback)

func at(point: Vector2) -> Vector3:
	return Vector3(point.x,terrain.height(point.x,point.y),point.y)

func rand_at(point: Vector2, salt: int) -> float:
	return terrain.rand_at(floori(point.x),floori(point.y),int(world.seed_value) + salt*191)

func new_camp(label: String, point: Vector2) -> Dictionary:
	var camp := {"id":camps.size(),"name":label,"center":point,"water_bank":water_bank(terrain,point),
		"forage_at":forage_point(point),"forage":10.0,"stone_left":18.0,"food":0,"water":0,"wood":0,
		"stone":0,"coins":8,"goods":0,"raw_food":0,"last_hunt":-10,"danger":"","detour":Vector2.INF,"leader":-1,"founded":-1,
		"last_trade":-100,"last_move":-100}
	camps.append(camp)
	return camp

func forage_point(center: Vector2) -> Vector2:
	for radius in [6.0,9.0,13.0,19.0,25.0]:
		for i in range(16):
			var point := center + Vector2.from_angle(i*TAU/16.0+rand_at(center,i))*float(radius)
			if Works.on_map(point) and terrain.depth(point.x,point.y) < .04 and terrain.biome(point.x,point.y) in ["field","forest"]:
				if route_clear(center,point):
					return point
	return center

func note(category: String, camp_id: int, text: String) -> void:
	var area: String = camps[camp_id].name if camp_id >= 0 and camp_id < camps.size() else "Campanha"
	journal.append({"day":int(world.day),"type":category,"area":area,"text":text})
	while journal.size() > MAX_EVENTS:
		journal.pop_front()

func diary() -> String:
	var lines: Array[String] = []
	for event in journal.slice(maxi(0,journal.size()-28)):
		lines.push_front("Dia %d · %s\n%s" % [event.day+1,event.area,event.text])
	var profile: Dictionary = world.character_profile
	var ranks := PackedStringArray()
	for skill in PlayerProfile.ATTRIBUTES:
		ranks.append("%s %d" % [PlayerProfile.ATTRIBUTES[skill],world.skill_rank(skill)])
	var identity := "%s · %s\nAmbição: %s\n%s" % [profile.name,PlayerProfile.ORIGINS[profile.origin],PlayerProfile.AMBITIONS[profile.ambition]," · ".join(ranks)]
	if not String(profile.get("biography","")).is_empty():
		identity += "\n"+profile.biography
	lines.push_front(identity)
	return "\n\n".join(lines)

func near_camp(point: Vector2, limit: float = 9.0) -> int:
	var nearest := -1
	for camp in camps:
		var gap: float = point.distance_to(camp.center)
		if gap <= limit:
			limit = gap
			nearest = camp.id
	return nearest

func finished(camp: int, kind: String) -> Array:
	var center: Vector2 = camps[camp].center
	return works.records.filter(func(w): return w.camp == camp and w.kind == kind and w.complete and center.distance_to(w.a) <= 27.0)

func pending(camp: int) -> Dictionary:
	for w in works.records:
		if w.camp == camp and not w.complete:
			return w
	return {}

func population(village, camp_id: int) -> Array:
	return village.people.filter(func(p): return p.alive and p.get("camp",-1)==camp_id)

func shelter_near(point: Vector2) -> Dictionary:
	for w in works.records:
		if w.kind == "shelter" and w.complete and point.distance_to(w.a) < 3.2 and terrain.depth(w.a.x,w.a.y) < .15:
			return w
	return {}

func take_ration(person: Dictionary) -> Vector2:
	var id: int = person.get("camp",-1)
	if id < 0 or id >= camps.size():
		return Vector2.ZERO
	var camp := camps[id]
	var food := 1 if camp.food > 0 else 0
	var water := 1 if camp.water > 0 else 0
	camp.food -= food
	camp.water -= water
	return Vector2(food,water)

func day_start(village, day: int, rain: float) -> void:
	if day <= last_day:
		return
	last_day = day
	village.forest.simulate(16.0)
	for camp in camps:
		var members := population(village,camp.id)
		if members.is_empty():
			continue
		survey_access(camp,members,day)
		var workers: int = members.filter(func(p): return p.age >= 14 and p.health > 30.0).size()
		var water_access: bool = camp.water_bank.is_finite() and via_route(camp.center,camp.water_bank,camp.detour)
		if water_access:
			camp.water = mini(30,camp.water+workers+1)
		elif rain > .52:
			camp.water = mini(30,camp.water+maxi(1,floori(workers*rain)))
		var food_access := via_route(camp.center,camp.forage_at,camp.detour)
		if food_access:
			camp["fiber"] = mini(16, int(camp.get("fiber",0))+maxi(1, workers))
		var regeneration := 1.55+rain*.65
		camp.forage = minf(16.0,camp.forage+regeneration)
		if food_access and workers > 0:
			var gathered := mini(floori(camp.forage),ceili(workers*1.35))
			camp.forage -= gathered
			camp.food = mini(30,camp.food+gathered)
		for garden in finished(camp.id,"garden"):
			if day >= int(garden.get("built_day",garden.day))+2 and terrain.depth(garden.a.x,garden.a.y) <= .10:
				camp.food = mini(30,camp.food+maxi(1,ceili(workers*(.84+rain*.37))))
		if workers > 0:
			work_day(village,camp,members,workers,day)
			provision(camp, members, day)
		for person in members:
			if shelter_near(Vector2(person.home.x,person.home.z)).is_empty():
				var exposure := 9.0 if rain>.48 else 3.0
				person.energy = maxf(28.0, person.energy-exposure)
			else:
				person.energy = minf(100.0,person.energy+17.0)
		review_ambitions(village,camp,members,day)

func provision(camp: Dictionary, members: Array, day: int) -> void:
	if camp.food < members.size()*2 and int(camp.get("last_hunt", -10)) < day:
		var prey := available_prey(camp)
		if not prey.is_empty():
			var hunter: Dictionary = members.filter(func(p): return p.age >= 14 and p.health > 30.0)[0]
			land_hunt(camp, hunter, prey, day)
	advance_craft(camp, members, day)
	var fire := fire_at(camp)
	if fire.is_finite():
		cook(camp, mini(members.size()+1, int(camp.get("raw_food", 0))))
	for person in members:
		if person.age >= 14 and camp.goods > 0 and day%4 == person.id%4 and camp.coins >= 1:
			camp.coins -= 1
			person.money += 1
		elif person.money >= 1 and camp.food <= members.size() and day%3 == person.id%3:
			person.money -= 1
			camp.coins += 1

func craft_gear(person: Dictionary, camp: Dictionary, item: String, field: String) -> bool:
	if person.get(field, false) or not bench_at(camp).is_finite():
		return false
	var cost: Dictionary = Items.RECIPES[item].needs
	var wood := int(cost.get("Madeira", 0))
	var stone := int(cost.get("Pedra", 0))
	var fiber := int(cost.get("Erva", 0))
	if camp.wood < wood or camp.stone < stone or int(camp.get("fiber",0)) < fiber:
		return false
	camp.wood -= wood
	camp.stone -= stone
	camp["fiber"] = int(camp.get("fiber",0))-fiber
	person[field] = true
	return true

func wants_fish(person: Dictionary) -> bool:
	return Profile.trait_value(person, "curiosity") > .62 or person.career == "pescador"

func advance_craft(camp: Dictionary, members: Array, day: int) -> void:
	if not bench_at(camp).is_finite():
		return
	var workers := members.filter(func(p): return p.age >= 14 and p.health > 30.0)
	if workers.is_empty():
		return
	var worker: Dictionary = workers[day%workers.size()]
	if camp.stone == 0 and camp.stone_left >= 1.0:
		camp.stone += 1
		camp.stone_left -= 1.0
	craft_gear(worker, camp, "Machado de lenhador", "axe")
	var homes := finished(camp.id, "shelter")
	for home in homes:
		if not home.get("bed",false) and craft_gear(worker, camp, "Cama de madeira", "made_bed"):
			home["bed"] = true
			worker.erase("made_bed")
			works.refresh_model(home)
			break
	var fishers := workers.filter(wants_fish)
	if fishers.is_empty() or not camp.water_bank.is_finite():
		return
	var fisher: Dictionary = fishers[day%fishers.size()]
	craft_gear(fisher, camp, "Vara de pesca", "rod")
	if not fisher.get("rod",false) or not finished(camp.id,"boat").is_empty() or not pending(camp.id).is_empty():
		return
	var bank: Vector2 = camp.water_bank
	var recipe: Dictionary = Items.RECIPES["Barco de pesca"].needs
	if camp.wood < recipe.Madeira or int(camp.get("fiber",0)) < recipe.Erva:
		bring_timber(world.society, camp)
	elif safe_work("boat",bank,bank).is_empty():
		camp.wood -= recipe.Madeira
		camp.fiber -= recipe.Erva
		works.order("boat",bank,bank,camp.id,day,true)

func warm_fire(work: Dictionary, point: Vector2) -> bool:
	return work.kind == "fire" and work.complete and point.distance_to(work.a) <= 3.0 and terrain.depth(work.a.x,work.a.y) < .08

func covered(point: Vector2) -> bool:
	var shelter := shelter_near(point)
	if shelter.is_empty():
		return false
	var offset: Vector2 = (point-Vector2(shelter.a)).abs()
	return offset.x < 1.24 and offset.y < 1.12

func bench_at(camp: Dictionary) -> Vector2:
	for job in finished(camp.id, "bench") + finished(camp.id, "workshop"):
		if terrain.depth(job.a.x,job.a.y) < .08:
			return job.a
	return Vector2.INF

func fire_at(camp: Dictionary) -> Vector2:
	for fire in finished(camp.id, "fire"):
		if terrain.depth(fire.a.x, fire.a.y) < .08 and via_route(camp.center, fire.a, camp.detour):
			return fire.a
	return Vector2.INF

func available_prey(camp: Dictionary) -> Dictionary:
	if world.continent == null:
		return {}
	var now := Time.get_ticks_msec()
	var cached: Dictionary = hunt_cache.get(camp.id, {})
	if cached.get("day", -1) == world.day and int(cached.expires) > now:
		return cached.prey
	var prey: Dictionary = world.continent.ecosystem.prey_near(camp.center, 49.0,
		func(a: Vector2, b: Vector2): return via_route(a, b, camp.detour))
	hunt_cache[camp.id] = {"day": world.day, "expires": now+850, "prey": prey}
	return prey

func land_hunt(camp: Dictionary, hunter: Dictionary, prey: Dictionary, day: int) -> void:
	hunt_cache.erase(camp.id)
	var portions: int = world.continent.ecosystem.take_prey(prey)
	if portions <= 0:
		return
	camp.last_hunt = day
	camp.raw_food = mini(18, int(camp.get("raw_food", 0))+portions)
	hunter.camp_help = int(hunter.get("camp_help", 0))+1
	note("caça", camp.id, "%s trouxe %s para o acampamento." % [hunter.name, String(prey.name).to_lower()])

func cook(camp: Dictionary, amount: int) -> void:
	var used := mini(amount, mini(30-int(camp.food), int(camp.get("raw_food", 0))))
	if used <= 0:
		return
	camp.raw_food -= used
	camp.food += used
	note("refeição", camp.id, "O grupo preparou %d porções na fogueira." % used)

func work_day(village, camp: Dictionary, members: Array, workers: int, day: int) -> void:
	var project := pending(camp.id)
	if project.is_empty():
		propose(camp,members,day)
		project = pending(camp.id)
	if project.is_empty():
		return
	if not project.supplied:
		if camp.wood < project.wood:
			bring_timber(village,camp)
		if camp.stone < project.stone and camp.stone_left > 0:
			camp.stone += 1
			camp.stone_left -= 1.0
		fund_project(project,camp)
		return
	if not project.delivered:
		if via_route(camp.center,project.a,camp.detour):
			project.delivered = true
			note("obra",camp.id,"Os materiais chegaram ao local de %s." % Works.TYPES[project.kind].name.to_lower())
		return
	if not via_route(camp.center,project.a,camp.detour):
		return
	var labor := .65+workers*.47
	if works.advance(project,labor):
		complete_work(project,day)

func bring_timber(village,camp: Dictionary) -> void:
	var origin := at(camp.center)
	if not population(village,camp.id).any(func(p): return p.get("axe",false)):
		# Offscreen gathering represents loose dry wood, never a felled tree.
		camp.wood += 2
		return
	var forest = village.forest
	var lumber: Array[Dictionary] = []
	for id in forest.nearby_ids(camp.center, 51.0):
		var tree: Dictionary = forest.records[id]
		if tree.state in ["alive", "fallen"]:
			lumber.append(tree)
	lumber.sort_custom(func(a, b):
		return (Vector2(a.x,a.z).distance_squared_to(camp.center) - (400.0 if a.state == "fallen" else 0.0)) < (Vector2(b.x,b.z).distance_squared_to(camp.center) - (400.0 if b.state == "fallen" else 0.0)))
	for tree in lumber:
		var position: Vector3 = forest.log_point(tree) if tree.state == "fallen" else Vector3(tree.x, 0, tree.z)
		if not via_route(camp.center, Vector2(position.x,position.z), camp.detour):
			continue
		if tree.state == "fallen":
			camp.wood += forest.take_log(tree)
		else:
			forest.cut(tree, origin)
		return
	camp.wood += 2

func fund_project(project: Dictionary, camp: Dictionary) -> void:
	if project.supplied or camp.wood < project.wood or camp.stone < project.stone:
		return
	camp.wood -= project.wood
	camp.stone -= project.stone
	project.supplied = true

func propose(camp: Dictionary, members: Array, day: int) -> void:
	if works.records.size() >= Works.MAX_WORKS-6:
		return
	var shelters := finished(camp.id,"shelter")
	var gardens := finished(camp.id,"garden")
	var kind := ""
	if finished(camp.id,"bench").is_empty():
		kind = "bench"
	elif finished(camp.id,"fire").is_empty() and world.temperature() < 14.0:
		kind = "fire"
	elif shelters.size()*2 < members.size():
		kind = "shelter"
	elif finished(camp.id,"fire").is_empty():
		kind = "fire"
	elif gardens.is_empty():
		kind = "garden"
	elif camp.danger != "" and finished(camp.id,"bridge").is_empty() and camp.water_bank.is_finite():
		propose_crossing(camp,day)
		if not pending(camp.id).is_empty():
			return
	if kind.is_empty() and members.size()>1 and finished(camp.id,"road").is_empty():
		if propose_path(camp,day):
			return
	if kind.is_empty() and members.size()>1 and finished(camp.id,"workshop").is_empty():
		for person in members:
			if Goals.choose_ambition(person) != "enterprise" or person.money < 4.0:
				continue
			var site := find_plot(camp,"workshop")
			if site.is_finite():
				person.money -= 4.0
				camp.coins += 4
				var job := works.order("workshop",site,site,camp.id,day,false)
				job["investor"] = person.id
				note("ambição",camp.id,"%s investiu as próprias moedas numa oficina." % person.name)
				return
	if kind.is_empty() and gardens.size() < 2 and camp.food <= members.size():
		kind = "garden"
	if not kind.is_empty():
		var site := find_plot(camp,kind)
		if site.is_finite():
			works.order(kind,site,site,camp.id,day,false)
			note("obra",camp.id,"Os moradores marcaram o terreno para %s." % Works.TYPES[kind].name.to_lower())

func propose_path(camp: Dictionary, day: int) -> bool:
	var center: Vector2 = camp.center
	for target: Vector2 in [camp.forage_at,camp.water_bank]:
		if not target.is_finite() or center.distance_to(target) < 4.7:
			continue
		var direct := center.direction_to(target)
		var side := direct.orthogonal()
		for offset in [0.0,1.6,-1.6,3.4,-3.4,5.2,-5.2]:
			for entry in [1.8,3.8,5.8]:
				var a := center + direct*float(entry) + side*float(offset)
				if not route_clear(center,a):
					continue
				for turn in [0.0,.30,-.30,.64,-.64]:
					for length in [8.5,6.0,4.0]:
						var b := a+direct.rotated(float(turn))*float(length)
						if safe_work("road",a,b).is_empty():
							works.order("road",a,b,camp.id,day,false)
							note("obra",camp.id,"O grupo escolheu uma rota seca e vai preparar o terreno para a nova trilha.")
							return true
	return false

func find_plot(camp: Dictionary, kind: String) -> Vector2:
	for radius in [4.2,7.0,10.2,14.0]:
		for i in range(14):
			var point: Vector2 = camp.center + Vector2.from_angle(i*TAU/14.0+camp.id*1.72)*float(radius)
			if safe_work(kind,point,point).is_empty() and route_clear(camp.center,point):
				return point
	return Vector2.INF

func safe_work(kind: String, a: Vector2, b: Vector2) -> String:
	var error := works.inspect(kind,a,b)
	if not error.is_empty():
		return error
	var origin := at(a)
	if kind not in ["road","bridge"] and not world.forest.nearest(origin,2.9).is_empty():
		return "Corte a árvore ou escolha outro terreno."
	if kind in ["road","bridge"]:
		for i in range(7):
			if not world.forest.nearest(at(a.lerp(b,float(i)/6.0)),1.10).is_empty():
				return "Uma árvore ocupa o traçado."
	return ""

func propose_crossing(camp: Dictionary, day: int) -> void:
	var a: Vector2 = camp.center
	var b: Vector2 = camp.water_bank
	for i in range(1,8):
		var entry := a.lerp(b,i/10.0)
		for j in range(i+1,11):
			var exit := a.lerp(b,j/10.0)
			if entry.distance_to(exit)>31.0:
				break
			if safe_work("bridge",entry,exit).is_empty():
				works.order("bridge",entry,exit,camp.id,day,false)
				note("obra",camp.id,"Uma ponte foi proposta para recuperar o acesso à água.")
				return

func complete_work(work: Dictionary, day: int) -> void:
	work["built_day"] = day
	world.society.walking_routes.active.clear()
	world.flora.invalidate()
	note("construção",work.camp,"Obra concluída · %s." % Works.TYPES[work.kind].name)
	if work.camp < 0:
		return
	var camp := camps[int(work.camp)]
	if work.kind == "shelter":
		if camp.founded < 0:
			camp.founded = day
			note("povoado",camp.id,"O primeiro abrigo deu ao grupo um lugar para ficar.")
		var members := population(world.society,camp.id)
		var occupancy := {}
		var assigned := 0
		for person in members:
			var previous := shelter_near(Vector2(person.home.x, person.home.z))
			if not previous.is_empty() and int(occupancy.get(previous.id, 0)) < 2:
				occupancy[previous.id] = int(occupancy.get(previous.id, 0))+1
				continue
			if assigned >= 2:
				continue
			person.home = at(Vector2(work.a) + Vector2(.45+assigned*.34, .63))
			person.decision_wait = 0.0
			assigned += 1
			if Goals.choose_ambition(person) == "family":
				Goals.advance_ambition(person,1.0,day)
				Chronicle.record(person,day,"moradia","Instalou-se num abrigo perto do grupo.")
	if work.get("investor",-1) >= 0 and work.investor < world.society.people.size():
		Goals.advance_ambition(world.society.people[work.investor],1.0,day)

func route_clear(a: Vector2, b: Vector2) -> bool:
	var steps := maxi(2,ceili(a.distance_to(b)/2.1))
	for i in range(1,steps+1):
		var point := a.lerp(b,float(i)/steps)
		if terrain.walking_depth(point.x,point.y) > .25:
			return false
	return true

func via_route(a: Vector2,b: Vector2,detour: Vector2) -> bool:
	return b.is_finite() and (route_clear(a,b) or (detour.is_finite() and route_clear(a,detour) and route_clear(detour,b)))

func survey_access(camp: Dictionary, members: Array, day: int) -> void:
	if not camp.water_bank.is_finite() or terrain.depth(camp.water_bank.x,camp.water_bank.y) > .18:
		camp.water_bank = water_bank(terrain,camp.center,52.0)
	var home_flood: bool = terrain.depth(camp.center.x,camp.center.y) > .20
	var food_ok := route_clear(camp.center,camp.forage_at)
	var water_ok: bool = camp.water_bank.is_finite() and route_clear(camp.center,camp.water_bank)
	var old: String = camp.danger
	var danger := "alagamento" if home_flood else ("acesso à coleta" if not food_ok else ("acesso à água" if not water_ok else ""))
	var detour := Vector2.INF
	if not danger.is_empty() and not home_flood:
		var goal: Vector2 = camp.forage_at if not food_ok else camp.water_bank
		if goal.is_finite():
			var midpoint: Vector2 = (camp.center+goal)*.5
			var normal: Vector2 = (goal-Vector2(camp.center)).normalized().orthogonal()
			for side in [1.0,-1.0,2.0,-2.0,3.0,-3.0]:
				var exit := midpoint+normal*float(side)*5.0
				if Works.on_map(exit) and route_clear(camp.center,exit) and route_clear(exit,goal):
					detour = exit
					break
	camp.detour = detour
	camp.danger = danger
	if danger != old:
		if danger.is_empty():
			note("recuperação",camp.id,"O acesso aos suprimentos voltou a funcionar.")
		else:
			var response := " Encontraram um desvio por terra seca." if detour.is_finite() else " Procuram uma alternativa."
			note("crise",camp.id,("A água invadiu o acampamento." if home_flood else "A rota de %s ficou interrompida." % danger)+response)
	if home_flood and day-int(camp.last_move)>2:
		relocate(camp,members,day)
	elif not danger.is_empty() and not detour.is_finite() and (camp.food < members.size() or camp.water < members.size()) and day-int(camp.last_trade)>1:
		for other in camps:
			if other.id == camp.id or other.food < 4 or not route_clear(camp.center,other.center):
				continue
			if camp.coins < 2:
				break
			camp.coins -= 2
			other.coins += 2
			other.food -= 2
			camp.food += 2
			camp.last_trade = day
			note("socorro",camp.id,"Comprou comida de %s enquanto a rota normal estava interrompida." % other.name)
			break

func relocate(camp: Dictionary, members: Array, day: int) -> void:
	var point: Vector2 = camp.center
	var chosen := Vector2.INF
	for i in range(24):
		var candidate := point+Vector2.from_angle(i*TAU/24.0)*float(9+i%4*4)
		if Works.on_map(candidate) and terrain.depth(candidate.x,candidate.y)<=.04 and water_bank(terrain,candidate,28.0).is_finite():
			chosen = candidate
			break
	if not chosen.is_finite():
		return
	camp.center = chosen
	camp.water_bank = water_bank(terrain,chosen)
	camp.forage_at = forage_point(chosen)
	camp.last_move = day
	note("migração",camp.id,"O grupo abandonou a área inundada e estabeleceu um refúgio em terreno seco.")
	for person in members:
		person.home = at(chosen)
		person.decision_wait = 0.0
		Chronicle.record(person,day,"enchente","Mudou de acampamento depois da inundação.")

func review_ambitions(village, camp: Dictionary, members: Array, day: int) -> void:
	for person in members:
		var motivation := Goals.choose_ambition(person)
		if motivation == "family":
			var partner: int = person.partner
			if partner >= 0 and partner < village.people.size() and village.people[partner].alive:
				var mate: Dictionary = village.people[partner]
				if not shelter_near(Vector2(mate.home.x,mate.home.z)).is_empty() and mate.home.distance_to(person.home) > 5.0:
					person.home = mate.home
					person.camp = mate.get("camp",camp.id)
					person.decision_wait = 0.0
					Goals.advance_ambition(person,1.0,day)
					Chronicle.record(person,day,"família","Mudou-se para perto do companheiro.")
		elif motivation == "enterprise" and not finished(camp.id,"workshop").is_empty():
			if camp.wood <= 0 and day%2 == person.id%2:
				bring_timber(village,camp)
			elif camp.wood > 0 and camp.goods < 12:
				camp.wood -= 1
				camp.goods += 2
			if camp.goods >= 2 and day-int(camp.last_trade) >= 3:
				trade_workshop(person,camp,day)
	if day % 3 != 0 or members.size() < 2:
		return
	var scores := members.filter(func(p): return p.age >= 18)
	if scores.is_empty():
		return
	scores.sort_custom(func(a,b): return support(village,a,members) > support(village,b,members))
	var leader: Dictionary = scores[0]
	if camp.leader == leader.id:
		return
	camp.leader = leader.id
	if Goals.choose_ambition(leader) == "leadership":
		Goals.advance_ambition(leader,1.0,day)
	note("liderança",camp.id,"%s conquistou o apoio do grupo." % leader.name)

func support(village, person: Dictionary, members: Array) -> float:
	var score := float(person.get("camp_help",0))*3.0 + (5.0 if Goals.choose_ambition(person)=="leadership" else 0.0)
	for other in members:
		if other.id != person.id:
			score += maxf(-20.0,float(village.relations.get(village.relation_key(person.id,other.id),0.0)))*.35
	return score

func trade_workshop(person: Dictionary, camp: Dictionary, day: int) -> void:
	for other in camps:
		if other.id==camp.id or other.coins < 4 or (other.goods>=camp.goods and other.food<5):
			continue
		if not route_clear(camp.center,other.center):
			continue
		other.coins -= 4
		camp.coins += 2
		person.money += 2.0
		other.goods += 2
		camp.goods -= 2
		camp.last_trade = day
		Goals.advance_ambition(person,1.0,day)
		note("comércio",camp.id,"%s vendeu ferramentas da oficina para %s." % [person.name,other.name])
		return

func decide(person: Dictionary, village, hour: float, observer: Vector3, storm: float) -> Dictionary:
	var camp := camps[clampi(int(person.get("camp",0)),0,camps.size()-1)]
	var night := hour < 5.5 or hour >= 21.0
	var mind = village.mind
	var decision := {"task":"frontier_rest","target":-1,"score":20.0,"reason":"Quero ficar perto do meu acampamento."}
	var courage := Profile.trait_value(person,"courage")
	var curiosity := Profile.trait_value(person,"curiosity")
	var sleepiness := float(person.get("sleepiness", 0.0))
	var apparent: float = world.temperature()-float(person.actor.wetness)*8.0
	if night and sleepiness > 38.0 or storm > .83 or person.energy < 43.0 or sleepiness > 77.0:
		mind.offer(decision,"frontier_rest",83.0,"Preciso descansar ou me abrigar.")
	if apparent < 12.0 and fire_at(camp).is_finite():
		mind.offer(decision, "frontier_warm", 79.0+(12.0-apparent)*1.2, "Preciso me secar perto da fogueira.")
	if apparent > 34.0 and person.get("cooled",0.0) <= 0.0 and camp.water_bank.is_finite():
		mind.offer(decision, "frontier_cool", 78.0+(apparent-34.0)*1.6, "Vou me refrescar à beira da água.")
	if person.thirst > 36.0 and camp.water > 0:
		mind.offer(decision,"frontier_drink",94.0,"Preciso usar a reserva de água do grupo.")
	if person.hunger > 44.0 and camp.food > 0:
		mind.offer(decision,"frontier_meal",92.0,"Preciso me alimentar antes de continuar.")
	if person.get("cargo",0)>0:
		mind.offer(decision,"haul_logs",93.0,"Vou levar as toras ao meu grupo.")
	if not night and person.age >= 14:
		if storm > .48 and covered(Vector2(person.home.x,person.home.z)):
			mind.offer(decision,"frontier_rest",64.0+float(person.actor.wetness)*26.0,"Quero me proteger da chuva.")
		if camp.water_bank.is_finite() and camp.water < 5 and via_route(camp.center,camp.water_bank,camp.detour):
			mind.offer(decision,"frontier_water",44.0+float(person.thirst)*.62+(1.0-curiosity)*8.0,"Vou buscar água doce na margem.")
		if camp.food < 6 and camp.forage >= 1.0 and via_route(camp.center,camp.forage_at,camp.detour):
			mind.offer(decision,"frontier_food",42.0+float(person.hunger)*.54+(1.0-courage)*16.0,"Quero colher alimento para o acampamento.")
		if camp.food < 10 and camp.get("raw_food", 0) > 0 and fire_at(camp).is_finite():
			mind.offer(decision, "frontier_cook", 66.0, "Vou preparar a caça na fogueira.")
		if camp.food < 5 and camp.get("raw_food", 0) < 5 and camp.get("last_hunt", -10) < village.day and not available_prey(camp).is_empty():
			mind.offer(decision, "frontier_hunt", 42.0+float(person.hunger)*.46+courage*19.0, "Vou caçar para repor as reservas.")
		if person.get("rod",false) and camp.water_bank.is_finite() and not finished(camp.id,"boat").is_empty() and camp.food < 8:
			mind.offer(decision, "frontier_fish", 48.0+float(person.hunger)*.48+curiosity*15.0, "Quero pescar com minha vara no barco do grupo.")
		if bench_at(camp).is_finite():
			if not person.get("axe",false) and camp.wood >= 2 and camp.stone >= 1:
				mind.offer(decision,"frontier_axe",45.0+Profile.trait_value(person,"discipline")*17.0,"Vou fabricar meu machado na bancada.")
			if wants_fish(person) and not person.get("rod",false) and camp.wood >= 1 and int(camp.get("fiber",0)) >= 1:
				mind.offer(decision,"frontier_rod",47.0+curiosity*16.0,"Vou fazer uma vara para poder pescar.")
		var work := pending(camp.id)
		if not work.is_empty() and via_route(camp.center,work.a,camp.detour):
			var drive := Goals.choose_ambition(person)
			var boost := 10.0 if (drive == "enterprise" and work.kind == "workshop") or (drive == "family" and work.kind == "shelter") or drive == "leadership" else 0.0
			var crew := population(village,camp.id).filter(func(p): return p.age >= 14 and p.health > 30.0)
			var lead: int = crew[(int(work.id)+village.day)%crew.size()].id if not crew.is_empty() else -1
			if work.supplied and lead == person.id:
				mind.offer(decision,"frontier_build",53.0+boost,"Vou levar materiais ou trabalhar na obra de %s." % Works.TYPES[work.kind].name.to_lower(),work.id)
			elif not work.supplied and camp.wood < work.wood:
				var task_name := "wood" if person.get("axe",false) else "frontier_sticks"
				mind.offer(decision,task_name,42.0+boost+Profile.trait_value(person,"discipline")*15.0,"Vou juntar a madeira que falta.")
		var target := int(person.partner)
		if Goals.choose_ambition(person) == "family" and target>=0 and target < village.people.size() and village.people[target].alive:
			if person.get("last_family_visit",-1)!=village.day:
				mind.offer(decision,"visit_family",44.0,"Quero visitar meu companheiro antes de voltar ao trabalho.",target)
		var attitude := preload("res://scripts/social_memory.gd").attitude(person,village.day)
		if observer.is_finite() and observer.distance_squared_to(person.actor.position)<70.0:
			if attitude.x>=4.0:
				mind.offer(decision,"avoid_player",89.0,"Ainda lembro da ameaça. Vou me afastar.")
			elif attitude.y>=3.0 and person.get("last_thanks",-1)<village.day:
				mind.offer(decision,"thank_player",60.0,"Quero agradecer por ter ajudado nosso grupo.")
		if person.life.last_social_day != village.day:
			for other in population(village,camp.id):
				if other.id!=person.id and other.actor.position.distance_squared_to(person.actor.position)<196.0:
					mind.offer(decision,"socialize",30.0+(100.0-float(person.life.social))*.53+Profile.trait_value(person,"social")*9.0-absf(float(person.personality)*10.0-float(other.get("personality",.5))*10.0),"Quero conversar com "+other.name+".",other.id)
	if decision.task == person.get("blocked_task","") and float(person.get("blocked_until",0.0)) > world.world_time:
		decision = {"task":"frontier_pause","target":-1,"score":25.0,"reason":"A passagem está bloqueada. Vou esperar antes de tentar de novo."}
	return decision

func update_needs(person: Dictionary, dt: float, moved: float) -> void:
	var actor: Node3D = person.actor
	var point := Vector2(actor.position.x,actor.position.z)
	var cooling := maxf(0.0,float(person.get("cooled",0.0))-dt)
	person["cooled"] = cooling
	if actor.get("activity") != "sit":
		person["sleepiness"] = minf(100.0,float(person.get("sleepiness",0.0))+dt*(.067+(.015 if moved > .01 else 0.0)))
	person.hunger = minf(100.0,person.hunger+dt*(.040+(.025 if moved>.01 else 0.0)))
	person.thirst = minf(100.0,person.thirst+dt*(.066+(.048 if moved>.01 else 0.0)))
	var camp := camps[int(person.camp)]
	var near_fire := works.records.any(func(w): return w.camp == camp.id and warm_fire(w,point))
	var apparent: float = world.temperature()-float(actor.get("wetness"))*8.0+(minf(14.0,maxf(0.0,22.0-world.temperature())) if near_fire else 0.0)-(5.0 if cooling > 0.0 else 0.0)
	var harm := (1.0 if person.thirst >= 100.0 else 0.0)+(.4 if person.hunger >= 100.0 else 0.0)
	harm += (.24 if person.get("sleepiness",0.0) >= 100.0 else 0.0)+(.18 if person.energy <= 0.0 else 0.0)
	harm += maxf(0.0,7.0-apparent)*.030+maxf(0.0,apparent-36.0)*.046
	person.health = maxf(0.0,person.health-harm*dt)

func task_move(village, person: Dictionary, dest: Vector2, dt: float, limit: float = .80) -> float:
	var actor: Vector3 = person.actor.position
	var camp := camps[int(person.camp)]
	var point := Vector2(actor.x,actor.z)
	var bend: Vector2 = camp.detour
	var waypoint := dest
	if bend.is_finite() and point.distance_to(bend)>1.6 and not route_clear(point,dest) and route_clear(point,bend):
		waypoint = bend
		limit = .78
	var moved: float = village.move(person,at(waypoint),dt,limit)
	var next := Vector2(person.actor.position.x,person.actor.position.z)
	var gap := next.distance_to(waypoint)
	var best: float = person.get("route_best", INF) if person.get("route_waypoint",Vector2.INF).distance_to(waypoint) < 1.0 else INF
	person["route_waypoint"] = waypoint
	if gap < best-.12:
		person["route_best"] = gap
		person["route_idle"] = 0.0
	else:
		person["route_idle"] = float(person.get("route_idle",0.0))+dt
		if person.route_idle > 6.0:
			person["blocked_task"] = person.task
			person["blocked_until"] = world.world_time+24.0
			person["route_best"] = INF
			person["route_idle"] = 0.0
			village.reconsider(person)
	return moved

func task(village, person: Dictionary, dt: float) -> float:
	var actor = person.actor
	var p: Vector3 = actor.position
	var point := Vector2(p.x,p.z)
	var camp := camps[int(person.camp)]
	var dest: Vector2 = camp.center
	var activity: String = person.task
	match activity:
		"frontier_pause":
			actor.activity = "idle"
			return 0.0
		"frontier_sticks":
			dest = camp.forage_at
			if point.distance_to(dest) > 1.25:
				return task_move(village,person,dest,dt)
			actor.activity = "gather"
			if worked(person, activity, dt, 5.0):
				camp.wood += 1
				return village.reconsider(person)
		"frontier_warm", "frontier_cool":
			dest = fire_at(camp) if activity == "frontier_warm" else camp.water_bank
			if not dest.is_finite():
				return village.reconsider(person)
			if point.distance_to(dest) > 1.35:
				return task_move(village, person, dest, dt, 1.24)
			actor.activity = "sit"
			if activity == "frontier_warm":
				actor.wetness = maxf(0.0,actor.wetness-dt*.14)
			else:
				person["cooled"] = 28.0
			return 0.0
		"frontier_axe", "frontier_rod":
			dest = bench_at(camp)
			if not dest.is_finite():
				return village.reconsider(person)
			if point.distance_to(dest) > 1.36:
				return task_move(village,person,dest,dt,1.23)
			actor.activity = "build"
			if worked(person, activity, dt, 6.0):
				if activity == "frontier_axe":
					craft_gear(person,camp,"Machado de lenhador","axe")
				else:
					craft_gear(person,camp,"Vara de pesca","rod")
				return village.reconsider(person)
		"frontier_fish":
			var boats := finished(camp.id,"boat")
			if boats.is_empty():
				return village.reconsider(person)
			dest = boats[0].a
			if point.distance_to(dest) > 1.45:
				return task_move(village,person,dest,dt,1.3)
			actor.activity = "fish"
			if worked(person, activity, dt, 9.0):
				for angle in range(12):
					var water := dest+Vector2.from_angle(angle*TAU/12.0)*4.0
					if terrain.depth(water.x,water.y) > .4 and not String(world.fish_ecology.catch_at(water)).is_empty():
						camp.raw_food = mini(18,int(camp.get("raw_food",0))+2)
						break
				return village.reconsider(person)
		"frontier_rest":
			dest = Vector2(person.home.x,person.home.z)
			if terrain.depth(dest.x,dest.y)>.16:
				dest=camp.center
			if point.distance_to(dest)>1.35:
				return task_move(village,person,dest,dt,1.15)
			actor.activity = "sit"
			var shelter := shelter_near(point)
			person.energy = minf(100.0,person.energy+dt*(.58 if not shelter.is_empty() else .23))
			person.sleepiness = maxf(0.0,float(person.get("sleepiness",0.0))-dt*(1.4 if shelter.get("bed",false) else .85))
			return 0.0
		"frontier_meal", "frontier_drink":
			if point.distance_to(dest)>1.45:
				return task_move(village,person,dest,dt,1.3)
			if activity == "frontier_meal" and person.hunger >= 44.0 and camp.food > 0:
				camp.food -= 1
				person.hunger = maxf(0.0,person.hunger-30.0)
			if activity == "frontier_drink" and person.thirst >= 36.0 and camp.water > 0:
				camp.water -= 1
				person.thirst = maxf(0.0,person.thirst-36.0)
			return village.reconsider(person)
		"frontier_food", "frontier_water":
			dest = camp.forage_at if activity == "frontier_food" else camp.water_bank
			if not dest.is_finite():
				return village.reconsider(person)
			if point.distance_to(dest)>1.20:
				return task_move(village,person,dest,dt)
			actor.activity = "gather"
			var effort: float = float(person.get("frontier_effort",0.0))+dt
			actor.set_work_pose(at(dest),effort,3.5)
			if effort>=3.5:
				person.frontier_effort = 0.0
				if activity == "frontier_food" and camp.forage>=1.0:
					var amount := mini(2,floori(camp.forage))
					camp.forage -= amount
					camp.food = mini(30,camp.food+amount)
				elif activity=="frontier_water":
					camp.water = mini(30,camp.water+2)
				person.camp_help = int(person.get("camp_help",0))+1
				return village.reconsider(person)
			person.frontier_effort = effort
		"frontier_hunt":
			if camp.get("last_hunt", -10) >= village.day:
				return village.reconsider(person)
			var prey := available_prey(camp)
			if prey.is_empty():
				return village.reconsider(person)
			dest = prey.animal.position
			if point.distance_to(dest) > 2.05:
				return task_move(village, person, dest, dt, 1.85)
			actor.activity = "fight"
			actor.orient(at(dest)-p)
			if !worked(person, activity, dt, 1.6):
				return 0.0
			land_hunt(camp, person, prey, village.day)
			return village.reconsider(person)
		"frontier_cook":
			dest = fire_at(camp)
			if not dest.is_finite() or camp.get("raw_food", 0) == 0:
				return village.reconsider(person)
			if point.distance_to(dest) > 1.48:
				return task_move(village, person, dest, dt, 1.32)
			actor.activity = "gather"
			if !worked(person, activity, dt, 3.0):
				return 0.0
			cook(camp, 3)
			return village.reconsider(person)
		"frontier_build":
			var id := int(person.get("decision_target",-1))
			if id < 0 or id >= works.records.size() or works.records[id].complete:
				actor.set_carrying(false)
				return village.reconsider(person)
			var job: Dictionary = works.records[id]
			if not job.supplied:
				return village.reconsider(person)
			if not job.delivered:
				if int(person.get("material_delivery",-1)) != id:
					if point.distance_to(camp.center)>1.65:
						return task_move(village,person,camp.center,dt,1.50)
					person.material_delivery = id
					actor.set_carrying(true, "board" if job.wood>0 else "food")
				if point.distance_to(job.a)>1.45:
					return task_move(village,person,job.a,dt,1.32)
				job.delivered = true
				person.material_delivery = -1
				actor.set_carrying(false)
				person.camp_help = int(person.get("camp_help",0))+2
				note("obra",camp.id,"%s levou os materiais até a obra." % person.name)
			if point.distance_to(job.a)>1.65:
				return task_move(village,person,job.a,dt,1.52)
			actor.activity = "build"
			actor.orient(at(job.a)-p)
			actor.set_work_pose(at(job.a)+Vector3.UP*.6,0.6,1.1)
			if works.advance(job,dt*.034):
				person.camp_help = int(person.get("camp_help",0))+2
				complete_work(job,world.day)
				return village.reconsider(person)
	return 0.0

func worked(person: Dictionary, task_name: String, dt: float, required: float) -> bool:
	var elapsed := dt
	if person.get("frontier_effort_task", "") == task_name:
		elapsed += float(person.get("frontier_work_effort", 0.0))
	person.frontier_effort_task = task_name
	person.frontier_work_effort = 0.0 if elapsed >= required else elapsed
	return elapsed >= required

func timber_deposit(person: Dictionary) -> Vector3:
	return at(camps[int(person.camp)].center)

func receive_wood(person: Dictionary, count: int) -> void:
	var camp := camps[int(person.camp)]
	camp.wood += count
	person.camp_help = int(person.get("camp_help",0))+count

func begin_placement(kind: String) -> String:
	if not Works.TYPES.has(kind):
		return ""
	placement = kind
	first = Vector2.INF
	player_work = -1
	return "Marque dois pontos no chão. Clique ou aperte E. Esc cancela." if kind in ["road","bridge"] else "Marque o local da obra. Clique no chão ou aperte E. Esc cancela."

func cancel_placement() -> void:
	placement = ""
	first = Vector2.INF

func aiming_point(mouse: bool) -> Vector2:
	var actor: Vector3 = world.player.position
	if mouse:
		var camera: Camera3D = world.camera
		var pos := get_viewport().get_mouse_position()
		var start := camera.project_ray_origin(pos)
		var direction := camera.project_ray_normal(pos)
		var previous := 0.0
		for sample_id in range(1,96):
			var distance := float(sample_id)*2.1
			var point := start+direction*distance
			if point.y <= terrain.height(point.x,point.z):
				for refine in range(8):
					var middle := (previous+distance)*.5
					var candidate := start+direction*middle
					if candidate.y > terrain.height(candidate.x,candidate.z):
						previous=middle
					else:
						distance=middle
				point = start+direction*distance
				return Vector2(point.x,point.z)
			previous = distance
	var step: Vector3 = world.player.facing*2.55
	return Vector2(actor.x+step.x,actor.z+step.z)

func mark(point: Vector2) -> String:
	if placement.is_empty():
		return ""
	var actor: Vector3 = world.player.position
	if point.distance_to(Vector2(actor.x,actor.z))>33.0 or not Works.on_map(point):
		return "Marque um ponto mais perto, dentro do terreno."
	if terrain.depth(point.x,point.y)>.06:
		return "Marque o ponto de apoio em terra seca."
	var linear := placement in ["road","bridge"]
	if linear and not first.is_finite():
		first = point
		return "Primeiro ponto gravado. Marque a outra ponta."
	var a := first if linear else point
	var error := safe_work(placement,a,point)
	if not error.is_empty():
		return error
	var spec: Dictionary = Works.TYPES[placement]
	if placement == "boat":
		return "Fabrique o barco na bancada e posicione pela mochila."
	if int(world.bag.get("Madeira",0)) < int(spec.wood) or int(world.bag.get("Pedra",0)) < int(spec.stone):
		return "Separe %d madeira e %d pedra antes de marcar a obra." % [spec.wood,spec.stone]
	var camp_id := near_camp(a,8.0)
	if camp_id < 0:
		camp_id = player_camp if player_camp>=0 and a.distance_to(camps[player_camp].center)<28.0 else -1
	var work := works.order(placement,a,point,camp_id,world.day,true)
	remove_item("Madeira",work.wood)
	remove_item("Pedra",work.stone)
	work["player"] = true
	note("obra",camp_id,"Você marcou o terreno para %s e entregou os materiais." % spec.name.to_lower())
	cancel_placement()
	return "%s marcada. Aproxime-se e use E para trabalhar." % spec.name

func remove_item(key: String, amount: int) -> void:
	if amount == 0:
		return
	var total := int(world.bag.get(key,0))-amount
	if total <= 0:
		world.bag.erase(key)
	else:
		world.bag[key]=total

func begin_labor() -> bool:
	var pos: Vector3 = world.player.position
	var point := Vector2(pos.x,pos.z)
	var nearest := 2.85
	var selected: Dictionary = {}
	for w in works.records:
		if w.complete:
			continue
		var gap: float = point.distance_to(w.a)
		if gap < nearest:
			selected = w
			nearest = gap
	if selected.is_empty():
		return false
	if not selected.delivered:
		world.status.text = "A obra está esperando a entrega de materiais."
		return true
	player_work = -1 if player_work==selected.id else selected.id
	world.status.text = "Trabalhando na obra. Mova-se ou use E para parar." if player_work >= 0 else "Trabalho interrompido."
	return true

func update_player(dt: float, traveled: float) -> void:
	if player_work < 0:
		return
	if world.survival.energy < 1.4:
		player_work = -1
		world.status.text = "Você está cansado. Descanse antes de retomar a obra."
		return
	var work: Dictionary = works.records[player_work]
	var p: Vector3 = world.player.position
	if work.complete or traveled>.012 or world.action!="" or world.body_actions.state!="" or p.distance_to(at(work.a)) > 3.6:
		player_work = -1
		return
	world.player.activity = "build"
	world.survival.energy = maxf(0.0,world.survival.energy-dt*.62)
	world.player.orient(at(work.a)-p)
	world.player.set_work_pose(at(work.a)+Vector3.UP*.55,.58,1.1)
	if works.advance(work,dt*.14*(1.0+.10*world.skill_rank("craft"))):
		world.record_practice("craft")
		if work.kind=="shelter" and work.camp<0:
			var camp := new_camp("Seu acampamento",work.a)
			work.camp = camp.id
			player_camp = camp.id
		complete_work(work,world.day)
		world.status.text = "%s finalizada." % Works.TYPES[work.kind].name
		player_work = -1

func rest() -> String:
	var point := player_point()
	if terrain.walking_depth(point.x,point.y) > .09:
		return "Procure terra firme para descansar."
	var sheltered := not shelter_near(point).is_empty()
	var overnight: float = 1440.0 - world.clock + 420.0
	var energy: float = world.survival.energy
	var bed: bool = world.furnishings.prop_in_reach("Cama de madeira") or shelter_near(point).get("bed",false)
	var comfort := 1.0 if bed else (.68 if sheltered else .48)
	world.survival.sleep(overnight*comfort)
	if not sheltered:
		world.survival.energy = minf(85.0,energy+42.0)
	world.world_time+=overnight
	world.clock=420.0
	world.advance_day()
	world.update_hud()
	if bed:
		return "Você dormiu na cama e recuperou o sono."
	return "Você descansou no abrigo." if sheltered else "Você dormiu ao relento e recuperou parte da energia."

func player_point() -> Vector2:
	return Vector2(world.player.position.x,world.player.position.z)

func get_allegiance() -> String:
	var id := near_camp(player_point(),12.0)
	if id < 0:
		return "Aproxime-se de um acampamento para pedir acolhida."
	var residents := population(world.society,id)
	if residents.is_empty() and id != player_camp:
		return "O acampamento está vazio."
	for person in residents:
		var attitude := preload("res://scripts/social_memory.gd").attitude(person,world.day)
		if attitude.x>=4.0 and attitude.x>attitude.y*1.4:
			return "%s ainda está receoso por causa de uma ameaça." % person.name
	player_camp = -1 if player_camp==id else id
	var result := "Você voltou a viajar por conta própria." if player_camp<0 else "Você se juntou a %s." % camps[id].name
	note("jogador",id,result)
	return result

func player_trade(action: String) -> String:
	var id := near_camp(player_point(),11.0)
	var market: Dictionary = camps[id] if id>=0 else world.continent.nearby(world.player.position,11.0)
	if market.is_empty():
		return "Aproxime-se de um acampamento ou povoado para trocar."
	var counter := "coins" if id >= 0 else "treasury"
	if action=="sell":
		var item := ""
		var commodity := ""
		var price := 0
		for option in [["Ferramentas","goods",5],["Madeira","wood",2],["Pedra","stone",1]]:
			if int(world.bag.get(option[0],0))>0:
				item = option[0]
				commodity = option[1]
				price = option[2]
				break
		if item.is_empty():
			return "Traga madeira, pedra ou ferramentas para vender."
		if market[counter]<price or market[commodity]>=600:
			return "O povoado não pode comprar esse artigo agora."
		market[counter] -= price
		world.society.sandbox.coins += price
		market[commodity] += 1
		remove_item(item,1)
		note("comércio",id,"Você vendeu %s a %s por %d moedas." % [item.to_lower(),market.name,price])
		return "+%d moedas pela venda." % price
	if action=="help":
		var item := ""
		for candidate in Survival.FOOD:
			if int(world.bag.get(candidate,0))>0:
				item = candidate
				break
		if item.is_empty() or market.food>=600:
			return "Leve comida na mochila para poder doar."
		remove_item(item,1)
		market.food += 1
		world.society.sandbox.spread(world.player.position,"ajuda","Você compartilhou comida com o grupo.",18.0)
		note("ajuda",id,"Você doou alimento a %s." % market.name)
		return "O grupo recebeu sua contribuição."
	var price := maxi(1, int(market.get("food_price",2))) + (1 if market.get("danger","")!="" else 0)
	if market.food<=0:
		return "O estoque de comida está vazio."
	if world.society.sandbox.coins<price:
		return "A porção custa %d moedas." % price
	world.society.sandbox.coins -= price
	market[counter] += price
	market.food -= 1
	world.add_item("Ração de viagem")
	return "Porção comprada por %d moedas." % price

func craft() -> String:
	var point := player_point()
	if not works.records.any(func(w): return w.kind in ["bench","workshop"] and w.complete and point.distance_to(w.a)<3.2):
		return "Aproxime-se de uma oficina pronta para fabricar."
	if int(world.bag.get("Madeira",0))<2 or int(world.bag.get("Pedra",0))<1:
		return "Separe 2 madeira e 1 pedra para fabricar ferramentas."
	remove_item("Madeira",2)
	remove_item("Pedra",1)
	world.add_item("Ferramentas")
	return "Você fabricou ferramentas úteis para trabalhar e negociar."

func harvest() -> bool:
	var point := player_point()
	for work in works.records:
		if work.kind != "garden" or not work.complete or point.distance_to(work.a) >= 2.4:
			continue
		if world.day - int(work.get("harvest_day",work.get("built_day",work.day))) < 2:
			world.status.text = "A horta precisa de dois dias para voltar a produzir."
			return true
		if terrain.depth(work.a.x,work.a.y) > .09:
			world.status.text = "A horta está alagada."
			return true
		work["harvest_day"] = world.day
		world.bag["Hortaliças"] = int(world.bag.get("Hortaliças",0))+2
		world.status.text = "+2 Hortaliças"
		note("colheita",work.camp,"Você colheu alimento na horta.")
		return true
	return false

func record_regional_events() -> void:
	for event in world.continent.politics.history:
		if event.day==world.day and event.kind=="povoado":
			note("continente",-1,event.text)

func snapshot() -> Dictionary:
	return {"version":1,"camps":camps.duplicate(true),"works":works.snapshot(),"journal":journal.duplicate(true),
		"player_camp":player_camp,"last_day":last_day}

func restore(saved: Dictionary) -> void:
	camps.assign(saved.camps.duplicate(true))
	for camp in camps:
		if not camp.has("raw_food"): camp.raw_food = 0
		if not camp.has("last_hunt"): camp.last_hunt = -10
	journal.assign(saved.journal.duplicate(true))
	player_camp = saved.player_camp
	last_day = saved.last_day
	works.restore(saved.works)

static func valid(state) -> bool:
	if not state is Dictionary or state.get("version") != 1 or not Works.valid(state.get("works")):
		return false
	if not state.get("camps") is Array or state.camps.is_empty() or state.camps.size()>24:
		return false
	if not state.get("journal") is Array or state.journal.size()>MAX_EVENTS:
		return false
	if not state.get("last_day") is int or state.last_day < -1 or not state.get("player_camp") is int or state.player_camp<-1 or state.player_camp>=state.camps.size():
		return false
	for i in state.camps.size():
		var camp = state.camps[i]
		if not camp is Dictionary or camp.get("id")!=i or not camp.get("center") is Vector2 or not Works.on_map(camp.center):
			return false
		if not camp.get("name") is String or not camp.get("danger") is String:
			return false
		for key in ["forage_at","water_bank","detour"]:
			if not camp.get(key) is Vector2:
				return false
		for key in RESOURCES + ["leader","founded","last_trade","last_move"]:
			if not camp.get(key) is int:
				return false
		if not camp.get("raw_food", 0) is int or not camp.get("last_hunt", -10) is int:
			return false
		if int(camp.get("raw_food", 0)) not in range(19):
			return false
		for key in ["forage","stone_left"]:
			if not camp.get(key) is float or not is_finite(camp[key]) or camp[key]<0:
				return false
	for work in state.works:
		if work.camp>=state.camps.size():
			return false
	for event in state.journal:
		if not event is Dictionary or not event.get("day") is int:
			return false
		for key in ["type","area","text"]:
			if not event.get(key) is String:
				return false
	return true
