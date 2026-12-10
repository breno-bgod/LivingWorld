extends RefCounted
const Goals=preload("res://scripts/life/goals.gd")
const Profile=preload("res://scripts/life/profile.gd")
# Regional reserves and treasuries are independent; no access to the main
# village inventory. Production happens only once per simulated day.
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
