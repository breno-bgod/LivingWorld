extends RefCounted
const Goals=preload("res://scripts/life/goals.gd")
const Profile=preload("res://scripts/life/profile.gd")
# Regional reserves and treasuries are independent; no access to the main
# village inventory. Production happens only once per simulated day.
static func frontier(region: Dictionary, day: int, rain: float) -> Array[String]:
	var news: Array[String] = []
	var live: Array = region.people.filter(func(p): return p.alive)
	var workers: Array = live.filter(func(p): return Profile.working_age(p) and p.health>30)
	if workers.is_empty():
		return news
	var foragers := 0
	var woodcutters := 0
	var building := int(region.built_lots)
	var collecting: bool = region.food < live.size()*2
	for person in workers:
		var drive := Goals.choose_ambition(person)
		if collecting and (person.id%3!=1 or building==0):
			person.task = "coletor"
			foragers += 1
		elif building*3 < live.size() and (drive=="family" or person.id%2==0):
			person.task = "lenhador"
			woodcutters += 1
		elif drive=="enterprise" and building > 0 and region.wood > 0:
			person.task = "artesão"
			region.wood -= 1
			region.goods = mini(600,region.goods+2)
			if region.treasury >= 1 and day%3==person.id%3:
				region.treasury -= 1
				person.money += 1
				Goals.advance_ambition(person,1.0,day)
		else:
			person.task = "coletor"
			foragers += 1
	region.last_production = floori(foragers*(1.9+rain*.55)+building*.86)
	region.food = mini(600,region.food+region.last_production)
	region.water = mini(600,region.water+ceili(workers.size()*(.82+rain*.76)+float(building)*.90))
	region.wood = mini(600,region.wood+woodcutters)
	if building*3 < live.size() and building<region.lots.size() and region.wood>=3:
		region.wood -= 3
		region.built_lots += 1
		news.append("%s ergueu %s e passou a abrigar mais pessoas." % [region.name,"o primeiro abrigo" if building==0 else "um novo abrigo"])
		for p in live:
			if not p.has("wild_home") and Goals.choose_ambition(p)=="family":
				Goals.advance_ambition(p,1.0,day)
	for p in live:
		var food: bool = region.food > 0
		var water: bool = region.water > 0
		region.food -= int(food)
		region.water -= int(water)
		p.hunger = maxf(0.0,p.hunger-23.0) if food else minf(100.0,p.hunger+15.0)
		p.health = clampf(p.health+(1.0 if food and water else -2.3)-maxf(0.0,p.hunger-65.0)*.06,0.0,100.0)
		if not p.has("wild_home"):
			p.happiness = clampf(p.happiness+(0.8 if food and water and region.built_lots>0 else -.6),0.0,100.0)
	if region.food<live.size() and day%7==0:
		news.append("%s reduziu as reservas e priorizou a coleta para enfrentar a escassez." % region.name)
	region.food_price = clampi(roundi(4.0-region.food/maxf(1.0,live.size()*2.0)),1,5)
	return news

static func daily(region: Dictionary,day: int,rain: float,temperature: float,rng: RandomNumberGenerator) -> void:
	var live: Array=region.people.filter(func(p): return p.alive)
	var workers: Array=live.filter(func(p): return Profile.working_age(p) and p.health>30)
	var climate: float=clampf(1.0-absf(rain-.45)*.45-absf(temperature-22.0)*.008,.40,1.15)
	var produced:=0
	for p in workers:
		var output:=0
		match p.career:
			"agricultor","coletor":
				output=roundi((3.0+float(p.life.skills.get(p.career,0.0))*.015)*climate)
				produced+=output
			"lenhador": region.wood+=2; output=2
			"pedreiro": region.stone+=2; output=2
			"artesão":
				if region.wood>0:
					region.wood-=1
					region.goods+=2
					output=2
				else: region.goods+=1; output=1
			"comerciante": output=1
		if output>0 and region.treasury>=2:
			region.treasury-=2
			p.money+=2
	region.food=mini(600,region.food+produced)
	region.water=mini(600,region.water+roundi(float(live.size())*(.85+rain*.8)))
	region.last_production=produced
	var desired:=clampi(roundi(3.4-float(region.food)/maxf(1.0,float(live.size())*1.4)),1,5)
	region.food_price=roundi(move_toward(float(region.food_price),float(desired),1.0))
	for p in live:
		if region.food>0:
			region.food-=1
			var payer: Dictionary=p
			if p.age<18 and not p.parents.is_empty():
				for parent in p.parents:
					if region.people[parent].alive: payer=region.people[parent]; break
			if payer.money>=region.food_price:
				payer.money-=region.food_price
				region.treasury+=region.food_price
			p.hunger=maxf(0.0,p.hunger-20.0)
		else: p.hunger=minf(100.0,p.hunger+13.0)
		var hydrated: bool=region.water>0
		if hydrated: region.water-=1
		p.health=clampf(p.health+(1.0 if hydrated and p.hunger<40.0 else -2.0)-maxf(0.0,p.hunger-65.0)*.07,0.0,100.0)
		p.happiness=clampf(p.happiness+(0.4 if p.hunger<35.0 else -1.0),0.0,100.0)
		if p.age>=18 and p.money>=10 and region.goods>0 and day%9==p.id%9:
			p.money-=3
			region.treasury+=3
			region.goods-=1
			p.happiness=minf(100.0,p.happiness+3.0)
	region.wood=mini(600,region.wood)
	region.stone=mini(600,region.stone)
	region.goods=mini(600,region.goods)
	# Regional professions respond to prolonged scarcity; not scripted per person.
	if day%7==0 and region.food<live.size()*2:
		var food_job: String="coletor" if region.id=="bosque" else "agricultor"
		var candidates: Array=workers.filter(func(p): return p.career not in ["agricultor","coletor"])
		candidates.sort_custom(func(a,b): return Goals.job_appeal(a,food_job,true,false)>Goals.job_appeal(b,food_job,true,false))
		for p in candidates:
			if rng.randf()<.35:
				p.career=food_job
				p.life.last_career_change=day
				break
