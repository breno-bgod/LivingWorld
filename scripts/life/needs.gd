extends RefCounted
const Profile=preload("res://scripts/life/profile.gd")
const DecisionFilter=preload("res://scripts/life/decision_filter.gd")
static func daily(person: Dictionary,village,day: int) -> void:
	var life: Dictionary=person.life
	if life.last_daily==day: return
	life.last_daily=day
	# Existing food, water, medicine and health ledger is preserved.
	var frontier = village.get("frontier")
	if frontier != null:
		var ration: Vector2 = frontier.take_ration(person)
		person.hunger = maxf(0,person.hunger-20) if ration.x>0 else minf(100,person.hunger+18)
		person.thirst = maxf(0,person.thirst-24) if ration.y>0 else minf(100,person.thirst+23)
	else:
		if village.commerce.meal(village,person): person.hunger=maxf(0,person.hunger-20)
		else: person.hunger=minf(100,person.hunger+18)
		if village.water>1:
			village.water-=1
			person.thirst=maxf(0,person.thirst-20)
		else: person.thirst=minf(100,person.thirst+23)
	if village.rng.randf()<.002 and not person.ill:
		person.ill=true
		# Fase 8 (Fase 3): ficar doente é um gatilho — desbloqueia a
		# biblioteca "cura" nível 0 para o próprio NPC.
		DecisionFilter.apply_trigger(person,"alguem_doente",day)
	if person.ill and village.medicine>=1:
		village.medicine-=1
		person.ill=false
	# Fase 8 (Fase 3): 2 dias seguidos com fome >= 90 desbloqueia a
	# biblioteca "cozinha" nível 0 ("passou_fome").
	if person.hunger>=90.0:
		person["hungry_days"]=int(person.get("hungry_days",0))+1
		if int(person["hungry_days"])>=2:
			DecisionFilter.apply_trigger(person,"passou_fome",day)
			person["hungry_days"]=0
	else:
		person["hungry_days"]=0
	person.health=clampf(person.health+(1.0 if not person.ill else -4.0)-maxf(0,person.hunger-70)*.1-maxf(0,person.thirst-65)*.15,0,100)
	life.social=clampf(life.social-(3.0+Profile.trait_value(person,"social")*6.0),0,100)
	life.leisure=clampf(life.leisure-5.0,0,100)
	var pressure: float=maxf(person.hunger,person.thirst)*.35+(100.0-person.health)*.25+(100.0-float(life.social))*.20
	life.stress=clampf(lerpf(float(life.stress),pressure,.23),0,100)
	person.happiness=clampf(person.happiness+(1.0 if person.hunger<40 else -2.0)-(1.0 if life.social<25 else 0.0),0,100)
static func social(person: Dictionary,day: int) -> void:
	person.life.social=minf(100.0,float(person.life.social)+24.0)
	person.life.last_social_day=day
	person.happiness=minf(100.0,person.happiness+2.0)
static func leisure(person: Dictionary,day: int) -> void:
	person.life.leisure=minf(100.0,float(person.life.leisure)+30.0)
	person.life.stress=maxf(0.0,float(person.life.stress)-8.0)
	person.life.last_leisure_day=day
static func study(person: Dictionary,day: int) -> void:
	person.education=minf(100.0,person.education+.12)
	person.life.learning=minf(100.0,float(person.life.learning)+.4)
	person.life.last_study_day=day
