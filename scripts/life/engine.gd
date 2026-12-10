extends RefCounted
const Profile=preload("res://scripts/life/profile.gd")
const Needs=preload("res://scripts/life/needs.gd")
const Goals=preload("res://scripts/life/goals.gd")
const Chronicle=preload("res://scripts/life/chronicle.gd")
const Relationships=preload("res://scripts/life/relationships.gd")
const SpatialIndex=preload("res://scripts/life/spatial_index.gd")
const Memory=preload("res://scripts/social_memory.gd")
var spatial:=SpatialIndex.new()
var contact_clock:=0.0
var decision_cursor:=0
var decision_budget:=8
var last_decisions:=0
var initialized:=false

func register(person: Dictionary,seed_value: int,day: int) -> void:
	Profile.ensure(person,seed_value,day)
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
			if not a.alive or not is_instance_valid(a.actor): continue
			for id in spatial.query(a.actor.position,3.0,10):
				if id<=a.id: continue
				Relationships.encounter(a,village.people[id],village,village.day)
		Memory.exchange(village.people,village.day,spatial)

func decision_interval(person: Dictionary,observer: Vector3) -> float:
	var pos: Vector3=person.actor.position
	if not observer.is_finite() or observer.distance_squared_to(pos)>60.0*60.0: return 3.2+float(person.id%7)*.16
	return .8+float(person.id%6)*.12

func decide_batch(village,hour: float,observer: Vector3,storm: float,sawyer: int) -> void:
	var count: int=village.people.size()
	if count==0: return
	for i in range(count):
		var p: Dictionary=village.people[(decision_cursor+i)%count]
		if not p.alive or p.age<2 or float(p.get("decision_wait",0.0))>0.0 or p.get("task","")=="escape": continue
		var result: Dictionary=village.mind.decide(p,village,hour,observer,storm,sawyer)
		p.task=result.task
		p.decision_reason=result.reason
		p.decision_target=result.target
		p.decision_wait=decision_interval(p,observer)
		last_decisions+=1
		if last_decisions>=decision_budget:
			decision_cursor=(decision_cursor+i+1)%count
			return
	decision_cursor=(decision_cursor+1)%count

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
