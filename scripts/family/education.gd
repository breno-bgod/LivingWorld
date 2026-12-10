extends RefCounted
const Chronicle=preload("res://scripts/life/chronicle.gd")
const Needs=preload("res://scripts/life/needs.gd")
const Profile=preload("res://scripts/life/profile.gd")
const JOBS:=["agricultor","lenhador","pescador","artesão"]
static func ensure(p: Dictionary) -> void:
	if p.life.has("schooling"): return
	p.life.schooling={"mentor":-1,"subject":"","lessons":0,"apprenticeship":0,"last_lesson":-1,"last_review":-100,"graduated":false}
static func review(p: Dictionary,village,day: int) -> void:
	ensure(p)
	var state: Dictionary=p.life.schooling
	if p.age>=18 and not state.graduated:
		state.graduated=true
		if state.lessons>0: Chronicle.record(p,day,"educação","Concluiu a etapa de formação com %d lições." % state.lessons)
	if p.age<6 or p.age>=24: return
	if day-int(state.last_review)<7 and state.mentor>=0 and state.mentor<village.people.size() and village.people[state.mentor].alive: return
	state.last_review=day
	var best: int=-1
	var best_score: float=-INF
	for candidate in village.people:
		if not candidate.alive or candidate.age<18 or candidate.id==p.id: continue
		if p.age>=12 and candidate.career not in JOBS: continue
		var score: float=candidate.education*.35+float(candidate.life.traits.get("discipline",.5))*12.0
		if candidate.id in p.parents: score+=15.0
		if p.age>=12: score+=float(candidate.life.skills.get(candidate.career,0.0))*.5
		if score>best_score: best_score=score; best=candidate.id
	if best!=state.mentor:
		state.mentor=best
		if best>=0: Chronicle.record(p,day,"aprendizado","Escolheu aprender com "+village.people[best].name,best)
	state.subject="formação básica" if p.age<12 else (str(village.people[best].career) if best>=0 else "")
static func lesson(p: Dictionary,mentor: Dictionary,day: int) -> bool:
	ensure(p)
	var state: Dictionary=p.life.schooling
	if not p.alive or not mentor.alive or p.age<6 or p.age>=24 or mentor.age<18 or state.mentor!=mentor.id or state.last_lesson==day: return false
	state.last_lesson=day
	state.lessons+=1
	Needs.study(p,day)
	p.education=minf(100.0,p.education+.18+mentor.education*.002)
	if p.age>=12 and mentor.career in JOBS:
		state.apprenticeship+=1
		var skills: Dictionary=p.life.skills
		var gain: float=.15+float(mentor.life.skills.get(mentor.career,0.0))*.003
		skills[mentor.career]=minf(100.0,float(skills.get(mentor.career,0.0))+gain)
		p.mentor=mentor.id
		p.apprentice_days=state.apprenticeship
		if state.apprenticeship==30: Chronicle.record(p,day,"ofício","Concluiu 30 dias de aprendizagem em "+mentor.career,mentor.id)
	return true
