extends Node3D
const Geo = preload("res://scripts/geometry.gd")
const BuildingArt = preload("res://scripts/illustrated_buildings.gd")
const Actor = preload("res://scripts/actor.gd")
const HouseholdTrades = preload("res://scripts/household_trades.gd")
const Council = preload("res://scripts/village_council.gd")
const ResidentMind = preload("res://scripts/resident_mind.gd")
const SocialMemory = preload("res://scripts/social_memory.gd")
const NPCVAT = preload("res://scripts/npc_vat.gd")
const LifeEngine=preload("res://scripts/life/engine.gd")
const LifeNeeds=preload("res://scripts/life/needs.gd")
const LifeGoals=preload("res://scripts/life/goals.gd")
const Chronicle=preload("res://scripts/life/chronicle.gd")
const Teaching=preload("res://scripts/life/teaching.gd")
const NameGenerator=preload("res://scripts/life/name_generator.gd")
const Races=preload("res://scripts/life/races.gd")
const Tiger=preload("res://scripts/ecosystem/tiger.gd")
const DecisionFilter=preload("res://scripts/life/decision_filter.gd")
const LifeRelationships=preload("res://scripts/life/relationships.gd")
const AnimeMateriais = preload("res://assets/biblioteca_3d/anime_materiais.gd")
# A5: wood-pile depots (pilha de madeira) visualize timber stock.
var depot_pile: Node3D
var depot_pile_level := -1
var life:=LifeEngine.new()
const FamilyEngine=preload("res://scripts/family/engine.gd")
const Childhood=preload("res://scripts/family/childhood.gd")
const Education=preload("res://scripts/family/education.gd")
const Household=preload("res://scripts/family/household.gd")
var family:=FamilyEngine.new()
const LivingEconomy=preload("res://scripts/economy/engine.gd")
var commerce:=LivingEconomy.new()
var life_seed:=0
var sandbox = preload("res://scripts/village_sandbox.gd").new(self)
var vat: NPCVAT
var vat_enabled = false
var skinned_residents := false
var pixel_residents := true
var terrain
var forest
var ground_flora
var fish_ecology
var frontier
var community_fish=0
var people: Array = []
var relations: Dictionary = {}
var events: Array[String] = []
var rng = RandomNumberGenerator.new()
const TrailRoutes = preload("res://scripts/trail_routes.gd")
const SurfaceSupport = preload("res://scripts/surface_support.gd")
const Settlement = preload("res://scripts/settlement.gd")
var walking_routes := TrailRoutes.new()
# A5.1: plano do assentamento (praça, ruas, lotes, rotas) derivado do
# terreno; vazio no modo frontier. coherence_report regista a última
# passagem de coerência (relocações de saves antigos, cercas, árvores).
var plan: Dictionary = {}
var coherence_report: Dictionary = {}
var center := Vector3.ZERO
var food = 104.0
var water = 78.0
var medicine = 12.0
var goods = 8.0
var treasury = 150.0
var timber = 0
var births = 0
var deaths = 0
var houses: Array = []
var sites: Array[Dictionary] = []
var council := Council.new()
var mind := ResidentMind.new()
var gossip_clock := 0.0
var player_obstacle := Vector3(INF,0,INF)
var virtual_execution:=false
var economy = preload("res://scripts/village_economy.gd").new()
const BUILD_ROLES = ["Terraplenagem", "Transporte", "Carpintaria", "Escada"]

func depot() -> Vector3:
	return economy.depot_position

var flood_damage_clock=0.0
var flood_debris: Array[Vector3]=[]
var flooded_houses=0
var ruined_houses=0
var day = 0
var society_elapsed = 0.0
var names = ["Ana","Bento","Clara","Davi","Eva","Félix","Helena","Ivo","Lia","Miguel","Nina","Otávio","Rosa"]
# Fase 8 (Fase 1): nomes gerados (nome + sobrenome, sem número) em vez
# da lista fixa de 13. "names" fica só como reserva histórica.
# tribe_key escolhe o sobrenome da tribo ("central" na vila inicial,
# "floresta" na 2ª vila); used_names evita duplicar nome completo.
var tribe_key: String = "central"
var used_names: Dictionary = {}
# Fase 8 (Fase 5): estado do tigre (visitas a cada ~30 dias). Não há
# tigre com corpo no mapa — a visita é um evento abstrato (ver daily()).
var tiger_state: Dictionary = {}

func setup(t: Node3D,f: Node3D,p: Vector3,seed_value: int,enable_vat: bool = true) -> void:
	terrain=t
	tiger_state=Tiger.initial_state()
	forest=f
	center=p
	# A5.1: o plano vem do world (calculado sobre o terreno gerado, antes
	# da floresta); sem plano (testes/frontier), calcula aqui se aplicável.
	plan = terrain.settlement if not terrain.settlement.is_empty() else {}
	if plan.is_empty() and frontier == null and not terrain.from_zero:
		plan = Settlement.plan(terrain, Vector2(center.x, center.z), seed_value)
		terrain.set_settlement(plan)
	life_seed=seed_value
	rng.seed=seed_value+162
	if enable_vat and not pixel_residents and not skinned_residents:
		vat=NPCVAT.new()
		add_child(vat)
		vat_enabled=vat.bake()
		if not vat_enabled:
			push_warning("VAT bake failed; using original NPC rigs.")
			vat.queue_free()
			vat=null
	if frontier != null:
		food = 0.0
		water = 0.0
		medicine = 0.0
		goods = 0.0
		treasury = 0.0
		sandbox.coins = 0
		add_child(economy)
		economy.setup(self,true)
		frontier.seed_residents(self)
		family.daily(self,day)
		return
	var ages=[25,33,41,49,32,35,70,73,22,23,8,15,1]
	var roles = ["lenhador", "lenhador", "lenhador", "desempregado", "agricultor", "agricultor", "morador", "morador", "artesão", "pescador", "morador", "morador", "morador"]
	for i in range(ages.size()):
		var role: String = roles[i]
		add_person(float(ages[i]),i%2,role)
	pair(4,5)
	pair(6,7)
	for i in [10,11,12]: people[i].parents=[4,5]
	people[5].parents=[6,7]
	for i in range(6):
		build_house(i)
		houses[-1].set_meta("owner_id",i)
	for person in people:
		var household: int = person.id if person.partner>=0 or person.parents.is_empty() else person.parents[0]
		var leader: Dictionary = people[household]
		if leader.partner >= 0:
			household = mini(household, leader.partner)
		person.home = household_spot(houses[household % houses.size()],person.id)
	add_child(economy)
	economy.setup(self)
	family.daily(self,day)
	events.append("Comunidade fundada com 13 habitantes.")
	sandbox.elect()

func household_spot(house: Node3D, person_id: int) -> Vector3:
	var door := Geo.doorstep(house)
	var offset := float(posmod(person_id,5)-2)*.87
	var spot := door + house.basis.x*offset + house.basis.z*(.95*float(posmod(person_id/5,3)))
	spot.y = terrain.height(spot.x,spot.z)
	return spot

func safe_position(x: float,z: float) -> Vector3:
	for i in range(30):
		var q=Vector2(clampf(x+rng.randf_range(-5,5),2,1022),clampf(z+rng.randf_range(-5,5),2,1022))
		if terrain.depth(q.x,q.y)<.1: return Vector3(q.x,terrain.height(q.x,q.y),q.y)
	return center

