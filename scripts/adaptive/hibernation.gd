extends RefCounted
# Reconcile elapsed age in one pass. No retroactive daily work, births,
# consumption, decisions or artificial replay. Gestations pause while asleep.
static func residents(people: Array,elapsed: int) -> void:
	if elapsed<=0: return
	for p in people:
		if not p.alive: continue
		p.age+=float(elapsed)/360.0
		if int(p.get("due",-1))>=0: p.due+=elapsed
static func region(r: Dictionary,day: int) -> void:
	var elapsed:=maxi(0,day-int(r.last_day))
	if elapsed==0: return
	residents(r.people,elapsed)
	r.last_day=day
static func habitat(h: Dictionary,day: int) -> void:
	var elapsed:=maxi(0,day-int(h.last_day))
	if elapsed<=0: return
	for a in h.animals:
		a.age+=elapsed
		if a.due>=0: a.due+=elapsed
	h.last_day=day
	h.yield=0
	h.claimed=true
