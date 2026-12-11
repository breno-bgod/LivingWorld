extends RefCounted
const Profile=preload("res://scripts/life/profile.gd")
const Chronicle=preload("res://scripts/life/chronicle.gd")
const JOBS := ["agricultor","lenhador","pescador","artesão"]
static func choose_ambition(person: Dictionary) -> String:
	var life: Dictionary = person.life
	if not life.has("drive"):
		var traits: Dictionary = life.traits
		var drive := ["family","enterprise","leadership"][posmod(int(person.id),3)] as String
		if float(traits.get("empathy",.5)) > .77:
			drive = "family"
		elif float(traits.get("ambition",.5)) > .75:
			drive = "enterprise" if float(traits.get("social",.5)) < .65 else "leadership"
		life["drive"] = drive
	return life.drive

static func ambition_name(person: Dictionary) -> String:
	return {"family":"Criar raízes com minha família","enterprise":"Viver da minha própria oficina",
		"leadership":"Conquistar a confiança para liderar"}.get(choose_ambition(person),"")

static func advance_ambition(person: Dictionary, amount: float, day: int) -> void:
	var drive := choose_ambition(person)
	var id := "dream_" + drive
	if person.life.goals.is_empty():
		review(person,day)
	add(person,id,ambition_name(person),3.0 if drive=="enterprise" else 1.0,day)
	for goal in person.life.goals:
		if goal.id != id or goal.state != "active":
			continue
		goal.progress = minf(goal.target,goal.progress+amount)
		if goal.progress >= goal.target:
			goal.state = "complete"
			Chronicle.record(person,day,"ambição","Realizou um sonho: "+goal.label)
		return

static func add(person: Dictionary,id: String,label: String,target: float,day: int) -> void:
	var goals: Array=person.life.goals
	if goals.any(func(g): return g.id==id): return
	goals.append({"id":id,"label":label,"target":target,"progress":0.0,"state":"active","started":day})
static func review(person: Dictionary,day: int) -> void:
	if person.age<6: return
	if person.life.goals.is_empty():
		if person.age<18: add(person,"education","Aprender e desenvolver conhecimentos",minf(100.0,person.education+10.0),day)
		else:
			add(person,"savings","Construir uma reserva de moedas",maxf(32.0,person.money+20.0+Profile.trait_value(person,"ambition")*40.0),day)
			if person.age<65: add(person,"mastery","Dominar uma profissão",25.0,day)
			if Profile.trait_value(person,"empathy")>.50: add(person,"family","Fortalecer os laços familiares",12.0,day)
		if Profile.trait_value(person,"curiosity")>.70: add(person,"education","Ampliar meus conhecimentos",minf(100.0,person.education+12.0),day)
	var skills: Dictionary=person.life.skills
	for goal in person.life.goals:
		if goal.state!="active": continue
		match goal.id:
			"savings": goal.progress=float(person.money)
			"education": goal.progress=float(person.education)
			"mastery": goal.progress=float(skills.get(person.career,0.0))
			"family": goal.progress=float(person.life.get("family_visits",0))
		if goal.progress>=goal.target:
			goal.state="complete"
			Chronicle.record(person,day,"conquista","Concluiu o objetivo: "+goal.label)
	if person.age>=18 and not person.life.goals.any(func(g): return g.id=="savings"):
		add(person,"savings","Construir uma reserva de moedas",person.money+40.0,day)
		add(person,"mastery","Dominar uma profissão",25.0,day)
static func active(person: Dictionary,id: String) -> bool:
	return person.get("life",{}).get("goals",[]).any(func(g): return g.id==id and g.state=="active")
static func practice(person: Dictionary,dt: float) -> void:
	if person.career not in JOBS: return
	var skills: Dictionary=person.life.skills
	skills[person.career]=minf(100.0,float(skills.get(person.career,0.0))+dt*.003)
# Shared aptitude and motivation score. Regional and physical economies
# supply their own capacities and resource pressure.
static func job_appeal(person: Dictionary,job: String,food_shortage: bool,wood_shortage: bool) -> float:
	var appeal:=float(person.life.skills.get(job,0.0))*.4
	appeal+=12.0 if job in ["agricultor","coletor"] and food_shortage else 0.0
	appeal+=10.0 if job=="lenhador" and wood_shortage else 0.0
	appeal+=Profile.trait_value(person,"curiosity")*5.0 if job in ["artesão","pedreiro"] else Profile.trait_value(person,"discipline")*4.0
	return appeal
static func career_review(person: Dictionary,village,day: int,counts: Dictionary) -> void:
	if not Profile.working_age(person) or day-int(person.life.last_career_change)<30: return
	if person.get("cargo",0)>0 or person.get("food_cargo",0)>0 or person.get("mill_cargo",false): return
	if not village.sites.is_empty() and person.id in village.sites[0].crew: return
	var unemployed: bool=person.career in ["morador","desempregado"]
	if not unemployed and (Profile.trait_value(person,"ambition")<.72 or person.happiness>45.0): return
	var best: String=person.career
	var score: float=-INF
	var capacities: Dictionary={"agricultor":maxi(2,ceili(float(counts.get("live",0))/6.0)),"lenhador":3,"pescador":2,"artesão":2}
	for job in JOBS:
		if int(counts.get(job,0))>=int(capacities[job]): continue
		if job=="pescador" and not is_instance_valid(village.fish_ecology): continue
		var appeal:=job_appeal(person,job,village.food<26.0,village.timber<3)
		if appeal>score: score=appeal; best=job
	if best==person.career: return
	counts[person.career]=maxi(0,int(counts.get(person.career,0))-1)
	counts[best]=int(counts.get(best,0))+1
	person.career=best
	person.life.last_career_change=day
	person.decision_wait=0.0
	Chronicle.record(person,day,"escolha","Escolheu trabalhar como %s." % best)
static func summary(person: Dictionary) -> String:
	var lines: Array[String]=[]
	if person.life.has("drive"):
		lines.append("Sonho · " + ambition_name(person))
	for g in person.get("life",{}).get("goals",[]):
		lines.append("%s — %s" % [g.label,"concluído" if g.state=="complete" else "%d%%" % roundi(clampf(float(g.progress)/maxf(1.0,float(g.target)),0,1)*100)])
	return "\n".join(lines)