func add_person(age: float,sex: int,career: String,parents: Array = []) -> void:
	var id=people.size()
	var a=Actor.new()
	a.ground_sampler = terrain
	a.foot_floor = foot_height
	add_child(a)
	for attempt in range(20):
		var spot := safe_position(center.x+rng.randf_range(-13,13),center.z+rng.randf_range(-13,13))
		a.position = spot
		var crowded := people.any(func(other): return other.alive and other.actor.position.distance_squared_to(spot)<1.2)
		if not crowded: break
	# Fase 13: raça do morador — filho herda de um dos pais; morador
	# novo sorteia pela tribo (floresta elfo, montanha anão, centro
	# misto). Definida antes do setup para o rig nascer com as
	# proporções da raça.
	var race_id: String
	if parents.is_empty():
		race_id = Races.roll_for_region(rng, tribe_key)
	else:
		var parent_races: Array = []
		for parent_id in parents:
			if parent_id is int and parent_id >= 0 and parent_id < people.size():
				parent_races.append(String(people[parent_id].get("race_id", "human")))
		race_id = Races.inherit(rng, parent_races, tribe_key)
	a.race_id = race_id
	a.setup(false,age,Color.from_hsv(rng.randf(),.43,.65),false)
	# Fase 8 (Fase 1): nome + sobrenome gerados, sem sufixo numérico.
	# Se o nome completo já existe na vila, tenta outro; em último
	# caso diferencia pelo apelido da profissão, nunca por número.
	var full_name: String=NameGenerator.full_name_race(rng,tribe_key,race_id)
	var name_tries: int=0
	while used_names.has(full_name) and name_tries<20:
		full_name=NameGenerator.full_name_race(rng,tribe_key,race_id)
		name_tries+=1
	if used_names.has(full_name):
		full_name=NameGenerator.display_name(full_name,career)
	used_names[full_name]=true
	var p={"id":id,"name":full_name,"race_id":race_id,"age":age,"sex":sex,"career":career,"alive":true,"partner":-1,"parents":parents,"due":-1,"last_birth":-600,"personality":rng.randf(),"vigor":rng.randf(),"education":0.,"hunger":0.,"thirst":0.,"energy":100.,"health":100.,"happiness":65.,"money":20.,"ill":false,"home":a.position,"actor":a,"target":{},"timer":0.,"task":"idle","memory":[],"goal":a.position}
	if frontier != null:
		p["camp"] = people[parents[0]].get("camp",0) if not parents.is_empty() else 0
	life.register(p,life_seed,day)
	family.register(p)
	commerce.register(p)
	if age==0.0: p.money=0.0
	if age==0.0: Chronicle.record(p,day,"nascimento","Nasceu na comunidade.")
	people.append(p)

func relation_key(a: int,b: int) -> String:
	return str(mini(a,b))+":"+str(maxi(a,b))

func pair(a: int,b: int) -> void:
	people[a].partner=b
	people[b].partner=a
	relations[relation_key(a,b)]=65.0
	Chronicle.record(people[a],day,"união","Formou uma união com "+people[b].name,b)
	Chronicle.record(people[b],day,"união","Formou uma união com "+people[a].name,a)

func ancestors(id: int, depth: int = 0) -> Array:
	return family.tree.ancestors(id,people,maxi(1,4-depth))

func kin(a: int,b: int) -> bool:
	return family.tree.kin(a,b,people)

func build_house(i: int) -> void:
	# A5.1: lotes do plano — frente para a rua, ligados à praça. O caminho
	# legado fica como reserva (frontier/sem plano).
	var lots: Array = plan.get("lots", [])
	if i < lots.size():
		var lot: Dictionary = lots[i]
		var pos: Vector2 = lot.pos
		add_house_at(Vector3(pos.x, terrain.height(pos.x, pos.y), pos.y), float(lot.yaw))
		return
	var lane := i / 2
	var side := -1.0 if i % 2 == 0 else 1.0
	var x := center.x + side * (8.5 + (6.5 if lane >= 3 else 0.0))
	var z := center.z + float(lane % 3 - 1) * 10.0
	if lane >= 6:
		z += 25.0
	var yaw := -side * PI * .5
	var ground := find_initial_house_lot(Vector3(x,terrain.height(x,z),z),yaw,i%3)
	add_house_at(ground,yaw)

# Keep the terrain and hydrology unchanged. Prefer dry, gentle lots instead
# of raising an entire building to the top of a steep hillside.
func find_initial_house_lot(desired: Vector3,yaw: float,style: int) -> Vector3:
	var best := desired
	var best_score := INF
	var size := Vector2(Geo.HOUSE_WIDTHS[style],Geo.HOUSE_DEPTHS[style])
	var rotation := Basis(Vector3.UP,yaw)
	for ring in range(13):
		for ix in range(-ring,ring+1):
			for iz in range(-ring,ring+1):
				if maxi(absi(ix),absi(iz))!=ring: continue
				var q := desired+Vector3(float(ix)*2.0,0,float(iz)*2.0)
				if q.x<6.0 or q.x>1018.0 or q.z<6.0 or q.z>1018.0: continue
				if Vector2(q.x-center.x,q.z-center.z).length()<7.0: continue
				if terrain.village_path(q.x,q.z)>.08: continue
				var blocked := false
				for existing in houses:
					if Vector2(q.x-existing.position.x,q.z-existing.position.z).length()<7.0:
						blocked=true
						break
				if blocked: continue
				# Reserve the village service locations before the economy is set up.
				var reserved: Array = [Vector2(0,5.6),Vector2(4.3,4.5),Vector2(-4.7,-4.4),Vector2(0,-17.0)]
				if not plan.is_empty():
					reserved = []
					for key in plan.services:
						reserved.append(Vector2(plan.services[key]) - Vector2(center.x, center.z))
				for offset in reserved:
					if Vector2(q.x-center.x,q.z-center.z).distance_to(offset)<4.5: blocked=true
				if blocked: continue
				var low: float=terrain.height(q.x,q.z)
				var high := low
				var dry: bool = terrain.depth(q.x,q.z)<.05
				for local in [Vector3(-size.x*.5,0,-size.y*.5),Vector3(size.x*.5,0,-size.y*.5),Vector3(-size.x*.5,0,size.y*.5),Vector3(size.x*.5,0,size.y*.5),Vector3(0,0,size.y*.5+1.2)]:
					var pt: Vector3 = q+rotation*local
					var h: float=terrain.height(pt.x,pt.z)
					low=minf(low,h)
					high=maxf(high,h)
					if terrain.depth(pt.x,pt.z)>.05: dry=false
				if not dry: continue
				var rough_score := (high-low)*25.0+Vector2(q.x-desired.x,q.z-desired.z).length()*.55
				if rough_score>best_score+3.0: continue
				var grade := plot(q,yaw,style)
				if grade.depth>.05: continue
				var score: float=(grade.level-grade.low)*25.0+absf(grade.level-grade.approach)*6.0+Vector2(q.x-desired.x,q.z-desired.z).length()*.55
				if score>=best_score: continue
				if not forest.nearest(q,4.5).is_empty(): continue
				best_score=score
				best=Vector3(q.x,terrain.height(q.x,q.z),q.z)
		if best_score<15.0 and ring>=2: break
	if best_score==INF and terrain.depth(desired.x,desired.z)>.08:
		return safe_position(desired.x,desired.z)
	return best

func plot(pos: Vector3, yaw: float, style: int) -> Dictionary:
	var size := Vector2(Geo.HOUSE_WIDTHS[style], Geo.HOUSE_DEPTHS[style])
	var rotation := Basis(Vector3.UP,yaw)
	var high := -INF
	var low := INF
	var depth := 0.0
	for i in range(-5,6):
		for j in range(-5,6):
			var p := pos + rotation * Vector3(i*size.x/10.0,0,j*size.y/10.0)
			var ground: float = terrain.height(p.x,p.z)
			high = maxf(high,ground)
			low = minf(low,ground)
			depth = maxf(depth,terrain.depth(p.x,p.z))
	var length := 1.2
	var approach := high
	for iteration in range(3):
		var entry := pos + rotation * Vector3(0,0,size.y*.5+length)
		approach = terrain.height(entry.x,entry.z)
		depth = maxf(depth,terrain.depth(entry.x,entry.z))
		if iteration < 2:
			length = clampf((high+.12-approach)*2.25,1.2,5.0)
	return {"level":high+.12,"low":low,"depth":depth,"length":length,"approach":approach}

func add_house_at(pos: Vector3, yaw: float = 0.0, style: int = -1, staged: bool = false, saved_grade: Dictionary = {}, saved_art: String = "") -> Node3D:
	var variant := houses.size() % 3 if style < 0 else posmod(style,3)
	var footprint := Vector2(Geo.HOUSE_WIDTHS[variant],Geo.HOUSE_DEPTHS[variant])
	var graded: bool=terrain.prepare_lot(pos,yaw,footprint)
	var grade := plot(pos,yaw,variant) if graded or saved_grade.is_empty() else saved_grade
	var level := SurfaceSupport.area(terrain, Vector2(pos.x, pos.z), footprint * .5, yaw) + .035
	pos.y = maxf(grade.level, level)
	if not terrain.defer_lot_rebuild: terrain.flush_lots()
	var house=Geo.house(self,pos,variant)
	house.rotation.y = yaw
	Geo.foundation(house,grade.low,grade.approach,grade.length,terrain)
	BuildingArt.attach_house(house,houses.size(),saved_art)
	house.set_meta("grade",grade)
	house.set_meta("under_construction", staged)
	Geo.show_house_phase(house,-1 if staged else 3)
	house.set_meta("integrity",100.0)
	house.set_meta("build_quality",70.0)
	house.set_meta("ruined",false)
	var defaults: Array[Transform3D]=[]
	for child in house.get_children():
		if child is MeshInstance3D: defaults.append(child.transform)
	house.set_meta("intact_transforms",defaults)
	houses.append(house)
	return house

