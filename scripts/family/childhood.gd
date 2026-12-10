extends RefCounted
const Chronicle=preload("res://scripts/life/chronicle.gd")
const Needs=preload("res://scripts/life/needs.gd")
static func ensure(p: Dictionary) -> void:
	if p.life.has("childhood"): return
	p.life.childhood={"guardian":-1,"care":75.0,"last_care":-1,"last_play":-1,"last_daily":-1,"play_days":0,"care_days":0}
static func eligible(p: Dictionary) -> bool:
	return p.alive and p.age>=18.0 and p.health>20.0
static func daily(child: Dictionary,village,tree,day: int) -> void:
	ensure(child)
	var state: Dictionary=child.life.childhood
	if state.last_daily==day: return
	state.last_daily=day
	if child.age>=18:
		state.guardian=-1
		return
	var guardian: int=-1
	var candidates: Array=child.parents.duplicate()
	for id in tree.relatives(child.id,village.people):
		if not candidates.has(id): candidates.append(id)
	for id in candidates:
		if id>=0 and id<village.people.size() and eligible(village.people[id]):
			guardian=id
			break
	# Community guardianship: a living adult can care for an orphan without
	# falsifying biological/adoptive parent IDs.
	if guardian<0:
		var best: float=-INF
		for adult in village.people:
			if not eligible(adult): continue
			var score: float=adult.health*.25+adult.happiness*.2+float(adult.life.traits.get("empathy",.5))*20.0
			if score>best: best=score; guardian=adult.id
	if guardian!=state.guardian:
		state.guardian=guardian
		if guardian>=0:
			Chronicle.record(child,day,"cuidado","Passou a contar com os cuidados de "+village.people[guardian].name,guardian)
			if child.age<6 and not village.economy.dry(child.home): child.home=village.people[guardian].home
	if guardian>=0:
		# Daily supervision is distinct from additional physical care visits.
		state.care=clampf(float(state.care)+3.0 if child.age<2 else float(state.care)-4.0,0,100)
	else:
		state.care=maxf(0.0,float(state.care)-9.0)
	if state.care<25.0:
		child.happiness=maxf(0.0,child.happiness-2.0)
		child.life.stress=minf(100.0,float(child.life.stress)+3.0)
static func care(adult: Dictionary,child: Dictionary,day: int) -> bool:
	ensure(child)
	var state: Dictionary=child.life.childhood
	if not eligible(adult) or not child.alive or child.age>=18 or state.guardian!=adult.id or state.last_care==day: return false
	state.last_care=day
	state.care_days+=1
	state.care=minf(100.0,float(state.care)+24.0)
	Needs.social(child,day)
	Needs.social(adult,day)
	return true
static func play(child: Dictionary,friend: Dictionary,day: int) -> bool:
	ensure(child)
	ensure(friend)
	if child.age<3 or child.age>=18 or friend.age<3 or friend.age>=18 or not friend.alive or child.id==friend.id: return false
	if child.life.childhood.last_play==day: return false
	for p in [child,friend]:
		if p.life.childhood.last_play==day: continue
		p.life.childhood.last_play=day
		p.life.childhood.play_days+=1
		Needs.leisure(p,day)
		Needs.social(p,day)
	return true
