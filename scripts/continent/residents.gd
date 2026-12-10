extends RefCounted
const Profile=preload("res://scripts/life/profile.gd")
const Chronicle=preload("res://scripts/life/chronicle.gd")
static func create(region: Dictionary,age: float,sex: int,career: String,parents: Array,rng: RandomNumberGenerator,day: int) -> Dictionary:
	var id: int=region.people.size()
	var p: Dictionary={"id":id,"uid":region.id+":"+str(id),"name":region.names[id%region.names.size()]+" "+str(id+1),"age":age,"sex":sex,"career":career,"parents":parents.duplicate(),"partner":-1,"due":-1,"pregnancy_partner":-1,"last_birth":day-600,"alive":true,"money":0 if age==0.0 else 12,"health":100.0,"hunger":0.0,"happiness":70.0,"education":0.0,"ill":false,"home_slot":id%region.lots.size(),"task":"descanso","courtship":0,"candidate":-1,"goal":"Construir uma vida estável","goal_progress":0.0}
	Profile.ensure(p,int(region.seed),day)
	p.life.region_id=region.id
	p.origin_region=region.id
	p.parent_uids=[]
	p.ancestor_depth={}
	p.migration_day=-1000
	for parent in parents:
		var ancestor: Dictionary=region.people[parent]
		p.parent_uids.append(ancestor.uid)
		p.ancestor_depth[ancestor.uid]=1
		for uid in ancestor.get("ancestor_depth",{}):
			var depth: int=int(ancestor.ancestor_depth[uid])+1
			if depth<=4: p.ancestor_depth[uid]=mini(int(p.ancestor_depth.get(uid,4)),depth)
	p.ancestor_uids=p.ancestor_depth.keys()
	if parents.size()>0:
		p.home_slot=region.people[parents[0]].home_slot
		for trait_key in Profile.TRAITS:
			var mean: float=Profile.trait_value(region.people[parents[0]],trait_key)
			if parents.size()>1: mean=(mean+Profile.trait_value(region.people[parents[1]],trait_key))*.5
			p.life.traits[trait_key]=clampf(mean+rng.randf_range(-.18,.18),.05,.98)
	p.goal="Aprender um ofício" if age<18 else ("Poupar 40 moedas" if Profile.trait_value(p,"ambition")>.55 else "Fortalecer a família")
	Chronicle.record(p,day,"nascimento" if age==0.0 else "registro","Nasceu em "+region.name+"." if age==0.0 else "Registro iniciado em "+region.name+".")
	region.people.append(p)
	return p
static func pair(region: Dictionary,a: Dictionary,b: Dictionary,day: int) -> void:
	a.partner=b.id
	b.partner=a.id
	b.home_slot=a.home_slot
	Chronicle.record(a,day,"união","Formou família com "+b.name,b.id)
	Chronicle.record(b,day,"união","Formou família com "+a.name,a.id)
static func ancestors(region: Dictionary,id: int) -> Array:
	var found: Array=[]
	var frontier: Array=[id]
	for depth in range(4):
		var next: Array=[]
		for k in frontier:
			for parent in region.people[k].parents:
				if parent>=0 and parent<region.people.size() and parent!=id and not found.has(parent):
					found.append(parent)
					next.append(parent)
		frontier=next
		if frontier.is_empty(): break
	return found
static func related(region: Dictionary,a: int,b: int) -> bool:
	var first: Dictionary=region.people[a]
	var second: Dictionary=region.people[b]
	var aa: Array=first.get("ancestor_uids",[])
	var bb: Array=second.get("ancestor_uids",[])
	if a==b or first.uid in bb or second.uid in aa: return true
	for uid in aa:
		if uid in bb: return true
	return false
static func seed_people(region: Dictionary,day: int) -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=int(region.seed)
	var ages: Array=[28,26,36,34,48,45,66,63,8,12,4,16,22,24,31,30]
	for i in range(ages.size()):
		var parents: Array=[0,1] if i in [8,10] else ([2,3] if i in [9,11] else [])
		var role: String="morador" if ages[i]<18 or ages[i]>=65 else region.jobs[i%region.jobs.size()]
		create(region,float(ages[i]),i%2,role,parents,rng,day)
	for ids in [[0,1],[2,3],[4,5],[6,7]]: pair(region,region.people[ids[0]],region.people[ids[1]],day)