# --- A5.1: coerência do assentamento ---------------------------------------
# Roda depois do setup (jogo novo) e depois do restore (save antigo):
# reloca só casas em posições impossíveis, reconecta frentes às ruas,
# cerca bordas de penhasco e limpa árvores sobre ruas/praça/lotes.
# Identidade, metadados e referências (lease/sites) são preservados —
# a casa é o mesmo nó, só muda de lote.
func apply_settlement_coherence() -> void:
	if frontier != null or plan.is_empty():
		return
	plan = terrain.settlement
	# Estações da economia seguem o plano recalculado (restore).
	var services: Dictionary = plan.get("services", {})
	if not services.is_empty():
		var want := Vector2(services.depot)
		if Vector2(economy.depot_position.x, economy.depot_position.z).distance_to(want) > 0.5:
			economy.setup(self)
	var moved: Array = []
	for pass_number in range(3):
		var to_move: Array = []
		for idx in range(houses.size()):
			var reason := Settlement.house_violation(terrain, houses[idx])
			if reason != "":
				to_move.append({"idx": idx, "reason": reason})
		if pass_number > 0:
			var refreshed := Settlement.refresh_segments(terrain, plan, houses)
			for idx in refreshed.spur_bad:
				if not to_move.any(func(m): return int(m.idx) == int(idx)):
					to_move.append({"idx": int(idx), "reason": "frente sem caminho"})
			var reach := Settlement.reachable_fronts(terrain, plan, houses)
			for idx in reach.unreachable:
				if not to_move.any(func(m): return int(m.idx) == int(idx)):
					to_move.append({"idx": int(idx), "reason": "frente inalcançável"})
		if to_move.is_empty():
			break
		for entry in to_move:
			var idx := int(entry.idx)
			var lot := _free_lot(houses[idx])
			if lot.is_empty():
				continue
			var from := Vector2(houses[idx].position.x, houses[idx].position.z)
			_relocate_house(idx, lot)
			moved.append({"house": idx, "from": from, "to": Vector2(lot.pos), "reason": String(entry.reason)})
	Settlement.refresh_segments(terrain, plan, houses)
	var trees_cleared := 0
	if is_instance_valid(forest):
		for t in forest.records:
			if t.state in ["alive", "dead"] and _on_settlement(Vector2(t.x, t.z)):
				t.state = "decayed"
				t.death = day
				trees_cleared += 1
	var reach_final := Settlement.reachable_fronts(terrain, plan, houses)
	coherence_report = {
		"moved": moved,
		"trees_cleared": trees_cleared,
		"unreachable": reach_final.unreachable,
		"fence_metres": float(plan.get("fence_metres", 0.0)),
	}

func _on_settlement(p: Vector2) -> bool:
	if terrain.segment_distance(p.x, p.y, ["street", "lane", "spur"]) <= 1.2: return true
	if terrain.plaza_outside(p.x, p.y) <= 0.5: return true
	for lot in plan.get("lots", []) + plan.get("reserve_lots", []):
		var local := (p - Vector2(lot.pos)).rotated(float(lot.yaw))
		if absf(local.x) <= Settlement.LOT_SIZE.x * 0.5 + 0.6 and absf(local.y) <= Settlement.LOT_SIZE.y * 0.5 + 0.6:
			return true
	return false

func _free_lot(moving: Node3D) -> Dictionary:
	var candidates: Array = []
	candidates.append_array(plan.get("lots", []))
	candidates.append_array(plan.get("reserve_lots", []))
	var origin := Vector2(moving.position.x, moving.position.z)
	var best: Dictionary = {}
	var best_dist := INF
	for lot in candidates:
		var lp: Vector2 = lot.pos
		var occupied := false
		for house in houses:
			if house == moving: continue
			if Vector2(house.position.x, house.position.z).distance_to(lp) < 6.5:
				occupied = true
				break
		if occupied: continue
		if not terrain.lot_viable(Vector3(lp.x, 0, lp.y), float(lot.yaw), Settlement.LOT_SIZE): continue
		var d := origin.distance_to(lp)
		if d < best_dist:
			best_dist = d
			best = lot
	return best

func _relocate_house(idx: int, lot: Dictionary) -> void:
	var house: Node3D = houses[idx]
	var old_center := Vector2(house.position.x, house.position.z)
	# Remove o pad do lote antigo (o terreno volta ao relevo natural ali).
	for i in range(terrain.lot_pads.size() - 1, -1, -1):
		if Vector2(terrain.lot_pads[i].center).distance_to(old_center) < 0.6:
			terrain.lot_pads.remove_at(i)
	var variant := maxi(0, Geo.HOUSE_STYLES.find(house.get_meta("style")))
	var footprint := Vector2(Geo.HOUSE_WIDTHS[variant], Geo.HOUSE_DEPTHS[variant])
	var lp: Vector2 = lot.pos
	var yaw := float(lot.yaw)
	var pos := Vector3(lp.x, terrain.height(lp.x, lp.y), lp.y)
	terrain.prepare_lot(pos, yaw, footprint)
	var grade := plot(pos, yaw, variant)
	var level := SurfaceSupport.area(terrain, Vector2(pos.x, pos.z), footprint * .5, yaw) + .035
	pos.y = maxf(grade.level, level)
	for child in house.get_children():
		if child is MeshInstance3D and child.get_meta("foundation_piece", false):
			child.queue_free()
	house.position = pos
	house.rotation.y = yaw
	Geo.foundation(house, grade.low, grade.approach, grade.length, terrain)
	house.set_meta("grade", grade)
	Geo.show_house_phase(house, int(house.get_meta("phase", 3)))
	var defaults: Array[Transform3D] = []
	for child in house.get_children():
		if child is MeshInstance3D: defaults.append(child.transform)
	house.set_meta("intact_transforms", defaults)
	terrain.rebuild_lot_cells()
	terrain.lot_dirty = true
	if not terrain.defer_lot_rebuild: terrain.flush_lots()
	for p in people:
		if p.alive and Vector2(p.home.x, p.home.z).distance_to(old_center) < 7.0:
			p.home = household_spot(house, p.id)
		walking_routes.forget(p.id)

func retire_resident(p: Dictionary, live: Array) -> void:
	if p.get("mill_cargo",false):
		timber += 1
		p.mill_cargo = false
	Chronicle.record(p,day,"morte","Faleceu.")
	for relative in live:
		if relative.id!=p.id and relative.alive and (relative.id==p.partner or relative.id in p.parents or p.id in relative.parents):
			Chronicle.record(relative,day,"luto","Perdeu "+p.name,p.id)
			relative.life.stress=minf(100.0,float(relative.life.stress)+20.0)
	HouseholdTrades.inherit(self,p)
	p.alive=false
	walking_routes.forget(p.id)
	p.erase("lease")
	p.actor.queue_free()
	if p.partner>=0:
		people[p.partner].partner=-1
	p.partner=-1
	deaths+=1
	events.append(p.name+" faleceu.")

