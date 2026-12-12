extends Node3D
const EntityRegistry=preload("res://scripts/entities/registry.gd")
const Territories=preload("res://scripts/continent/territories.gd")
const Residents=preload("res://scripts/continent/residents.gd")
const Economy=preload("res://scripts/continent/local_economy.gd")
const Streaming=preload("res://scripts/continent/streaming.gd")
const Civilization=preload("res://scripts/civilization/engine.gd")
var civilization:=Civilization.new()
const Ecosystem=preload("res://scripts/ecosystem/engine.gd")
var ecosystem:=Ecosystem.new()
const Politics=preload("res://scripts/politics/engine.gd")
var politics:=Politics.new()
const Chronicles=preload("res://scripts/chronicles/archive.gd")
var chronicles:=Chronicles.new()
const Adaptive=preload("res://scripts/adaptive/scheduler.gd")
var scheduler:=Adaptive.new()
var geography:=Territories.new()
var visuals:=Streaming.new()
var regions: Dictionary={}
var home:=Vector2.ZERO
var terrain
var last_day:=0
func setup(t,forest,district,center: Vector3,salina,seed_value: int,day: int,frontier: bool = false) -> void:
	terrain=t
	home=Vector2(center.x,center.z)
	add_child(visuals)
	visuals.setup(t)
	for definition in geography.generate(t,forest,district,center,salina):
		var r: Dictionary=definition.duplicate(true)
		r.merge({"seed":seed_value+int(str(r.id).hash()),"people":[],"food":80,"water":80,"wood":14,"stone":10,"goods":8,"treasury":160,"food_price":2,"births":0,"deaths":0,"last_production":0,"last_day":day},true)
		if frontier:
			r.merge({"frontier":true,"built_lots":0,"food":2,"water":3,"wood":0,"stone":0,"goods":0,"treasury":11},true)
			Residents.seed_frontier(r,t,day,4+regions.size()%3)
		else:
			Residents.seed_people(r,day)
		regions[r.id]=r
	last_day=day
	geography.rebuild(terrain,regions,home)
	civilization.setup(terrain,forest,district,regions)
	add_child(ecosystem)
	ecosystem.setup(terrain,regions,home,seed_value,day,frontier)
	politics.ensure(regions,day)
	chronicles.initialize(regions,day)
	chronicles.import_retained(politics.history,civilization.expansion.history)
	scheduler.setup(regions,day)
func advance_day_all(day: int,rain: float,temp: float,main: Dictionary={}) -> void:
	# Explicit diagnostic mode, not used by gameplay.
	advance_day(day,rain,temp,main,true)
func advance_day(day: int,rain: float,temp: float,main: Dictionary={},all_regions: bool=false) -> void:
	if day<=last_day: return
	scheduler.begin_advance()
	if not all_regions:
		# Initialize missing candidates at the first eligible day, just as the
		# daily path did. Never reschedule an existing candidate on entry.
		scheduler.events.ensure(regions,last_day+1)
		if scheduler.activation.active.is_empty():
			advance_sleeping(day,rain,temp)
			return
	for d in range(last_day+1,day+1):
		scheduler.last_cycles+=1
		var selected: Dictionary=regions if all_regions else scheduler.activation.subset(regions)
		var scope: Variant=null if all_regions else scheduler.activation.active
		scheduler.last_active_steps=selected.size()
		scheduler.last_dormant_steps=regions.size()-selected.size()
		for r in selected.values():
			if int(r.last_day)<d-1: preload("res://scripts/adaptive/hibernation.gd").region(r,d-1)
			var rng:=RandomNumberGenerator.new()
			rng.seed=int(r.seed)+d*104729
			var local_rain:=clampf(rain+rng.randf_range(-.18,.18),0,1)
			var local_temp: float=temp+rng.randf_range(-3.0,3.0)
			Residents.daily(r,d,rng)
			if r.get("frontier",false):
				for event in Economy.frontier(r,d,local_rain,local_temp):
					politics.record(d,r.id,"povoado",event)
			else:
				Economy.daily(r,d,local_rain,local_temp,rng)
			r.last_day=d
		ecosystem.daily(regions,civilization.routes,d,rain,temp,main,scope)
		if not selected.is_empty():
			politics.daily(regions,civilization.routes,d,civilization.trade.history,scope)
		var region_count: int=regions.size()
		civilization.daily(self,d,scope)
		if regions.size()!=region_count: politics.ensure(regions,d)
		if not all_regions: scheduler.distant_day(self,d,rain,temp)
		for r in regions.values():
			if all_regions or selected.has(r.id) or not scheduler.summaries.has(r.id): scheduler.cache(r)
			else: scheduler.refresh_resources(r)
		chronicles.daily(regions,d,politics.history,civilization.expansion.history,civilization.trade.history,scope)
	last_day=day