static func daily(region: Dictionary,day: int,rng: RandomNumberGenerator) -> void:
	var live: Array=region.people.filter(func(p): return p.alive)
	var births: Array=[]
	for p in live:
		p.age+=1.0/360.0
		if p.health<=0 or p.age>=105 or (p.age>65 and rng.randf()<.00004*exp((p.age-65.0)/12.0)):
			p.alive=false
			region.deaths+=1
			Chronicle.record(p,day,"morte","Faleceu.")
			var heir: int=p.partner
			if heir>=0 and region.people[heir].alive:
				region.people[heir].partner=-1
			else:
				heir=-1
				for child in live:
					if child.alive and p.id in child.parents: heir=child.id; break
			if heir>=0:
				region.people[heir].money+=p.money
				Chronicle.record(region.people[heir],day,"herança","Herdou os bens de "+p.name,p.id)
			else: region.treasury+=p.money
			p.money=0
			p.partner=-1
			continue
		if p.due>=0 and day>=p.due:
			if live.size()+births.size()<96:
				var parents: Array=[p.id]
				if p.pregnancy_partner>=0: parents.append(p.pregnancy_partner)
				births.append(parents)
			p.due=-1
			p.last_birth=day
		if p.sex==1 and p.age>=18 and p.age<46 and p.partner>=0 and p.due<0 and day-p.last_birth>540 and live.size()<96:
			var mate: Dictionary=region.people[p.partner]
			if mate.alive and p.health>65.0 and mate.health>65.0 and p.hunger<30.0 and rng.randf()<.0025:
				p.due=day+270
				p.pregnancy_partner=p.partner
				Chronicle.record(p,day,"gestação","Iniciou uma gestação.")
		if p.age>=6 and p.age<18:
			p.education=minf(100.0,p.education+.18)
			p.task="estudo"
		elif p.age<6: p.task="brincadeira"
		elif p.age>=65: p.task="descanso"
		else:
			if p.career=="morador":
				var learned: String=region.jobs[p.id%region.jobs.size()]
				for parent in p.parents:
					if region.people[parent].career in region.jobs: learned=region.people[parent].career; break
				p.career=learned
				p.goal="Poupar 40 moedas"
				Chronicle.record(p,day,"profissão","Escolheu trabalhar como "+learned+".")
			p.task=p.career
			var skills: Dictionary=p.life.skills
			skills[p.career]=minf(100.0,float(skills.get(p.career,0.0))+.12)
		if p.goal=="Poupar 40 moedas": p.goal_progress=clampf(float(p.money)/40.0,0,1)
		elif p.goal=="Aprender um ofício": p.goal_progress=clampf(p.education/50.0,0,1)
		else: p.goal_progress=1.0 if p.partner>=0 else .0
		if p.goal_progress>=1.0 and not p.get("goal_recorded",false):
			p.goal_recorded=true
			Chronicle.record(p,day,"conquista","Concluiu: "+p.goal)
	for parents in births:
		var child:=create(region,0.0,rng.randi_range(0,1),"morador",parents,rng,day)
		region.births+=1
		for id in parents: Chronicle.record(region.people[id],day,"filho","Nasceu "+child.name,child.id)
	# Weekly, limited local matching. No global all-pairs scan.
	if day%7==0:
		var eligible: Array=live.filter(func(p): return p.alive and p.age>=18 and p.age<65 and p.partner<0 and p.health>40 and p.happiness>30)
		for p in eligible:
			if p.partner>=0: continue
			var best: Dictionary={}
			for other in eligible:
				if other.id==p.id or other.partner>=0 or other.sex==p.sex or absf(other.age-p.age)>24.0: continue
				if related(region,p.id,other.id): continue
				best=other
				break
			if best.is_empty(): continue
			if p.candidate!=best.id or best.candidate!=p.id:
				p.candidate=best.id
				best.candidate=p.id
				p.courtship=0
				best.courtship=0
			# One increment per pair per week.
			if p.id>best.id: continue
			p.courtship+=1
			best.courtship=p.courtship
			if p.courtship>=4: pair(region,p,best,day)