func daily(new_day: int,rain: float,temp: float) -> void:
	day=new_day
	LifeRelationships.decay(self,day)
	if frontier == null:
		economy.harvest_day(rain)
		commerce.start_day(self,day)
	var live=people.filter(func(p): return p.alive)
	var babies=[]
	for p in live:
		SocialMemory.prune(p,day)
		p.age+=1./360.
		if p.age>105 or (p.age>65 and rng.randf()<.00003*exp((p.age-65)/12.)) or p.health<=0:
			retire_resident(p, live)
			continue
		if p.due>=0 and day>=p.due and live.size()+babies.size()<80:
			var other: int=p.get("pregnancy_partner",p.partner)
			var parents: Array=[p.id]
			if other>=0 and other<people.size(): parents.append(other)
			babies.append(parents)
			p.due=-1
			p.last_birth=day
		Household.consider_pregnancy(p,self,day)
		if frontier == null and p.age>=18 and p.age<65 and p.career=="artesão":
			goods+=.8
			commerce.claim(p,1)
		LifeNeeds.daily(p,self,day)
		if frontier == null:
			commerce.discretionary(self,p,day)
	if frontier == null:
		water+=rain*maxf(1.,live.size())*2.0
	for b in babies:
		add_person(0.,rng.randi_range(0,1),"morador",b)
		births+=1
		var child: Dictionary=people[-1]
		child.home=people[b[0]].home
		child.actor.position=child.home
		for parent_id in b:
			Chronicle.record(people[parent_id],day,"filho","Nasceu "+child.name,child.id)
		events.append("Nasceu "+child.name)
	if day%90==0: events.append(["Festa das Sementes","Feira do Sol","Festa da Colheita","Encontro de Inverno"][floori(day/90.)%4])
	council.daily(self)
	var reserve := 9 if council.policy=="homes" and houses.any(func(house): return house.get_meta("integrity",100.0)<100.0) else 6
	if frontier == null and economy.planks>=reserve and houses.size()<14 and sites.is_empty():
		var i := houses.size()
		# A5.1: crescimento nos lotes de reserva do plano (frente para a rua).
		var reserves: Array = plan.get("reserve_lots", [])
		var placed := false
		for lot in reserves:
			var lp: Vector2 = lot.pos
			var lot_pos := Vector3(lp.x, terrain.height(lp.x, lp.y), lp.y)
			if not plot_clear(lot_pos): continue
			var lot_grade := plot(lot_pos, float(lot.yaw), i % 3)
			if lot_grade.depth < .08 and lot_grade.level - lot_grade.low < .90 and absf(lot_grade.level - lot_grade.approach) < .85:
				queue_work(lot_pos, i % 3, false, 4, float(lot.yaw))
				placed = true
				break
		if not placed:
			var x := center.x + (-16.0 if i % 2 == 0 else 16.0)
			var z := center.z - 10.0 + floorf(i/2.0-3.0)*10.0
			var lot := Vector3(x,terrain.height(x,z),z)
			var grade := plot(lot,0.0,i%3)
			if grade.depth < .08 and grade.level-grade.low < .90 and absf(grade.level-grade.approach)<.85 and plot_clear(lot):
				queue_work(lot,i%3,false,4)
	if events.size()>80: events=events.slice(-80)
	sandbox.daily(day)
	family.daily(self,day)
	life.daily(self,day)
	sandbox.apply_policy()
	# Fase 9: visita do tigre — agora com corpo de verdade. A cada ~30
	# dias um tigre nasce no habitat mais próximo da vila (world.gd
	# advance_day chama ecosystem.spawn_tiger quando spawn_pending está
	# ligado) e ronda por até 5 dias: ou o jogador o derrota (o mundo
	# regista o ataque e a missão "Pele de tigre"), ou ele vai embora
	# sozinho. O registo da visita (Tiger.record_attack) só acontece no
	# fim — na morte ou na partida — e não mais no dia da chegada, para
	# a escalada de armas não subir antes da luta existir.
	if frontier == null and not tiger_state.is_empty() and Tiger.should_visit(tiger_state, day) and not bool(tiger_state.get("spawn_pending", false)):
		tiger_state["spawn_pending"] = true
		events.append("Um tigre ronda a vila. Os moradores começaram a se preparar: " + Tiger.stage_name(Tiger.stage_for_visit(int(tiger_state.get("tiger_visits", 0)) + 1)) + ".")
		for p in live:
			DecisionFilter.apply_trigger(p, "vila_atacada", day)

func plot_clear(at: Vector3) -> bool:
	if economy.reserves_plot(at): return false
	for house in houses:
		var delta := Vector2(at.x-house.position.x,at.z-house.position.z)
		if delta.length_squared() < 38.0: return false
	return true

func foot_height(x: float, z: float, ground: float) -> float:
	return walk_height(x, z, ground, true)

func walk_height(x: float,z: float, ground: float, show_tread: bool = false) -> float:
	if terrain.has_method("bridge_height"):
		ground = maxf(ground,float(terrain.bridge_height(x,z)))
	for house in houses:
		if house.get_meta("phase",-1) < 0 or house.get_meta("ruined",false): continue
		var q: Vector3 = house.to_local(Vector3(x,house.position.y,z))
		var size: Vector2 = house.get_meta("footprint")
		if absf(q.x)<=size.x*.5 and absf(q.z)<=size.y*.5:
			return maxf(ground,house.position.y+.025)
		if house.get_meta("phase")>=2 and absf(q.x)<.70 and q.z>size.y*.5:
			var length: float = house.get_meta("entry_length")
			var t := clampf((q.z-size.y*.5-.28)/maxf(.1,length-.28),0,1)
			if q.z<size.y*.5+length:
				var entry: float = house.get_meta("entry_ground")
				if show_tread:
					var steps := maxi(1, ceili((house.position.y - entry) / .19))
					var tread := mini(steps - 1, floori((q.z - size.y * .5) / length * steps))
					return maxf(ground, lerpf(house.position.y, entry, float(tread) / steps))
				return maxf(ground,lerpf(house.position.y+.025, entry, t))
	return ground

func clear_step(p: Dictionary, q: Vector3) -> bool:
	var depth: float = terrain.walking_depth(q.x,q.z) if terrain.has_method("walking_depth") else terrain.depth(q.x,q.z)
	if depth>.35: return false
	# A5.1: ninguém escala parede de penhasco nem atravessa cerca.
	var from := Vector2(p.actor.position.x, p.actor.position.z)
	var to := Vector2(q.x, q.z)
	var run := from.distance_to(to)
	if run > .01:
		var rise := absf(walk_height(q.x, q.z, terrain.height(q.x, q.z)) - p.actor.position.y)
		if rise / run > .95: return false
		if terrain.fence_blocks(from, to): return false
	var actor: Actor = p.actor
	if actor.is_inside_tree():
		var y := walk_height(q.x, q.z, terrain.height(q.x, q.z))
		var motion := Vector3(q.x, y, q.z) - actor.position
		if motion.length_squared() > .000001 and actor.test_move(actor.global_transform, motion):
			return false
	if virtual_execution:
		var previous := Vector2(actor.position.x, actor.position.z)
		var next := Vector2(q.x, q.z)
		var padding: float = Actor.WorldScale.ADULT_RADIUS * actor.size_factor
		if is_instance_valid(forest) and forest.blocks_unloaded_trunk(previous, next, padding):
			return false
		if is_instance_valid(ground_flora) and ground_flora.blocks_unloaded_rock(previous, next, padding):
			return false
	for house in houses:
		if house.get_meta("phase",-1) < 0 or house.get_meta("ruined",false): continue
		var local: Vector3 = house.to_local(q)
		var size: Vector2 = house.get_meta("footprint")
		if absf(local.x)<size.x*.5+.40 and absf(local.z)<size.y*.5+.40:
			var before: Vector3 = house.to_local(p.actor.position)
			var penetration := minf(size.x*.5+.40-absf(local.x),size.y*.5+.40-absf(local.z))
			var previous := minf(size.x*.5+.40-absf(before.x),size.y*.5+.40-absf(before.z))
			if penetration>=previous: return false
	for other in people:
		if not other.alive or other.id==p.id: continue
		var pos: Vector3 = other.actor.position
		if Vector2(q.x-pos.x,q.z-pos.z).length_squared()<.81 and Vector2(q.x-pos.x,q.z-pos.z).length_squared()<Vector2(p.actor.position.x-pos.x,p.actor.position.z-pos.z).length_squared():
			return false
	var gap := Vector2(q.x-player_obstacle.x,q.z-player_obstacle.z)
	if gap.length_squared()<.42 and gap.length_squared()<Vector2(p.actor.position.x-player_obstacle.x,p.actor.position.z-player_obstacle.z).length_squared():
		return false
	return true

func fleeing(person: Dictionary) -> bool:
	return person.task == "avoid_player" and person.age >= 8 and person.energy > 12.0

