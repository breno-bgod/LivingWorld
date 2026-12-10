extends RefCounted
const Activation=preload("res://scripts/adaptive/activation.gd")
const Hibernation=preload("res://scripts/adaptive/hibernation.gd")
const Events=preload("res://scripts/adaptive/world_events.gd")
const Demography=preload("res://scripts/chronicles/demography.gd")
var activation:=Activation.new()
var events:=Events.new()
var summaries: Dictionary={}
var last_active_steps:=0
var last_dormant_steps:=0
var positioned:=false
var topology_size: int=-1
func setup(regions: Dictionary,day: int) -> void:
	events.ensure(regions,day)
	for r in regions.values(): cache(r)
func cache(r: Dictionary) -> void:
	summaries[r.id]=Demography.measure(r)
	summaries[r.id]["last_day"]=r.last_day
func update(observer: Vector3,world,day: int,force: bool=true) -> void:
	var point:=Vector2(observer.x,observer.z)
	if not force and positioned and topology_size==world.regions.size() and point.distance_squared_to(activation.observer)<64.0: return
	positioned=true
	topology_size=world.regions.size()
	activation.update(point,world.regions,world.home)
	for id in activation.active:
		if world.regions.has(id):
			var r: Dictionary=world.regions[id]
			if int(r.last_day)<day:
				Hibernation.region(r,day)
				cache(r)
		if world.ecosystem.habitats.has(id):
			var h: Dictionary=world.ecosystem.habitats[id]
			if int(h.last_day)<0: h.last_day=world.last_day
			if int(h.last_day)<day: Hibernation.habitat(h,day)
func home_active() -> bool:
	return activation.active.has(Activation.HOME)
func count(regions: Dictionary) -> int:
	var result:=0
	for r in regions.values():
		result+=int(summaries.get(r.id,{}).get("population",0))
	return result
func distant_day(world,day: int,rain: float,temp: float) -> void:
	for event in events.daily(world.regions,world.ecosystem.habitats,activation.active,day,rain,temp,world.civilization.forest):
		# Preserve the numerical consequences, not only the display string.
		world.chronicles.record(day,event.region,event.kind,event.text,event)
	world.civilization.routes.sync_conditions(world.regions,day)
func refresh_resources(r: Dictionary) -> void:
	# Update cheap summaries even when a shipment or disaster changes a
	# sleeping region, without a resident scan.
	if not summaries.has(r.id): return
	var summary: Dictionary=summaries[r.id]
	summary.food=r.food
	summary.treasury=r.treasury
	summary.homes=r.lots.size()
	summary["damaged_homes"]=r.get("damaged_lots",{}).size()
func report(world) -> String:
	var lines: Array[String]=["Setor: %s · raio ativo %.0f m" % [str(activation.sector),activation.radius],"Setores de natureza ativos: %d" % activation.active_sectors.size(),"Vila inicial: "+("ativa" if home_active() else "hibernada"),"Último ciclo: %d regiões simuladas · %d hibernadas" % [last_active_steps,last_dormant_steps]]
	for r in world.regions.values():
		lines.append("%s · %s · último dia reconciliado %d" % [r.name,activation.mode(r.id,r.center),r.last_day])
	lines.append("\nGrandes acontecimentos distantes")
	for event in events.news.slice(-20): lines.append("Dia %d · %s" % [event.day,event.text])
	return "\n".join(lines)
func snapshot() -> Dictionary:
	return {"version":1,"radius":activation.radius,"active":activation.active.duplicate(),"events":events.snapshot(),"summaries":summaries.duplicate(true),"active_steps":last_active_steps,"dormant_steps":last_dormant_steps}
func restore(data: Dictionary,regions: Dictionary,day: int) -> void:
	if data.get("version",0)!=1:
		setup(regions,day)
		return
	activation.radius=float(data.radius)
	activation.active=data.active.duplicate()
	events.restore(data.events)
	summaries=data.summaries.duplicate(true)
	last_active_steps=int(data.active_steps)
	last_dormant_steps=int(data.dormant_steps)
static func valid(data: Dictionary,regions: Dictionary) -> bool:
	if data.get("version")!=1 or not data.get("active") is Dictionary or not data.get("summaries") is Dictionary or not data.get("events") is Dictionary: return false
	if not is_finite(float(data.get("radius",0))) or float(data.radius)<128 or float(data.radius)>2048: return false
	for id in data.active:
		if id!="vila_inicial" and not regions.has(id): return false
	return Events.valid(data.events,regions)
