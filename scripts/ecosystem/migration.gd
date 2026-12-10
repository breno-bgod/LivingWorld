extends RefCounted
const Species=preload("res://scripts/ecosystem/species.gd")
const Habitat=preload("res://scripts/ecosystem/habitat.gd")
static func transfer(source: Dictionary,target: Dictionary,id: int,day: int,rng: RandomNumberGenerator) -> bool:
	if source.id==target.id or target.animals.size()>=Habitat.CAPACITY: return false
	for a in source.animals:
		if a.id!=id or a.domestic or a.due>=0: continue
		if Species.count(target,a.kind,0)>=int(Species.DATA[a.kind].cap): return false
		source.animals.erase(a)
		a.position=Habitat.point(target,rng)
		a.last_move=day
		target.animals.append(a)
		source.emigration+=1
		target.immigration+=1
		return true
	return false
static func review(habitats: Dictionary,routes,day: int) -> void:
	if day%30!=0: return
	for source in habitats.values():
		if source.forage>30: continue
		for target in habitats.values():
			if source.id==target.id or target.forage<60 or source.center.distance_to(target.center)>650: continue
			if routes.get_route(source.id,target.id).is_empty(): continue
			var rng:=RandomNumberGenerator.new()
			rng.seed=int(source.seed)+day*11
			for a in source.animals:
				if a.kind=="wolf" or a.domestic or a.age<Species.DATA[a.kind].adult or day-int(a.last_move)<90: continue
				if transfer(source,target,a.id,day,rng): return