func move(p: Dictionary,target: Vector3,dt: float, stop: float = .85) -> float:
	var a: Actor=p.actor
	var v := target-a.position
	v.y=0
	var distance := v.length()
	if distance<=stop: return 0.
	var pace := .85 if p.age >= 65 else 1.55
	if fleeing(p): pace *= 1.85
	# A5.1: declive desacelera (subida mais que descida); nas ruas do plano
	# (<=0,20) o efeito é pequeno, fora delas o NPC prefere a rota suave.
	var ahead := a.position + (v / distance) * 1.2
	var grade: float = (terrain.height(ahead.x, ahead.z) - terrain.height(a.position.x, a.position.z)) / 1.2
	pace *= clampf(1.0 - maxf(0.0, grade - 0.12) * 1.5 - maxf(0.0, -grade - 0.30) * 0.7, 0.45, 1.0)
	var step := minf(distance - stop, dt * pace)
	var waypoint := walking_routes.steering(p.id, Vector2(a.position.x, a.position.z), Vector2(target.x, target.z), terrain, houses)
	var step_direction := waypoint - Vector2(a.position.x, a.position.z)
	var direction := Vector3(step_direction.x, 0, step_direction.y).normalized() if step_direction.length_squared() > .01 else v / distance
	var limit := minf(step,.80 if virtual_execution else .24)
	var preferred: float = p.get("detour",1.0 if p.id%2==0 else -1.0)
	for turn in [0.0,preferred*.60,preferred*1.15,preferred*1.70,preferred*2.25,-preferred*.65,-preferred*1.35,-preferred*2.20]:
		var heading := direction.rotated(Vector3.UP,turn)
		var q := a.position+heading*limit
		# Virtual movement covers more elapsed time but samples the same
		# collision interval, rather than jumping across walls or water.
		var clear:=true
		var samples:=maxi(1,ceili(limit/.24))
		for i in range(1,samples+1):
			if not clear_step(p,a.position.lerp(q,float(i)/samples)):
				clear=false
				break
		if clear:
			p.detour = signf(turn) if absf(turn)>0.1 else preferred
			a.position=Vector3(q.x,walk_height(q.x,q.z,terrain.height(q.x,q.z)),q.z)
			a.orient(heading)
			return limit
	walking_routes.forget(p.id)
	return 0.0

# Emergency movement to shallower ground when rising water reaches a resident.
# Simple local escape search, not full pathfinding or disaster evacuation.
func escape_flood(a: Actor,dt: float) -> float:
	var pos: Vector3=a.position
	var depth_here: float=terrain.depth(pos.x,pos.z)
	var best: float=depth_here
	var dir=Vector3.ZERO
	for k in range(12):
		var theta=float(k)*TAU/12.0
		var v=Vector3(cos(theta),0,sin(theta))
		var q=pos+v*3.0
		if q.x<2.0 or q.x>1022.0 or q.z<2.0 or q.z>1022.0: continue
		var d: float=terrain.depth(q.x,q.z)
		if d<best-.001:
			best=d
			dir=v
	if dir.length_squared()<.01:
		a.position.y=terrain.height(pos.x,pos.z)+maxf(0.0,depth_here-.95)
		a.activity="swim" if depth_here>1.1 else "idle"
		return 0.0
	var step=minf(1.0,dt*1.15)
	var q=pos+dir*step
	if a.is_inside_tree() and a.test_move(a.global_transform,dir*step):
		a.activity="swim" if depth_here>1.1 else "idle"
		return 0.0
	var d: float=terrain.depth(q.x,q.z)
	a.position=Vector3(q.x,terrain.height(q.x,q.z)+maxf(0.0,d-.95),q.z)
	a.orient(dir)
	a.activity="swim" if d>1.1 else "idle"
	return step

func simulate(dt: float,hour: float, observer: Vector3 = Vector3(INF,0,INF), storm: float = 0.0, physical_radius: float=60.0, overview: bool=false) -> void:
	player_obstacle = observer
	walking_routes.begin_frame()
	var manager: RefCounted=life.processing_manager
	if manager!=null: manager.begin_tick()
	life.tick(self,dt)
	assign_crew()
	var sawyer: int = economy.sawmill_worker() if hour>=6 and hour<21 else -1
	for person in people:
		if person.alive: person.decision_wait=float(person.get("decision_wait",0.0))-dt
	life.decide_batch(self,hour,observer,storm,sawyer)
	var virtual_lane_open:=false
	var first_deferred: int=-1
	for step in life.execution_batch(people,dt,observer,physical_radius,overview):
		if manager!=null and not step.physical:
			if not virtual_lane_open:
				manager.begin_lane("virtual",LifeEngine.VIRTUAL_BUDGET,life.virtual_time_budget_usec)
				virtual_lane_open=true
			if not manager.can_run("virtual"):
				if first_deferred<0: first_deferred=int(step.id)
				life.defer_virtual(step)
				manager.defer_item("virtual")
				continue
			manager.take("virtual")
		var person: Dictionary=people[step.id]
		if not person.alive:
			continue
		if person.health <= 0.0:
			retire_resident(person, people)
			continue
		var elapsed: float=step.dt
		virtual_execution=not step.physical
		var actor: Actor = person.actor
		actor.adaptive_feet = step.physical and actor.position.distance_squared_to(observer) <= 18.0 * 18.0
		actor.activity = "idle"
		actor.set_work_pose(Vector3.INF, 0.0, 0.0)
		if person.task != "farm": person.erase("farm_pick_time")
		if actor.advance_reaction(elapsed):
			if step.physical: actor.animate(elapsed,0.0,false)
			continue
		var water_depth: float = terrain.walking_depth(actor.position.x,actor.position.z) if frontier != null else terrain.depth(actor.position.x,actor.position.z)
		if water_depth>.35:
			if person.task!="escape":
				SocialMemory.remember_flood(person,day,actor.position)
				Chronicle.record(person,day,"enchente","Precisou fugir da enchente.")
			person.task = "escape"
			person.decision_reason = "A água subiu aqui. Preciso ir para um lugar mais seco."
			person.decision_wait = 0.0
			var escaped := escape_flood(actor,elapsed)
			if step.physical: actor.animate(elapsed,escaped,false)
			continue
		actor.position.y = walk_height(actor.position.x,actor.position.z,terrain.height(actor.position.x,actor.position.z))
		if person.age<2: continue
		if person.task=="escape":
			person.task="shelter"
			person.decision_wait=0.0
		if person.get("recovery_left",0.0)>0.0:
			person.recovery_left = maxf(0.0,person.recovery_left-elapsed)
		var previous := actor.position
		var moved := act(person,elapsed,observer,sawyer)
		if frontier != null:
			frontier.update_needs(person, elapsed, moved)
			if person.health <= 0.0:
				retire_resident(person,people)
				continue
		if moved > .003:
			terrain.record_foot_traffic(previous, actor.position)
		if moved>.001 or actor.activity!="idle":
			person.energy = maxf(0.0,person.energy-elapsed*.068)
		if person.task in ["wood","farm","fish","saw","site"] and actor.activity!="idle": LifeGoals.practice(person,elapsed)
		if step.physical: actor.animate(elapsed,moved,fleeing(person))
	if virtual_lane_open: manager.end_lane("virtual")
	if first_deferred>=0: life.execution_cursor=first_deferred
	virtual_execution=false
	finish_site()
	update_wood_piles()
	economy.sync_visuals()

