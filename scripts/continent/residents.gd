extends RefCounted
const Profile=preload("res://scripts/life/profile.gd")
const Chronicle=preload("res://scripts/life/chronicle.gd")
const Goals=preload("res://scripts/life/goals.gd")
const Relationships=preload("res://scripts/life/relationships.gd")
const Memory=preload("res://scripts/social_memory.gd")
const Talk = preload("res://scripts/life/conversation.gd")
const Races=preload("res://scripts/life/races.gd")
const NameGenerator=preload("res://scripts/life/name_generator.gd")
## Fase 13: chave de tribo para pesos de raça/sobrenome a partir da
## vocação da região do continente (floresta -> elfo, pedra -> anão).
static func tribe_key_for(region: Dictionary) -> String:
	var specialty := String(region.get("specialty", "")).to_lower()
	if specialty.contains("pedra") or specialty.contains("mina") or specialty.contains("ferro") or specialty.contains("montanha"):
		return "montanha"
	if specialty.contains("madeira") or specialty.contains("floresta") or specialty.contains("caça") or specialty.contains("caca"):
		return "floresta"
	if specialty.contains("peixe") or specialty.contains("pesca"):
		return "praia"
	if specialty.contains("comércio") or specialty.contains("comercio") or specialty.contains("estrada"):
		return "areia"
	return "central"


static func create(region: Dictionary,age: float,sex: int,career: String,parents: Array,rng: RandomNumberGenerator,day: int) -> Dictionary:
	var id: int=region.people.size()
	# Fase 13: raça por herança ou pela vocação da região; nome com
	# sabor da raça e sem sufixo numérico (regra do Breno).
	var tribe_key := tribe_key_for(region)
	var race_id: String
	if parents.is_empty():
		race_id = Races.roll_for_region(rng, tribe_key)
	else:
		var parent_races: Array = []
		for parent_id in parents:
			if parent_id is int and parent_id >= 0 and parent_id < region.people.size():
				parent_races.append(String(region.people[parent_id].get("race_id", "human")))
		race_id = Races.inherit(rng, parent_races, tribe_key)
	var full_name := NameGenerator.full_name_race(rng, tribe_key, race_id)
	var name_tries := 0
	while name_tries < 20 and region.people.any(func(other): return String(other.get("name", "")) == full_name):
		full_name = NameGenerator.full_name_race(rng, tribe_key, race_id)
		name_tries += 1
	if region.people.any(func(other): return String(other.get("name", "")) == full_name):
		full_name = NameGenerator.display_name(full_name, career)
	var p: Dictionary={"id":id,"uid":region.id+":"+str(id),"name":full_name,"race_id":race_id,"age":age,"sex":sex,"career":career,"parents":parents.duplicate(),"partner":-1,"due":-1,"pregnancy_partner":-1,"last_birth":day-600,"alive":true,"money":0 if age==0.0 else 12,"health":100.0,"hunger":0.0,"happiness":70.0,"education":0.0,"ill":false,"home_slot":id%region.lots.size(),"task":"descanso","courtship":0,"candidate":-1,"goal":"Construir uma vida estável","goal_progress":0.0}
	Profile.ensure(p,int(region.seed),day,region.id)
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
	Goals.review(p,day)
	update_goal_summary(p)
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
static func seed_frontier(region: Dictionary, terrain, day: int, number: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = region.seed
	for i in range(number):
		var person := create(region,25.0+float(i*7%34),i%2,"coletor",[],rng,day)
		Talk.seed(person, rng)
		if i == number-1:
			for attempt in range(28):
				var turn := rng.randf_range(0.0,TAU)
				var p: Vector2 = region.center + Vector2.from_angle(turn)*rng.randf_range(46.0,76.0)
				if p.x>14 and p.y>14 and p.x<1010 and p.y<1010 and terrain.depth(p.x,p.y)<.075:
					person["wild_home"] = p
					break
		Goals.choose_ambition(person)
	if number > 3:
		pair(region,region.people[0],region.people[1],day)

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
		if Profile.age_stage(p) in [1,2]:
			p.education=minf(100.0,p.education+.18)
			p.task="estudo"
		elif Profile.age_stage(p)==0: p.task="brincadeira"
		elif not Profile.working_age(p): p.task="descanso"
		else:
			if p.career=="morador":
				var learned: String=region.jobs[p.id%region.jobs.size()]
				for parent in p.parents:
					if region.people[parent].career in region.jobs: learned=region.people[parent].career; break
				# Preserve the inherited profession as a preference, while
				# sharing the same aptitude scoring as the local mind.
				var best: float=Goals.job_appeal(p,learned,region.food<live.size()*2,region.wood<3)+8.0
				for job in region.jobs:
					var score: float=Goals.job_appeal(p,job,region.food<live.size()*2,region.wood<3)
					if score>best: learned=job; best=score
				p.career=learned
				p.life.last_career_change=day
				Chronicle.record(p,day,"profissão","Escolheu trabalhar como "+learned+".")
			p.task=p.career
			var skills: Dictionary=p.life.skills
			skills[p.career]=minf(100.0,float(skills.get(p.career,0.0))+.12)
		Relationships.prune(p,day)
		Memory.prune(p,day)
		Goals.review(p,day)
		update_goal_summary(p)
	for parents in births:
		var child:=create(region,0.0,rng.randi_range(0,1),"morador",parents,rng,day)
		region.births+=1
		for id in parents: Chronicle.record(region.people[id],day,"filho","Nasceu "+child.name,child.id)
	# Weekly matching preserves valid mutual candidates before seeking
	# new ones. A resident cannot be assigned to multiple pairs per review.
	if day%7==0: review_courtship(region,live,day)
static func update_goal_summary(p: Dictionary) -> void:
	var goals: Array=p.life.goals
	if goals.is_empty(): return
	var goal: Dictionary=goals[0]
	for item in goals:
		if item.state=="active": goal=item; break
	p.goal=goal.label
	p.goal_progress=clampf(float(goal.progress)/maxf(1.0,float(goal.target)),0,1)
static func compatible(region: Dictionary,a: Dictionary,b: Dictionary) -> bool:
	return a.id!=b.id and a.sex!=b.sex and absf(a.age-b.age)<=24.0 and not related(region,a.id,b.id)
static func review_courtship(region: Dictionary,live: Array,day: int) -> void:
	var eligible: Array=live.filter(func(p): return p.alive and Profile.working_age(p) and p.partner<0 and p.health>40 and p.happiness>30)
	var by_id: Dictionary={}
	var reserved: Dictionary={}
	for p in eligible: by_id[p.id]=p
	for p in eligible:
		if reserved.has(p.id): continue
		var other: Dictionary=by_id.get(p.candidate,{})
		if other.is_empty() or other.candidate!=p.id or reserved.has(other.id) or not compatible(region,p,other):
			p.candidate=-1
			p.courtship=0
			continue
		reserved[p.id]=true
		reserved[other.id]=true
		var progress:=mini(int(p.courtship),int(other.courtship))+1
		p.courtship=progress
		other.courtship=progress
		if progress>=4: pair(region,p,other,day)
	for p in eligible:
		if reserved.has(p.id) or p.partner>=0: continue
		for other in eligible:
			if reserved.has(other.id) or other.partner>=0 or not compatible(region,p,other): continue
			p.candidate=other.id
			other.candidate=p.id
			p.courtship=1
			other.courtship=1
			reserved[p.id]=true
			reserved[other.id]=true
			break
