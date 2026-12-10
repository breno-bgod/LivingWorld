extends RefCounted
const LABELS: Dictionary={"balanced":"Equilíbrio","food":"Reserva alimentar","housing":"Expansão habitacional","trade":"Comércio aberto"}
static func review(r: Dictionary,day: int) -> String:
	if day%30!=0: return ""
	var g: Dictionary=r.government
	var live: int=r.people.filter(func(p): return p.alive).size()
	var old: String=g.law
	if r.food<live*3: g.law="food"
	elif live>(r.lots.size()-r.get("damaged_lots",{}).size())*4: g.law="housing"
	elif r.food>live*6 and r.treasury>40: g.law="trade"
	else: g.law="balanced"
	return "Adotou a lei: "+LABELS[g.law]+"." if old!=g.law else ""
static func levy(r: Dictionary,day: int) -> void:
	# A modest wealth levy funds the existing public treasury; no minted coins.
	if day%30!=0 or r.government.last_levy==day: return
	r.government.last_levy=day
	if r.government.law not in ["housing","food"] or r.treasury>=120: return
	for p in r.people:
		if p.alive and p.age>=18 and p.money>=24:
			p.money-=1
			r.treasury+=1
			r.government.tax+=1
static func reserve(r: Dictionary,kind: String,normal: int) -> int:
	if kind=="food" and r.get("government",{}).get("law","")=="food": return normal+4
	return normal
