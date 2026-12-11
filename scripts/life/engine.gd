extends RefCounted
const Profile=preload("res://scripts/life/profile.gd")
const Needs=preload("res://scripts/life/needs.gd")
const Goals=preload("res://scripts/life/goals.gd")
const Chronicle=preload("res://scripts/life/chronicle.gd")
const DecisionBridge=preload("res://scripts/life/decision_bridge.gd")
const ProfileMigration=preload("res://scripts/life/profile_migration.gd")
const Relationships=preload("res://scripts/life/relationships.gd")
const SpatialIndex=preload("res://scripts/life/spatial_index.gd")
const Memory=preload("res://scripts/social_memory.gd")
var spatial:=SpatialIndex.new()
var contact_clock:=0.0
var decision_cursor:=0
var decision_budget:=8
# Soft wall-clock guard; zero preserves count-only scheduling.
var decision_time_budget_usec: int=0
var processing_manager: RefCounted
var virtual_time_budget_usec: int=1500
var last_decisions:=0
var initialized:=false
# Runtime scheduling only. Individual tasks, cargo, timers and needs remain
# in the existing person records. No second economy or replacement NPCs.
const VIRTUAL_INTERVAL: float=.50
const VIRTUAL_BUDGET: int=8
var execution_cursor:=0
var execution_debt: Dictionary={}
var near_ids: Dictionary={}
var last_physical_steps:=0
var last_virtual_steps:=0
var weather_debt: Dictionary={}
var weather_cursor:=0
func classify(people: Array,observer: Vector3,radius: float,overview: bool) -> void:
	near_ids.clear()
	for p in people:
		if not p.alive: continue
		var position:=SpatialIndex.position_of(p)
		var gap:=Vector2(position.x-observer.x,position.z-observer.z)
		if not observer.is_finite() or (not overview and gap.length_squared()<=radius*radius):
			near_ids[p.id]=true
func execution_batch(people: Array,dt: float,observer: Vector3,radius: float,overview: bool=false) -> Array:
	classify(people,observer,radius,overview)
	last_physical_steps=0
	last_virtual_steps=0
	var batch: Array=[]
	var count: int=people.size()
	if count==0: return batch
	for p in people:
		if not p.alive:
			execution_debt.erase(p.id)
			weather_debt.erase(p.id)
			continue
		var debt: float=float(execution_debt.get(p.id,0.0))+dt
		if near_ids.has(p.id):
			# Repay pending logical time gradually when a resident becomes visible.
			var slice:=minf(debt,dt+.08)
			batch.append({"id":p.id,"dt":slice,"physical":true})
			execution_debt[p.id]=maxf(0.0,debt-slice)
			last_physical_steps+=1
		else: execution_debt[p.id]=debt
	var scanned:=0
	while scanned<count and last_virtual_steps<VIRTUAL_BUDGET:
		var p: Dictionary=people[execution_cursor%count]
		execution_cursor=(execution_cursor+1)%count
		scanned+=1
		if not p.alive or near_ids.has(p.id): continue
		var debt: float=execution_debt.get(p.id,0.0)
		if debt+.000001<VIRTUAL_INTERVAL: continue
		var slice:=minf(debt,VIRTUAL_INTERVAL)
		batch.append({"id":p.id,"dt":slice,"physical":false})
		execution_debt[p.id]=maxf(0.0,debt-slice)
		last_virtual_steps+=1
	return batch
func defer_virtual(step: Dictionary) -> void:
	# execution_batch reserved this time; refund it if the CPU lane yields.
	var id: int=step.id
	execution_debt[id]=float(execution_debt.get(id,0.0))+float(step.dt)
	last_virtual_steps=maxi(0,last_virtual_steps-1)

func weather_batch(people: Array,dt: float,observer: Vector3,radius: float,overview: bool=false) -> Array:
	var batch: Array=[]
	for p in people:
		if not p.alive: continue
		var pos:=SpatialIndex.position_of(p)
		var gap:=Vector2(pos.x-observer.x,pos.z-observer.z)
		var physical:=not overview and gap.length_squared()<=radius*radius
		var debt: float=float(weather_debt.get(p.id,0.0))+dt
		if physical or debt>=1.0:
			batch.append({"id":p.id,"dt":debt,"physical":physical})
			weather_debt[p.id]=0.0
		else: weather_debt[p.id]=debt
	return batch

