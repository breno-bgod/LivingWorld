extends RefCounted
const Species=preload("res://scripts/ecosystem/species.gd")
const Habitat=preload("res://scripts/ecosystem/habitat.gd")
static func tame(h: Dictionary,kind: String,rng: RandomNumberGenerator) -> bool:
	if kind not in ["goat","hen"] or Species.count(h,kind,0)<5 or Species.count(h,kind,1)>=6: return false
	for a in h.animals:
		if a.kind==kind and not a.domestic and a.health>65 and a.due<0:
			a.domestic=true
			a.position=Habitat.point(h,rng,true)
			h.tamed+=1
			return true
	return false
static func daily(h: Dictionary,day: int,workers: int,rng: RandomNumberGenerator) -> int:
	if workers<=0: return 0
	if day%30==0 and h.forage>35:
		for kind in ["goat","hen"]: tame(h,kind,rng)
	var yield_count:=0
	for a in h.animals:
		if not a.domestic or a.sex!=1 or a.health<60 or a.hunger>30 or a.age<Species.DATA[a.kind].adult: continue
		# Milk and eggs consume forage, do not kill the animal.
		var interval:=7 if a.kind=="goat" else 4
		if day%interval==a.id%interval and h.forage>=.35:
			h.forage-=.35
			yield_count+=1
	h.products+=yield_count
	return yield_count
