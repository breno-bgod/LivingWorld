extends RefCounted
const Species=preload("res://scripts/ecosystem/species.gd")
static func predation(h: Dictionary,population,rng: RandomNumberGenerator) -> void:
	var wolves: Array=h.animals.filter(func(a): return a.kind=="wolf" and a.age>=Species.DATA.wolf.adult and a.hunger>=60)
	for wolf in wolves:
		var prey: Array=h.animals.filter(func(a): return not a.domestic and a.kind in ["rabbit","deer","goat","hen"])
		if prey.is_empty(): continue
		# Prefer whichever prey is locally abundant relative to its capacity.
		# No minimum is enforced: a food web may still collapse under stress.
		var counts: Dictionary={}
		for a in prey: counts[a.kind]=int(counts.get(a.kind,0))+1
		var kind: String=""
		var best: float=-INF
		for k in counts:
			var score: float=float(counts[k])/float(Species.DATA[k].cap)+(0.10 if k=="rabbit" else 0.0)
			if score>best: kind=k; best=score
		var available: Array=prey.filter(func(a): return a.kind==kind)
		var target: Dictionary=available[rng.randi_range(0,available.size()-1)]
		population.remove(h,target,"predation")
		wolf.hunger=maxf(0.0,wolf.hunger-65.0)
		wolf.health=minf(100.0,wolf.health+5.0)
static func hunt(h: Dictionary,population,day: int,need: bool,workers: int) -> int:
	if not need or workers<1 or day%7!=0: return 0
	for kind in ["rabbit","deer","goat","hen"]:
		# Sustainable harvest only above a conservative breeding reserve.
		if Species.count(h,kind,0)<int(Species.DATA[kind].cap*.65): continue
		for a in h.animals:
			if a.kind==kind and not a.domestic and a.age>=Species.DATA[kind].adult and a.due<0:
				population.remove(h,a,"hunt")
				return Species.DATA[kind].meat
	return 0