func act(person: Dictionary, dt: float, observer: Vector3, sawyer: int) -> float:
	var actor: Actor = person.actor
	match person.task:
		"frontier_rest", "frontier_pause", "frontier_meal", "frontier_drink", "frontier_food", "frontier_water", "frontier_hunt", "frontier_cook", "frontier_build", "frontier_sticks", "frontier_warm", "frontier_cool", "frontier_fish", "frontier_axe", "frontier_rod":
			return frontier.task(self,person,dt) if frontier != null else reconsider(person)
		"haul_logs":
			return haul_timber(person,dt) if person.get("cargo",0)>0 else reconsider(person)
		"haul_food":
			return economy.deliver_food(person,dt) if person.get("food_cargo",0)>0 else reconsider(person)
		"site":
			return work_site(person,dt) if not sites.is_empty() and person.id in sites[0].crew else reconsider(person)
		"saw":
			return economy.saw_work(person,dt) if person.id==sawyer or person.get("mill_cargo",false) else reconsider(person)
		"farm":
			return economy.farm_work(person,dt) if person.get("food_cargo",0)==0 else reconsider(person)
		"fish":
			return fish_work(person,dt) if person.get("food_cargo",0)==0 else reconsider(person)
		"wood":
			return wood_work(person,dt) if person.get("cargo",0)==0 else reconsider(person)
		"rest","shelter":
			var home: Vector3 = person.home
			if not economy.dry(home):
				home = dry_refuge(actor.position,center)
			if flat_distance(actor.position,home)>.98:
				return move(person,home,dt)
			actor.activity="sit"
			person.energy = minf(100.0,person.energy+dt*.54)
		"eat":
			if not economy.has_meal() or person.get("last_extra_meal",-1)==day:
				return reconsider(person)
			if not economy.nearby(actor.position,economy.granary_position,1.45):
				return move(person,economy.granary_position,dt)
			if economy.dry(economy.granary_position) and commerce.meal(self,person):
				person.hunger=maxf(0.0,person.hunger-28.0)
				person.last_extra_meal=day
				return reconsider(person)
		"family":
			var family_id: int=person.get("decision_target",-1)
			if family_id<0 or family_id>=people.size() or not people[family_id].alive: return reconsider(person)
			var relative: Dictionary = people[family_id]
			if not is_instance_valid(relative.actor): return reconsider(person)
			return move(person,dry_refuge(actor.position,relative.actor.position),dt)
		"visit_family":
			var visit_id: int=person.get("decision_target",-1)
			if visit_id<0 or visit_id>=people.size() or not people[visit_id].alive: return reconsider(person)
			var relative: Dictionary = people[visit_id]
			if not is_instance_valid(relative.actor): return reconsider(person)
			var near: Vector3 = relative.actor.position
			if not economy.dry(near): return reconsider(person)
			if flat_distance(actor.position,near)>1.9:
				return move(person,near,dt,1.65)
			person.last_family_visit = day
			person.life.family_visits=int(person.life.get("family_visits",0))+1
			LifeNeeds.social(person,day)
			person.happiness = minf(100.0,person.happiness+5.0)
			actor.orient(near-actor.position)
			return reconsider(person)
		"care_child","play","lesson":
			var id: int=person.get("decision_target",-1)
			if id<0 or id>=people.size() or not people[id].alive: return reconsider(person)
			var other: Dictionary=people[id]
			var near: Vector3=other.actor.position
			if not economy.dry(near): return reconsider(person)
			if flat_distance(actor.position,near)>1.9: return move(person,near,dt,1.65)
			match person.task:
				"care_child": Childhood.care(person,other,day)
				"play":
					if Childhood.play(person,other,day): LifeRelationships.encounter(person,other,self,day)
				"lesson": Education.lesson(person,other,day)
			return reconsider(person)
		"socialize":
			var id: int=person.get("decision_target",-1)
			if id<0 or id>=people.size() or not people[id].alive: return reconsider(person)
			var friend: Dictionary=people[id]
			var near: Vector3=friend.actor.position
			if not economy.dry(near) or float(relations.get(relation_key(person.id,id),0.0))<=-15.0: return reconsider(person)
			if flat_distance(actor.position,near)>1.8: return move(person,near,dt,1.5)
			LifeNeeds.social(person,day)
			LifeRelationships.encounter(person,friend,self,day)
			return reconsider(person)
		"leisure","study":
			var spot: Vector3=dry_refuge(actor.position,person.home)
			if flat_distance(actor.position,spot)>1.5: return move(person,spot,dt,1.1)
			if person.task=="study": LifeNeeds.study(person,day)
			else: LifeNeeds.leisure(person,day)
			return reconsider(person)
		"avoid_player":
			if not observer.is_finite(): return reconsider(person)
			var away := Vector3(actor.position.x-observer.x,0,actor.position.z-observer.z)
			if away.length_squared()<.01:
				away = Vector3.FORWARD.rotated(Vector3.UP,person.id*2.4)
			return move(person,actor.position+away.normalized()*4.0,dt,.65)
		"thank_player":
			if not observer.is_finite(): return reconsider(person)
			if flat_distance(actor.position,observer)>1.9:
				return move(person,observer,dt,1.65)
			actor.orient(observer-actor.position)
			person.last_thanks = day
			sandbox.remember(person,"Agradeci ao jogador pela ajuda.",1)
			sandbox.news = "%s veio agradecer pela sua ajuda." % person.name
			return reconsider(person)
		"teach":
			var student_id: int=person.get("decision_target",-1)
			if student_id<0 or student_id>=people.size() or not people[student_id].alive: return reconsider(person)
			var student: Dictionary=people[student_id]
			if not is_instance_valid(student.actor): return reconsider(person)
			var near: Vector3=student.actor.position
			if not economy.dry(near): return reconsider(person)
			if flat_distance(actor.position,near)>1.9:
				return move(person,near,dt,1.65)
			Teaching.teach_session(person,student,String(person.get("teach_skill","")),day)
			return reconsider(person)
		_:
			if actor.position.distance_to(person.goal)<1.5 or rng.randf()<dt*.008:
				person.goal=safe_position(center.x+rng.randf_range(-15,15),center.z+rng.randf_range(-15,15))
			return move(person,person.goal,dt)
	return 0.0

func reconsider(person: Dictionary) -> float:
	person.decision_wait = 0.0
	return 0.0

func flat_distance(a: Vector3,b: Vector3) -> float:
	return Vector2(a.x-b.x,a.z-b.z).length()

func dry_refuge(origin: Vector3, near: Vector3) -> Vector3:
	if economy.dry(near): return near
	var best := origin
	var cost := INF
	for radius in [2.0,4.0,7.0,10.0]:
		for i in range(8):
			var angle := i*TAU/8.0
			var point := near+Vector3(cos(angle)*radius,0,sin(angle)*radius)
			if not economy.dry(point): continue
			var score: float = flat_distance(origin,point)+radius*.65
			if score<cost:
				cost = score
				best = point
		if cost<INF: break
	return best

func sync_visuals(observer: Vector3,radius: float,overview: bool) -> void:
	for p in people:
		if not p.alive or not is_instance_valid(p.actor): continue
		var actor: Actor = p.actor
		var delta := Vector2(actor.position.x-observer.x, actor.position.z-observer.z)
		if skinned_residents:
			var nearby := not overview and delta.length_squared() < radius * radius
			if nearby:
				actor.resize_body(p.age)
				if not is_instance_valid(actor.skinned) or actor.pixel_age != Actor.age_group(p.age):
					actor.enable_skinned(p.age, p.id, p.sex)
			if is_instance_valid(actor.skinned):
				actor.skinned.visible = nearby
			continue
		if pixel_residents:
			var visible_now:=not overview and delta.length_squared()<radius*radius
			actor.resize_body(p.age)
			if visible_now and (not actor.pixel_enabled or actor.pixel_age!=Actor.age_group(p.age)):
				actor.enable_pixel(p.age,p.id,p.sex)
			if is_instance_valid(actor.pixel_sprite):
				actor.pixel_sprite.visible=visible_now
				if visible_now: actor.refresh_pixel(actor.run_blend > .5)
			continue
		var using_rig := is_instance_valid(actor.rig) and actor.rig.visible
		var near_radius := minf(radius, 24.0 if using_rig else 21.0) if vat_enabled else radius
		var detailed := not overview and delta.length_squared() < near_radius * near_radius
		if detailed:
			actor.resize_body(p.age)
			if actor.visual_age_group != Actor.age_group(p.age):
				actor.build_rig(p.age, p.id, p.sex)
				actor.enable_wet_visual()
			# Fase 13: rig primitivo com as proporções da raça.
			actor.rig.scale = actor.race_scale()
		if is_instance_valid(actor.rig):
			actor.rig.visible = detailed
	if vat_enabled and is_instance_valid(vat):
		vat.sync(people,observer,radius,overview)

# Existing houses have simple solid geometry; roof footprint is an approximate
# shelter test, not an interior navigation or occlusion system.
func sheltered_at(pos: Vector3,body_height: float) -> bool:
	if frontier != null and frontier.covered(Vector2(pos.x,pos.z)):
		return true
	for house in houses:
		if not is_instance_valid(house) or house.get_meta("ruined",false) or house.get_meta("under_construction",false): continue
		var q: Vector3=house.to_local(pos)
		var footprint: Vector2 = house.get_meta("footprint")
		if absf(q.x)>footprint.x*.5 or absf(q.z)>footprint.y*.5: continue
		var roof_height: float = house.get_meta("wall_height")
		if q.y>=-.25 and q.y+body_height<roof_height: return true
	return false

func update_character_weather(dt: float,rain: float,temp: float,t: float,observer: Vector3,detail_enabled: bool,daylight: float,physical_radius: float=60.0,overview: bool=false) -> void:
	for step in life.weather_batch(people,dt,observer,physical_radius,overview):
		var p: Dictionary=people[step.id]
		if not is_instance_valid(p.actor): continue
		var a: Actor=p.actor
		var pos: Vector3=a.global_position
		var height_factor: float=.92 if p.age>=65.0 else clampf(.35+p.age/22.0,.35,1.0)
		a.update_wetness(step.dt,rain,temp,sheltered_at(pos,height_factor*1.8),terrain.depth(pos.x,pos.z))
		if step.physical and (a.pixel_enabled or (is_instance_valid(a.rig) and a.rig.visible) or (is_instance_valid(a.skinned) and a.skinned.visible)):
			var detail=1.0 if detail_enabled and pos.distance_to(observer)<18.0 else 0.0
			a.apply_wet_visual(rain,t,detail,daylight)
	if vat_enabled and is_instance_valid(vat):
		vat.set_weather(rain,t,observer,1.0 if detail_enabled else 0.0,daylight)

