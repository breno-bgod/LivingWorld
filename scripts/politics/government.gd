extends RefCounted
const Profile=preload("res://scripts/life/profile.gd")
const Chronicle=preload("res://scripts/life/chronicle.gd")
const LABELS: Dictionary={"council":"Conselho eleito","monarchy":"Monarquia hereditária","assembly":"Assembleia comunitária"}
static func ensure(r: Dictionary,day: int) -> void:
	if r.has("government"): return
	var form: String={"vale":"council","bosque":"assembly","serra":"monarchy","costa":"council"}.get(r.get("polity",r.id),"council")
	r.government={"form":form,"leader":"","since":day,"election":day+360,"legitimacy":65.0,"law":"balanced","tax":0,"votes":{},"successions":0,"union":"","last_levy":-1}
static func eligible(r: Dictionary) -> Array:
	return r.people.filter(func(p): return p.alive and p.age>=18 and p.health>20)
static func leader(r: Dictionary) -> Dictionary:
	for p in r.people:
		if p.alive and p.uid==r.government.leader: return p
	return {}
static func score(p: Dictionary) -> float:
	return Profile.trait_value(p,"discipline")*25.0+Profile.trait_value(p,"empathy")*20.0+float(p.education)*.25+minf(float(p.age),65.0)*.25+float(p.happiness)*.10
static func elect(r: Dictionary,day: int) -> String:
	ensure(r,day)
	var g: Dictionary=r.government
	var candidates:=eligible(r)
	var previous: String=g.leader
	var chosen: Dictionary={}
	g.votes={}
	if not candidates.is_empty():
		if g.form=="monarchy":
			# Actual living adult descendants inherit before other candidates.
			var heirs: Array=candidates.filter(func(p): return previous in p.get("parent_uids",[]))
			if heirs.is_empty(): heirs=candidates.filter(func(p): return previous in p.get("ancestor_uids",[]))
			if not heirs.is_empty():
				heirs.sort_custom(func(a,b): return a.age>b.age)
				chosen=heirs[0]
			else:
				candidates.sort_custom(func(a,b): return a.age>b.age)
				chosen=candidates[0]
		else:
			var shortlist:=candidates.duplicate()
			shortlist.sort_custom(func(a,b): return score(a)>score(b))
			shortlist=shortlist.slice(0,4)
			for voter in candidates:
				var best: Dictionary=shortlist[0]
				var best_score: float=-INF
				for candidate in shortlist:
					var value: float=score(candidate)-absf(Profile.trait_value(voter,"ambition")-Profile.trait_value(candidate,"ambition"))*20.0
					if candidate.uid in voter.get("parent_uids",[]): value+=5.0
					if candidate.uid==voter.uid: value+=4.0
					if value>best_score: best=candidate; best_score=value
				g.votes[best.uid]=int(g.votes.get(best.uid,0))+1
			shortlist.sort_custom(func(a,b): return int(g.votes.get(a.uid,0))>int(g.votes.get(b.uid,0)))
			chosen=shortlist[0]
	g.election=day+360
	if chosen.is_empty():
		g.leader=""
		return "Governo sem representante." if previous!="" else ""
	g.leader=chosen.uid
	if previous==g.leader: return ""
	g.since=day
	g.successions+=1
	Chronicle.record(chosen,day,"governo","Assumiu a liderança de "+r.name+".")
	return chosen.name+" assumiu a liderança de "+r.name+"."
static func daily(r: Dictionary,day: int) -> String:
	ensure(r,day)
	var g: Dictionary=r.government
	if leader(r).is_empty() or (g.form!="monarchy" and day>=int(g.election)):
		return elect(r,day)
	return ""
static func review(r: Dictionary,day: int) -> void:
	if day%30!=0: return
	var live: Array=r.people.filter(func(p): return p.alive)
	var average:=0.0
	for p in live: average+=float(p.happiness)
	average/=maxf(1.0,float(live.size()))
	var target:=clampf(average-(15.0 if r.food<live.size() else 0.0),0,100)
	r.government.legitimacy=lerpf(float(r.government.legitimacy),target,.3)