func advance_sleeping(day: int,rain: float,temp: float) -> void:
	# No society, including the home village, is active. Only an existing
	# contract or queued major event may change the remote world. Process
	# deadlines in chronological order, then synchronize the global clock.
	scheduler.last_active_steps=0
	scheduler.last_dormant_steps=regions.size()
	var cursor: int=last_day
	while cursor<day:
		var d: int=scheduler.next_strategic_day(self,cursor,day)
		scheduler.last_skipped_days+=d-cursor-1
		scheduler.last_cycles+=1
		civilization.routes.sync_conditions(regions,d)
		var due: int=civilization.trade.next_due()
		if due>=0 and due<=d: civilization.trade.settle(regions,d,civilization.routes)
		scheduler.distant_day(self,d,rain,temp)
		for r in regions.values():
			if scheduler.summaries.has(r.id): scheduler.refresh_resources(r)
			else: scheduler.cache(r)
		# History uses the actual deadline day. No invented annual census.
		chronicles.daily(regions,d,politics.history,civilization.expansion.history,civilization.trade.history,scheduler.activation.active)
		ecosystem.last_day=d
		cursor=d
	last_day=day
func tick(observer: Vector3,dt: float,overview: bool,hour: float,daylight: float) -> Array:
	visuals.tick(regions,observer,dt,overview,hour,daylight)
	visuals.tick_caravans(civilization.trade.shipments,observer,dt,overview,last_day,hour,daylight)
	ecosystem.visuals.tick(ecosystem.habitats,observer,dt,overview,hour,daylight)
	# Fase 9: o loop de decisão dos animais roda junto com o visual e
	# devolve eventos (ataque de predador ao jogador) para o mundo
	# aplicar. Sem overview: com a câmera longe, os animais não decidem.
	if overview:
		return []
	return ecosystem.tick(dt,observer,last_day)
func population(r: Dictionary) -> int:
	var count:=0
	for p in r.people:
		if p.alive: count+=1
	return count
func total_population() -> int:
	var count:=0
	for r in regions.values(): count+=population(r)
	return count
func territory_at(p: Vector3) -> String:
	if terrain.depth(p.x,p.z)>.15: return ""
	return geography.owner(Vector2(p.x,p.z),regions,home)
func nearby(p: Vector3,radius: float=32.0) -> Dictionary:
	for r in regions.values():
		if Vector2(p.x,p.z).distance_squared_to(r.center)<radius*radius: return r
	return {}
func label(id: String) -> String:
	if id=="": return "Águas livres"
	if id==Territories.HOMELAND: return "Vila inicial"
	return str(regions.get(id,{}).get("name","Território desconhecido"))
func report(r: Dictionary) -> String:
	var lines: Array[String]=["%s · %s" % [r.name,r.people_name],"Vocação: "+r.specialty,"Habitantes: %d · Nascimentos: %d · Mortes: %d" % [population(r),r.births,r.deaths],"Alimentos: %d · Água: %d · Madeira: %d · Pedra: %d" % [r.food,r.water,r.wood,r.stone],"Tesouro: %d · Preço da refeição: %d · Produção diária: %d" % [r.treasury,r.food_price,r.last_production]]
	lines.append("Simulação: "+scheduler.activation.mode(r.id,r.center)+" · Dados do dia "+str(r.last_day))
	lines.append("Moradias danificadas: "+str(r.get("damaged_lots",{}).size())+" · Utilizáveis: "+str(r.lots.size()-r.get("damaged_lots",{}).size()))
	if int(r.get("route_closed_until",-1))>last_day: lines.append("Acessos suspensos até o dia "+str(r.route_closed_until))
	lines.append(politics.report(r,regions))
	lines.append("Residências: %d · Imigrantes: %d · Emigrantes: %d" % [r.lots.size(),r.get("immigration",0),r.get("emigration",0)])
	lines.append("Caravanas em trânsito: %d" % civilization.trade.shipments.filter(func(s): return s.from==r.id or s.to==r.id).size())
	for event in civilization.expansion.history.slice(-12):
		if event.region==r.id: lines.append("Dia %d: %s" % [event.day,event.text])
	for p in r.people:
		if not p.alive: continue
		lines.append("%s · %d anos · %s · %d moedas · %s (%d%%)" % [p.name,floori(p.age),p.career,p.money,p.goal,roundi(p.goal_progress*100.0)])
	return "\n".join(lines)
