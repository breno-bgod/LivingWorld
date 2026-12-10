extends RefCounted
const Species=preload("res://scripts/ecosystem/species.gd")
static func predation(h: Dictionary,population,rng: RandomNumberGenerator) -> void:
	var wolves: Array=h.animals.filter(func(a): return a.kind=="wolf" and a.age>=Species.DATA.wolf.adult and a.hunger>=48)
	for wolf in wolves:
		var prey: Array=h.animals.filter(func(a): return not a.domestic and a.kind in ["rabbit","deer","goat","hen"])
		if prey.is_empty(): continue
		# Prefer abundant small prey. There is no artificial respawn floor.
		prey.sort_custom(func(a,b): return (0 if a.kind=="rabbit" else 1)<(0 if b.kind=="rabbit" else 1))
		var target: Dictionary=prey[rng.randi_range(0,mini(4,prey.size()-1))]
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