# Accumulated inundation degrades buildings; repair is paid in existing timber.
# Mesh transforms are derived from the intact version, not accumulated each tick.
func update_house_floods(dt: float) -> void:
	flood_damage_clock+=dt
	if flood_damage_clock<1.0: return
	var elapsed=flood_damage_clock
	flood_damage_clock=0.0
	flooded_houses=0
	ruined_houses=0
	for house in houses:
		if not is_instance_valid(house) or house.get_meta("under_construction",false): continue
		var pos: Vector3=house.global_position
		var depth: float=terrain.depth(pos.x,pos.z)
		var integrity: float=house.get_meta("integrity",100.0)
		var ruined: bool=house.get_meta("ruined",false)
		if depth>.18:
			flooded_houses+=1
			integrity=maxf(0.0,integrity-elapsed*smoothstep(.18,1.8,depth)*.23*lerpf(1.35,.65,clampf(house.get_meta("build_quality",70.0)/100.0,0.0,1.0)))
		elif integrity<100.0 and economy.planks>=3 and depth<.05:
			economy.planks-=3
			integrity=minf(100.0,integrity+(40.0 if council.policy=="homes" else 25.0))
			events.append("Construção reparada com madeira.")
		if integrity<=0.0 and not ruined:
			ruined=true
			flood_debris.append(pos)
			events.append("Uma construção desabou durante a enchente.")
		elif ruined and integrity>=50.0:
			ruined=false
			events.append("Construção recuperada.")
		house.set_meta("integrity",integrity)
		apply_house_condition(house, ruined)
		if ruined: ruined_houses+=1
	if events.size()>80: events=events.slice(-80)


func apply_house_condition(house: Node3D, ruined: bool) -> void:
	var integrity: float = house.get_meta("integrity",100.0)
	var changed: bool = ruined != house.get_meta("ruined",false)
	house.set_meta("ruined",ruined)
	if changed: Geo.show_house_phase(house,int(house.get_meta("phase",3)))
	var defaults: Array=house.get_meta("intact_transforms",[])
	var i=0
	for child in house.get_children():
		if not child is MeshInstance3D: continue
		if i>=defaults.size(): break
		var tr: Transform3D=defaults[i]
		var damage=1.0-integrity/100.0
		if child.get_meta("roof",false):
			tr.origin.y-=damage*.72
			tr.basis=Basis(Vector3.FORWARD,damage*.26*(1.0 if i%2==0 else -1.0))*tr.basis
		if ruined:
			tr.origin.y*=.25
			tr.basis=tr.basis.scaled(Vector3(1.0,.30,1.0))
		child.transform=tr
		i+=1

func fish_work(p: Dictionary,dt: float) -> float:
	var a: Actor=p.actor
	var spot: Dictionary=p.get("fish_spot",{})
	var cooldown: float=p.get("fish_retry",0.0)
	if cooldown>0.0:
		p.fish_retry=maxf(0.0,cooldown-dt)
		return 0.0
	if spot.is_empty() or fish_ecology.stock_at(spot.water)<3.0 or terrain.depth(spot.bank.x,spot.bank.z)>.15:
		spot=fish_ecology.find_bank(a.position)
		p.fish_spot=spot
		p.timer=0.0
		if spot.is_empty():
			p.fish_retry=25.0
			return 0.0
	var bank: Vector3=spot.bank
	if Vector2(a.position.x-bank.x,a.position.z-bank.z).length()>1.2:
		var moved=move(p,bank,dt)
		if moved<=0.0:
			p.fish_spot={}
			p.fish_retry=25.0
		return moved
	a.orient(Vector3(spot.water.x-a.position.x,0,spot.water.y-a.position.z))
	a.activity="fish"
	p.timer+=dt
	a.set_work_pose(Vector3(spot.water.x, terrain.water_level(spot.water.x, spot.water.y) + .015, spot.water.y), p.timer, 32.0)
	if p.timer>=32.0:
		p.timer=0.0
		var species: String=fish_ecology.catch_at(spot.water,true)
		if species!="":
			p.food_cargo=2
			p.fish_cargo=true
			a.set_carrying(true,"food")
		else:
			p.fish_spot={}
			p.fish_retry=20.0
	return 0.0

func wood_work(p: Dictionary, dt: float) -> float:
	var actor: Actor = p.actor
	var target: Dictionary = p.target
	if target.is_empty() or target.state not in ["alive","falling","fallen"]:
		target = forest.nearest(actor.position,52.0,"fallen")
		if target.is_empty() and (frontier == null or p.get("axe",false)):
			target = forest.nearest(actor.position,52.0)
		p.target = target
		p.timer = 0.0
	if target.is_empty(): return 0.0
	if target.state=="falling": return 0.0
	var point := Vector3(target.x,0,target.z)
	if target.state=="fallen":
		point = forest.log_point(target)
	if Vector2(actor.position.x-point.x,actor.position.z-point.z).length()>1.65:
		return move(p,point,dt,1.5)
	actor.orient(point-actor.position)
	var standing: bool = target.state == "alive"
	if standing and frontier != null and not p.get("axe",false):
		p.target = {}
		return reconsider(p)
	actor.activity = "chop" if standing else "gather"
	p.timer += dt
	if standing:
		point.y = terrain.height(point.x, point.z) + .88
	else:
		point.y += .12
	actor.set_work_pose(point, p.timer, 20.0 if standing else 4.0)
	if target.state=="alive" and p.timer>=4.0:
		# A5: each axe hit deepens the visible notch; the tree falls when
		# the notch completes (3-6 hits by height, ~12-24 s of work).
		forest.chop(target,actor.position)
		p.timer = 0.0
	elif target.state=="fallen":
		# The trunk visibly shrinks while the NPC gathers it.
		forest.set_log_progress(target, clampf(p.timer/4.0, 0.0, 1.0))
		if p.timer>=4.0:
			p.cargo = forest.take_log(target)
			actor.set_carrying(p.cargo>0)
			p.target = {}
			p.timer = 0.0
	return 0.0

func haul_timber(p: Dictionary, dt: float) -> float:
	var actor: Actor = p.actor
	var destination: Vector3 = frontier.timber_deposit(p) if frontier != null else depot() + Vector3(float(p.id%3-1)*1.35,0,0)
	if Vector2(actor.position.x-destination.x,actor.position.z-destination.z).length()>1.4:
		return move(p,destination,dt,1.25)
	if frontier != null:
		frontier.receive_wood(p,int(p.cargo))
	else:
		timber += int(p.cargo)
		commerce.claim(p,int(p.cargo)*2)
	events.append("%s entregou %d madeira(s) no depósito." % [p.name,p.cargo])
	p.cargo = 0
	actor.set_carrying(false)
	return 0.0