func snapshot() -> Dictionary:
	return {"version":1,"last_day":last_day,"regions":regions.duplicate(true),"civilization":civilization.snapshot(),"ecosystem":ecosystem.snapshot(),"politics":politics.snapshot(),"chronicles":chronicles.snapshot(),"adaptive":scheduler.snapshot()}
func restore(data: Dictionary) -> void:
	if data.get("version",0)!=1: return
	visuals.clear()
	regions=data.regions.duplicate(true)
	for region in regions.values():
		for person in region.people: EntityRegistry.ensure_race(person)
	last_day=int(data.last_day)
	civilization.restore(data.get("civilization",{}),regions)
	civilization.routes.sync_conditions(regions,last_day)
	ecosystem.restore(data.get("ecosystem",{}))
	ecosystem.last_day=last_day
	politics.restore(data.get("politics",{}),regions,last_day)
	chronicles=Chronicles.new()
	if data.has("chronicles"): chronicles.restore(data.chronicles)
	else:
		chronicles.initialize(regions,last_day)
		chronicles.import_retained(politics.history,civilization.expansion.history)
	scheduler=Adaptive.new()
	scheduler.restore(data.get("adaptive",{}),regions,last_day)
	geography.rebuild(terrain,regions,home)
static func valid(data: Dictionary) -> bool:
	if data.get("version",0)!=1 or not data.get("regions") is Dictionary or not data.get("last_day") is int: return false
	if data.regions.size()>8: return false
	if data.has("ecosystem") and (not data.ecosystem is Dictionary or not Ecosystem.valid(data.ecosystem)): return false
	if data.has("chronicles") and (not data.chronicles is Dictionary or not Chronicles.valid(data.chronicles)): return false
	if data.has("adaptive") and (not data.adaptive is Dictionary or not Adaptive.valid(data.adaptive,data.regions)): return false
	var alive_uids: Dictionary={}
	var final_uids: Dictionary={}
	if data.has("civilization") and not data.civilization is Dictionary: return false
	for id in data.regions:
		var r=data.regions[id]
		if not r is Dictionary or r.get("id")!=id or not r.get("center") is Vector2 or not r.center.is_finite(): return false
		if r.center.x<0 or r.center.y<0 or r.center.x>1024 or r.center.y>1024: return false
		if not r.get("lots") is Array or r.lots.is_empty() or r.lots.size()>12 or not r.get("people") is Array: return false
		for field in ["food","water","wood","stone","goods","treasury","last_day"]:
			if not r.get(field) is int or r[field]<0: return false
		if not r.get("damaged_lots",{}) is Dictionary: return false
		for slot in r.get("damaged_lots",{}):
			if not slot is int or slot<0 or slot>=r.lots.size() or r.damaged_lots[slot] not in ["incêndio","enchente"]: return false
		for field in ["route_closed_until","last_disaster_day"]:
			if r.has(field) and (not r[field] is int or r[field]<-1): return false
		for lot in r.lots:
			if not lot is Vector2 or not lot.is_finite(): return false
		for i in range(r.people.size()):
			var p=r.people[i]
			if not p is Dictionary or p.get("id",-1)!=i or not p.get("uid") is String or p.uid.is_empty(): return false
			if not EntityRegistry.valid_race(p): return false
			if not p.get("emigrated",false):
				if final_uids.has(p.uid): return false
				final_uids[p.uid]=true
			if p.get("alive",false):
				if p.get("emigrated",false) or alive_uids.has(p.uid): return false
				alive_uids[p.uid]=true
			if not p.get("parents") is Array or not p.get("life") is Dictionary: return false
			for parent in p.parents:
				if not parent is int or parent<0 or parent>=i: return false
			var mate=p.get("partner",-1)
			if not mate is int or mate<-1 or mate>=r.people.size() or mate==i: return false
	if data.has("politics") and (not data.politics is Dictionary or not Politics.valid(data.politics,data.regions)): return false
	if data.has("civilization"):
		if not data.civilization.get("trade",{}) is Dictionary: return false
		var trade: Dictionary=data.civilization.get("trade",{})
		if not trade.get("shipments",[]) is Array or trade.get("shipments",[]).size()>16: return false
		for s in trade.get("shipments",[]):
			if not s is Dictionary or not data.regions.has(s.get("from")) or not data.regions.has(s.get("to")): return false
			if s.get("kind") not in ["food","wood","stone","goods"] or int(s.get("amount",0))<1 or int(s.get("escrow",0))<1: return false
			if not s.get("path") is PackedVector2Array or s.path.size()<2: return false
			if not s.get("depart") is int or not s.get("arrive") is int or s.depart<0 or s.arrive<=s.depart: return false
	return true
