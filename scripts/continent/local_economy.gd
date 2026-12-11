extends RefCounted
const Goals=preload("res://scripts/life/goals.gd")
const Profile=preload("res://scripts/life/profile.gd")
# Regional reserves and treasuries are independent; no access to the main
# village inventory. Production happens only once per simulated day.
static func frontier(region: Dictionary, day: int, rain: float, temperature: float = 22.0) -> Array[String]:
	var news: Array[String] = []
	var live: Array = region.people.filter(func(p): return p.alive)
	var workers: Array = live.filter(func(p): return Profile.working_age(p) and p.health>30 and not p.has("wild_home"))
	for survivor in live.filter(func(p): return p.has("wild_home")):
		survive_alone(survivor, day, rain, temperature)
	live = live.filter(func(p): return not p.has("wild_home"))
	if workers.is_empty():
		return news
	var foragers := 0
	var cook_id := -1
	if region.get("hearth", false) and region.get("raw_food", 0) > 0:
		var cooked := mini(int(region.raw_food), workers.size()+1)
		region.raw_food -= cooked
		region.food = mini(600, region.food+cooked)
		cook_id = workers[day%workers.size()].id
	var woodcutters := 0
	var building := int(region.built_lots)
	var collecting: bool = region.food < live.size()*2
	for person in workers:
		var drive := Goals.choose_ambition(person)
		var apparent := temperature-rain*6.0
		var has_roof := int(person.home_slot) < building
		var cold := maxf(0.0, 8.0-apparent)
		if (not has_roof and rain > .63 and Profile.trait_value(person,"courage") < .52) or (cold > 3.0 and not region.get("hearth",false)):
			person.task = "lenhador"
			woodcutters += 1
		elif apparent > 35.0 and person.get("thirst",0.0) > 35.0:
			person.task = "água"
			region.water = mini(600,region.water+2)
		elif person.id == cook_id:
			person.task = "cozinheiro"
		elif (building*3 < live.size() or not region.get("hearth", false)) and person.id == workers[day%workers.size()].id:
			person.task = "lenhador"
			woodcutters += 1
		elif collecting and (person.id%3!=1 or building==0):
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
	if not region.get("hearth", false) and region.wood >= 1:
		region.wood -= 1
		region["hearth"] = true
		news.append("%s acendeu a fogueira do povoado." % region.name)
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
		if p.money >= 1 and food and day%3 == p.id%3:
			p.money -= 1
			region.treasury += 1
		p.hunger = maxf(0.0,p.hunger-23.0) if food else minf(100.0,p.hunger+15.0)
		var dry := int(p.home_slot) < int(region.built_lots)
		frontier_vitals(p, dry, region.get("hearth",false), water, temperature, rain)
		p.health = clampf(p.health+(1.0 if food and water else -2.3)-maxf(0.0,p.hunger-65.0)*.06,0.0,100.0)
		if not p.has("wild_home"):
			p.happiness = clampf(p.happiness+(0.8 if food and water and region.built_lots>0 else -.6),0.0,100.0)
	if region.food<live.size() and day%7==0:
		news.append("%s reduziu as reservas e priorizou a coleta para enfrentar a escassez." % region.name)
	region.food_price = clampi(roundi(4.0-region.food/maxf(1.0,live.size()*2.0)),1,5)
	return news

static func frontier_vitals(person: Dictionary, dry: bool, fire: bool, drank: bool, temperature: float, rain: float) -> void:
	var apparent := temperature-(0.0 if dry else rain*8.0)
	if fire and apparent < 20.0:
		apparent = minf(20.0, apparent+10.0)
	var thirst := clampf(float(person.get("thirst",0.0))+(-27.0 if drank else 24.0)+maxf(0.0,apparent-31.0),0.0,100.0)
	var sleepiness := clampf(float(person.get("sleepiness",0.0))+(-24.0 if dry else rain*27.0-7.0),0.0,100.0)
	person["thirst"] = thirst
	person["sleepiness"] = sleepiness
	var harm := maxf(0.0,7.0-apparent)*.26+maxf(0.0,apparent-36.0)*.28
	harm += maxf(0.0,thirst-73.0)*.10+maxf(0.0,sleepiness-82.0)*.08
	person.health = maxf(0.0,person.health-harm)

static func survive_alone(person: Dictionary, day: int, rain: float, temperature: float) -> void:
	var supplies: Dictionary = person.get("wilderness", {"wood":0,"fire":false,"shelter":false,"food":0,"water":1,"raw":0})
	person["wilderness"] = supplies
	if supplies.raw > 0 and supplies.fire:
		person.task = "cozinheiro"
		supplies.food = mini(5, supplies.food+supplies.raw)
		supplies.raw = 0
	elif person.hunger > 37.0 or supplies.food == 0:
		person.task = "coletor"
		supplies.food = mini(5, supplies.food+2)
	elif not supplies.shelter or not supplies.fire:
		person.task = "lenhador"
		supplies.wood += 1
		if not supplies.fire and supplies.wood >= 1:
			supplies.fire = true
			supplies.wood -= 1
		elif supplies.wood >= 3:
			supplies.shelter = true
			supplies.wood -= 3
	supplies.water = mini(5, supplies.water+1+int(rain>.4))
	if supplies.food > 0:
		supplies.food -= 1
		person.hunger = maxf(0.0,person.hunger-23.0)
	else:
		person.hunger = minf(100.0,person.hunger+15.0)
	supplies.water -= 1
	frontier_vitals(person, supplies.shelter, supplies.fire, true, temperature, rain)
	person.health = clampf(person.health+(1.0 if person.hunger < 55.0 else -2.0), 0.0, 100.0)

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
