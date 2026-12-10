extends RefCounted
static func measure(r: Dictionary) -> Dictionary:
	var live:=0
	var children:=0
	var elders:=0
	for p in r.people:
		if not p.alive: continue
		live+=1
		if p.age<18: children+=1
		elif p.age>=65: elders+=1
	return {"population":live,"children":children,"elders":elders,"births":int(r.get("births",0)),"deaths":int(r.get("deaths",0)),"immigration":int(r.get("immigration",0)),"emigration":int(r.get("emigration",0)),"homes":r.lots.size(),"food":int(r.food),"treasury":int(r.treasury),"leader":r.get("government",{}).get("leader",""),"union":r.get("government",{}).get("union","")}
static func home(village) -> Dictionary:
	var result: Dictionary=measure({"people":village.people,"births":village.births,"deaths":village.deaths,"lots":village.houses,"food":village.food,"treasury":village.treasury})
	return result
