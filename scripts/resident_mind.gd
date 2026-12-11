extends RefCounted

const Memory = preload("res://scripts/social_memory.gd")
const Profile=preload("res://scripts/life/profile.gd")
const Goals=preload("res://scripts/life/goals.gd")
const SpatialIndex=preload("res://scripts/life/spatial_index.gd")
const DecisionBridge=preload("res://scripts/life/decision_bridge.gd")
const Knowledge=preload("res://scripts/life/knowledge.gd")

func decide(person: Dictionary, village, hour: float, observer: Vector3, storm: float, sawyer: int) -> Dictionary:
	if village.frontier != null:
		return village.frontier.decide(person,village,hour,observer,storm)
	var result := {"task":"wander","score":10.0,"reason":"Quero circular pela vila.","target":-1}
	var adult: bool = person.age>=18.0 and person.age<65.0
	var night := hour<6.0 or hour>=21.0
	var origin: Vector3 = SpatialIndex.position_of(person)
	var economy = village.economy
	var attitude := Memory.attitude(person,village.day)
	var fatigue := 100.0-float(person.energy)
	var home_dry: bool = economy.dry(person.home)
	if night or fatigue>43.0 or storm>.78:
		var score := 26.0 + fatigue*.54 + (34.0 if night else 0.0) + (15.0 if storm>.78 else 0.0)
		offer(result,"rest",score, "Preciso descansar." if fatigue>43.0 or night else "Quero me abrigar da tempestade.")
	if person.hunger>=42.0 and economy.has_meal() and person.get("last_extra_meal",-1)!=village.day and economy.dry(economy.granary_position):
		offer(result,"eat",65.0+person.hunger*.25,"Estou com fome e há comida no celeiro.")
	if not home_dry:
		offer(result,"shelter",76.0,"Minha casa está alagada. Vou ficar em terreno seco.")
	if storm>.65 and person.get("experiences",[]).any(func(e): return e.kind=="enchente"):
		offer(result,"shelter",54.0+storm*20.0,"Lembro da enchente. Prefiro procurar abrigo.")
	if person.get("recovery_left",0.0)>0.0:
		offer(result,"shelter",91.0,"Acabei de escapar da enchente. Preciso me recompor em abrigo.")
	for relative_id in village.life.spatial.query(origin,22.0,64):
		var relative: Dictionary=village.people[relative_id]
		if not relative.alive or relative.id==person.id: continue
		if relative.id!=person.partner and relative.id not in person.parents and person.id not in relative.parents: continue
		if origin.distance_squared_to(SpatialIndex.position_of(relative))>420.0: continue
		var position: Vector3 = SpatialIndex.position_of(relative)
		if village.terrain.depth(position.x,position.z)>.35:
			offer(result,"family",108.0,"Vi %s perto da enchente. Vou acompanhá-lo da margem." % relative.name,relative.id)
		elif not night and person.get("last_family_visit",-1)!=village.day:
			var need: float = (100.0-person.happiness)*.38 + Profile.trait_value(person,"empathy")*12.0 + (9.0 if Goals.active(person,"family") else 0.0)
			offer(result,"visit_family",17.0+need,"Quero passar um tempo com %s." % relative.name,relative.id)
	if person.get("cargo",0)>0:
		offer(result,"haul_logs",88.0,"Já estou levando toras ao depósito.")
	if person.get("food_cargo",0)>0:
		offer(result,"haul_food",88.0,"Vou descarregar a caixa no celeiro.")
	if person.get("mill_cargo",false):
		offer(result,"saw",88.0,"Estou levando a tora à bancada da serraria.")
	if not village.sites.is_empty() and person.id in village.sites[0].crew:
		var site: Dictionary = village.sites[0]
		var role: int = site.crew.find(person.id)
		var waiting: bool = role==1 and not site.load and (economy.planks==0 or not economy.dry(economy.mill_position))
		waiting = waiting or (role==2 and (site.level<8.0 or site.delivered<2)) or (role==3 and (site.level<8.0 or site.delivered<3))
		if not waiting:
			offer(result,"site",87.0 if role==1 and site.load else 53.0,"Minha função na obra é %s." % village.BUILD_ROLES[role].to_lower())
	if not night and adult:
		var diligence: float = Profile.trait_value(person,"discipline")*10.0+(7.0 if Goals.active(person,"mastery") else 0.0)+(5.0 if Goals.active(person,"savings") else 0.0)
		if person.id==sawyer:
			offer(result,"saw",52.0+diligence,"O depósito tem toras para a serraria.")
		if economy.field_food>0 and (person.career=="agricultor" or (village.food<26 and person.career=="desempregado")):
			offer(result,"farm",49.0+diligence+(18.0 if village.food<26 else 0.0),"O celeiro precisa de comida." if village.food<26 else "A colheita está pronta para levar.")
		if person.career=="pescador" and hour>=7.0 and hour<18.0 and is_instance_valid(village.fish_ecology):
			offer(result,"fish",41.0+diligence+(13.0 if village.food<26 else 0.0),"Quero trazer peixe para o celeiro.")
		if person.career=="lenhador" and hour>=7.0 and hour<18.0:
			var scarcity: bool = village.timber<3 and economy.planks<4
			offer(result,"wood",42.0+diligence+(12.0 if scarcity else 0.0),"Falta madeira na vila." if scarcity else "Vou trabalhar no bosque.")
	if not night and person.age>=3 and person.has("life"):
		var life: Dictionary=person.life
		if life.last_leisure_day!=village.day:
			offer(result,"leisure",18.0+(100.0-float(life.leisure))*.43+float(life.stress)*.16,"Quero um tempo para mim.")
		if person.age>=6 and life.last_study_day!=village.day:
			var study_score: float=22.0+Profile.trait_value(person,"curiosity")*18.0+(22.0 if person.age<18 else 0.0)+(12.0 if Goals.active(person,"education") else 0.0)
			offer(result,"study",study_score,"Quero aprender e praticar meus conhecimentos.")
		if life.last_social_day!=village.day:
			for id in village.life.spatial.query(origin,18.0,10):
				if id==person.id: continue
				var other: Dictionary=village.people[id]
				if not other.alive or other.age<3: continue
				var affinity: float=village.relations.get(village.relation_key(person.id,id),0.0)
				if affinity<=-15.0: continue
				offer(result,"socialize",18.0+(100.0-float(life.social))*.45+Profile.trait_value(person,"social")*10.0+affinity*.08,"Quero conversar com "+other.name+".",id)
	if not night and person.has("life"):
		var childhood: Dictionary=person.life.childhood
		var schooling: Dictionary=person.life.schooling
		if person.age>=18:
			for id in village.family.dependents.get(person.id,[]):
				var child: Dictionary=village.people[id]
				if not child.alive or child.life.childhood.last_care==village.day: continue
				var need: float=100.0-float(child.life.childhood.care)
				offer(result,"care_child",37.0+need*.52+Profile.trait_value(person,"empathy")*12.0,"Quero cuidar de "+child.name+".",id)
		if person.age>=3 and person.age<18 and childhood.last_play!=village.day:
			for id in village.life.spatial.query(origin,20.0,12):
				var other: Dictionary=village.people[id]
				if id==person.id or not other.alive or other.age<3 or other.age>=18: continue
				offer(result,"play",42.0+(100.0-float(person.life.leisure))*.35,"Quero brincar com "+other.name+".",id)
		var mentor: int=schooling.mentor
		if person.age>=6 and person.age<24 and schooling.last_lesson!=village.day and mentor>=0 and mentor<village.people.size() and village.people[mentor].alive:
			offer(result,"lesson",55.0+Profile.trait_value(person,"curiosity")*18.0+(10.0 if person.age<18 else 0.0),"Quero aprender com "+village.people[mentor].name+".",mentor)
	if observer.is_finite():
		var gap := origin.distance_to(observer)
		var avoiding: bool = person.get("task","")=="avoid_player"
		if attitude.x>=4.0 and gap<(10.0 if avoiding else 7.0):
			offer(result,"avoid_player",68.0+attitude.x*1.5-Profile.trait_value(person,"courage")*8.0,"Ainda me lembro da ameaça. Vou manter distância do jogador.")
		elif not night and attitude.y>=3.0 and attitude.x<2.0 and gap<11.0 and person.age>=6 and person.get("last_thanks",-10)<village.day:
			offer(result,"thank_player",59.0+minf(10.0,attitude.y),"Lembro da ajuda que o jogador deu. Quero agradecer.")
	# Fase 8 (Fase 4): oferta de ensinar. Só quem desbloqueou a
	# biblioteca "ensinar" oferece aula; o aluno precisa estar vivo e
	# perto (18 m). A habilidade vai em result["skill"] para o act()
	# "teach" em society.gd — sem ela a aula falha sem erro.
	if not night and person.has("life") and Knowledge.is_unlocked(person,"ensinar"):
		for student_id in village.life.spatial.query(origin,18.0,10):
			if student_id==person.id: continue
			if student_id<0 or student_id>=village.people.size(): continue
			var student: Dictionary=village.people[student_id]
			if not student.alive: continue
			var offer_teach: Dictionary=DecisionBridge.teach_offer(person,student,student_id)
			if offer_teach.is_empty(): continue
			offer(result,"teach",offer_teach.score,offer_teach.reason,student_id)
			if result.task=="teach": result["skill"]=offer_teach["skill"]
			break
	return result

func offer(result: Dictionary, task: String, score: float, reason: String, target: int = -1) -> void:
	if score<=result.score: return
	result.task = task
	result.score = score
	result.reason = reason
	result.target = target