func make_wood_pile() -> Node3D:
	var path := "res://assets/biblioteca_3d/kits/kit_exterior/pilha_madeira/pilha_madeira.glb"
	if not ResourceLoader.exists(path): return null
	var pile := (load(path) as PackedScene).instantiate() as Node3D
	AnimeMateriais.apply(pile)
	for mi_v in pile.find_children("*", "MeshInstance3D", true, false):
		(mi_v as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return pile

func set_pile_level(pile: Node3D, level: int) -> void:
	if pile == null: return
	pile.visible = level > 0
	for i in range(1, 4):
		var mesh := pile.find_child("pilha_nivel%d" % i, true, false) as Node3D
		if mesh != null: mesh.visible = i == level

func update_wood_piles() -> void:
	# Depot pile mirrors the village timber stock (NPCs haul logs here).
	var want := 0
	if timber >= 20: want = 3
	elif timber >= 8: want = 2
	elif timber >= 1: want = 1
	if want != depot_pile_level:
		depot_pile_level = want
		if depot_pile == null and want > 0:
			depot_pile = make_wood_pile()
			if depot_pile != null:
				var at: Vector3 = economy.depot_position + Vector3(1.96, 0, 0)
				at.y = terrain.height(at.x, at.z)
				depot_pile.position = at
				add_child(depot_pile)
		set_pile_level(depot_pile, want)
	# Site piles mirror delivered material at each construction site.
	for site in sites:
		if not site.has("pile") or site.pile == null: continue
		var ratio := float(site.delivered)/maxf(float(site.wood), 1.0)
		var level := 0
		if site.phase >= 3: level = 0
		elif ratio >= .75: level = 3
		elif ratio >= .4: level = 2
		elif ratio > 0.0: level = 1
		set_pile_level(site.pile, level)

func queue_work(position: Vector3, variant: int, owned: bool, wood: int, yaw: float = 0.0) -> void:
	var house := add_house_at(position,yaw,variant,true)
	var site := {"crew":[],"wood":wood,"delivered":0,"load":false,"level":0.0,"frame":0.0,"stairs":0.0,"roof":0.0,"owned":owned,"phase":-1}
	register_site(house,site)

func register_site(house: Node3D, site: Dictionary) -> void:
	var marker := Label3D.new()
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.font_size = 32
	marker.position.y = 1.0
	marker.text = "Canteiro · " + str(house.get_meta("style"))
	house.add_child(marker)
	site.house=house
	site.marker=marker
	var stack := Node3D.new()
	stack.name = "DeliveredBoards"
	house.add_child(stack)
	var footprint: Vector2 = house.get_meta("footprint")
	# A5: log pile depot beside the boards stack, fill = delivered stock.
	var pile := make_wood_pile()
	if pile != null:
		house.add_child(pile)
		pile.position = Vector3(-(footprint.x*.5+1.7), 0, -1.4)
		pile.position.y = terrain.height(pile.global_position.x, pile.global_position.z)-house.position.y
		pile.visible = false
	site.pile = pile
	stack.position = Vector3(footprint.x*.5+1.05,-.05,1.85)
	stack.position.y = terrain.height(stack.global_position.x,stack.global_position.z)-house.position.y
	for i in site.wood:
		var board := Geo.box(stack,Vector3(0,.08+float(i)*.07,0),Vector3(.34,.065,1.12),Color("#c68b52"))
		Geo.solid(board).collision_layer = 0
		board.hide()
	sites.append(site)

func assign_crew() -> void:
	if sites.is_empty(): return
	var site: Dictionary = sites[0]
	var crew: Array = site.crew
	if crew.is_empty():
		crew.assign([-1,-1,-1,-1])
	for role in BUILD_ROLES.size():
		if crew[role]>=0 and people[crew[role]].alive: continue
		if role==1 and site.load:
			# Recover a plank from the interrupted haul before reassigning it.
			economy.planks += 1
			site.load = false
		crew[role] = -1
		var best := INF
		for p in people:
			if not p.alive or p.age<18 or p.age>=65 or p.id in crew or p.get("cargo",0)>0 or p.get("food_cargo",0)>0 or p.get("mill_cargo",false):
				continue
			var score: float = p.actor.position.distance_squared_to(site.house.position)
			if p.career in ["lenhador","artesão","agricultor","pescador"]: score += 650.0
			if p.career in ["artesão","agricultor"]: score += 1500.0
			score -= float(p.get("trade_skills",{}).get(HouseholdTrades.TRACKS[role],0.0))*5.0
			if score<best:
				best = score
				crew[role] = p.id

func work_site(p: Dictionary,dt: float) -> float:
	var site: Dictionary = sites[0]
	var house: Node3D = site.house
	var role: int = site.crew.find(p.id)
	var actor: Actor = p.actor
	var size: Vector2 = house.get_meta("footprint")
	var points := [Vector3(-size.x*.5-.9,0,-1), Vector3(size.x*.5+1.3,0,1.0), Vector3(size.x*.5+.9,0,-1.1), Vector3(-1.55,0,size.y*.5+maxf(1.2,house.get_meta("entry_length")*.55))]
	var target := house.to_global(points[role])
	if role==1 and not site.load and site.delivered<site.wood:
		if economy.planks<1 or not economy.dry(economy.mill_position): return 0.0
		target = economy.mill_position
	var distance := Vector2(actor.position.x-target.x,actor.position.z-target.z).length()
	if distance>1.15:
		return move(p,target,dt,1.02)
	if terrain.depth(actor.position.x,actor.position.z)>.15: return 0.0
	actor.orient(house.position-actor.position)
	match role:
		0:
			if site.level<8.0:
				actor.activity = "gather"
				site.level += dt
				HouseholdTrades.practice(p,role,dt*.55)
		1:
			if site.delivered<site.wood:
				if site.load:
					site.delivered += 1
					HouseholdTrades.practice(p,role,2.0)
					site.load = false
					actor.set_carrying(false)
				elif economy.take_board():
					site.load = true
					actor.set_carrying(true,"board")
		2:
			if site.level>=8.0 and site.delivered>=2:
				actor.activity = "build"
				if site.frame<12.0:
					site.frame += dt
					HouseholdTrades.practice(p,role,dt*.62)
				elif site.stairs>=9.0 and site.delivered>=site.wood:
					site.roof += dt
					HouseholdTrades.practice(p,role,dt*.62)
		3:
			if site.level>=8.0 and site.delivered>=3:
				actor.activity = "build" if site.stairs<9.0 else "idle"
				if site.stairs<9.0: HouseholdTrades.practice(p,role,dt*.64)
				site.stairs += dt
	return 0.0

func finish_site() -> void:
	if sites.is_empty(): return
	var site: Dictionary = sites[0]
	var phase := -1
	var label := "Nivelando a fundação"
	if site.level>=8.0:
		phase = 0
		label = "Base plana · tábuas %d/%d" % [site.delivered,site.wood]
	if site.frame>=12.0:
		phase = 1
		label = "Paredes montadas · tábuas %d/%d" % [site.delivered,site.wood]
	if phase>=1 and site.stairs>=9.0:
		phase = 2
		label = "Escada pronta · tábuas %d/%d" % [site.delivered,site.wood]
	if site.delivered<site.wood and not site.load:
		if not economy.dry(economy.mill_position):
			label += " · serraria alagada"
		elif economy.planks==0:
			label += " · faltam toras" if timber==0 and not economy.saw_input and not people.any(func(person): return person.alive and person.get("mill_cargo",false)) else " · aguardando tábuas"
	if site.roof>=8.0:
		phase = 3
	if phase!=site.phase:
		site.phase = phase
		Geo.show_house_phase(site.house,phase)
	if site.marker.text!=label: site.marker.text = label
	var stack: Node3D = site.house.get_node("DeliveredBoards")
	var used := 3 if phase>=2 else (2 if phase>=1 else 0)
	for i in stack.get_child_count():
		var board: MeshInstance3D = stack.get_child(i)
		var occupied: bool = i < site.delivered - used and phase < 3
		if board.visible != occupied:
			board.visible = occupied
			board.get_child(0).set_deferred("collision_layer", Geo.STRUCTURE_LAYER if occupied else 0)
	if phase==3:
		site.house.set_meta("under_construction",false)
		site.house.set_meta("player_owned",site.owned)
		site.house.set_meta("build_quality",HouseholdTrades.quality(site.crew,people))
		for worker in site.crew:
			if worker>=0 and worker<people.size() and people[worker].alive: commerce.claim(people[worker],4)
		site.marker.queue_free()
		stack.hide()
		Geo.disable_solids(stack)
		stack.queue_free()
		events.append("A equipe concluiu: " + str(site.house.get_meta("style")))
		sites.pop_front()


func restore_resident(person: Dictionary, appearance: Dictionary) -> void:
	if person.alive:
		var actor := Actor.new()
		actor.ground_sampler = terrain
		actor.foot_floor = foot_height
		add_child(actor)
		actor.position = appearance.position
		actor.position.y = maxf(actor.position.y, terrain.height(actor.position.x, actor.position.z))
		# Fase 13: morador restaurado mantém a raça do save.
		actor.race_id = Races.race_of_person(person)
		actor.setup(false,person.age,appearance.shirt,false)
		actor.orient(appearance.facing)
		actor.wetness = appearance.wetness
		actor.set_carrying(person.get("cargo",0)>0 or person.get("food_cargo",0)>0 or person.get("mill_cargo",false),"food" if person.get("food_cargo",0)>0 else "log")
		person.actor = actor
	else:
		person.actor = null
	life.register(person,life_seed,day)
	family.register(person)
	commerce.register(person)
	# Fase 8: nome restaurado do save também entra no controle de
	# duplicatas, para um nascimento não gerar o mesmo nome completo.
	if person.get("name","") != "":
		used_names[String(person.name)] = true
	people.append(person)