func register(person: Dictionary,seed_value: int,day: int) -> void:
	Profile.ensure(person,seed_value,day)
	# Fase 8 (Fase 4): a migração roda DEPOIS de ensure() — ensure()
	# recria a ficha do zero quando version != 1, então migrar antes
	# seria apagado. Saves antigos (v1) ganham os campos de
	# conhecimento e sobem para version 2.
	ProfileMigration.migrate_person(person)
	Chronicle.observe(person,day)
	Goals.review(person,day)

func tick(village,dt: float) -> void:
	contact_clock+=dt
	last_decisions=0
	if not initialized or contact_clock>=2.0:
		initialized=true
		contact_clock=fmod(contact_clock,2.0)
		spatial.rebuild(village.people)
		# Only actual local contacts, never every pair on the continent.
		for a in village.people:
			if not a.alive: continue
			for id in spatial.query(SpatialIndex.position_of(a),3.0,10):
				if id<=a.id: continue
				Relationships.encounter(a,village.people[id],village,village.day)
		Memory.exchange(village.people,village.day,spatial)

func decision_interval(person: Dictionary,observer: Vector3) -> float:
	var pos: Vector3=SpatialIndex.position_of(person)
	if not observer.is_finite() or observer.distance_squared_to(pos)>60.0*60.0: return 3.2+float(person.id%7)*.16
	return .8+float(person.id%6)*.12

func decide_batch(village,hour: float,observer: Vector3,storm: float,sawyer: int) -> void:
	var count: int=village.people.size()
	if count==0: return
	var started:=Time.get_ticks_usec()
	if processing_manager!=null: processing_manager.begin_lane("decisions",decision_budget,decision_time_budget_usec)
	for i in range(count):
		var p: Dictionary=village.people[(decision_cursor+i)%count]
		if not p.alive or p.age<2 or float(p.get("decision_wait",0.0))>0.0 or p.get("task","")=="escape": continue
		var result: Dictionary=DecisionBridge.filtered_decide(village.mind,p,village,hour,observer,storm,sawyer)
		p.task=result.task
		p.decision_reason=result.reason
		p.decision_target=result.target
		# Fase 8 (Fase 4): a aula precisa da habilidade em
		# person["teach_skill"]; sem ela o act() "teach" falha sem erro.
		if p.task=="teach" and result.has("skill"): p["teach_skill"]=result["skill"]
		p.decision_wait=decision_interval(p,observer)
		last_decisions+=1
		if processing_manager!=null: processing_manager.take("decisions")
		# Complete at least one decision, then yield fairly at the cursor.
		var stop: bool=last_decisions>=decision_budget or (decision_time_budget_usec>0 and Time.get_ticks_usec()-started>=decision_time_budget_usec)
		if processing_manager!=null: stop=not processing_manager.can_run("decisions")
		if stop:
			decision_cursor=(decision_cursor+i+1)%count
			if processing_manager!=null: processing_manager.end_lane("decisions")
			return
	decision_cursor=(decision_cursor+1)%count
	if processing_manager!=null: processing_manager.end_lane("decisions")

func daily(village,day: int) -> void:
	var counts: Dictionary={"live":0}
	for p in village.people:
		if not p.alive: continue
		counts.live+=1
		counts[p.career]=int(counts.get(p.career,0))+1
	for p in village.people:
		if not p.alive: continue
		Relationships.prune(p,day)
		if day-int(p.life.last_review)>=7:
			p.life.last_review=day
			Goals.career_review(p,village,day,counts)
		Chronicle.observe(p,day)
		Goals.review(p,day)

func describe(person: Dictionary) -> String:
	return Profile.summary(person)+"\n"+Goals.summary(person)+"\n"+Chronicle.describe(person)
