extends RefCounted
const Chronicle=preload("res://scripts/life/chronicle.gd")
const TRADITIONS: Dictionary={
	"vale":{"belief":"Culto das Sementes","festival":"Festa da Colheita","date":270,"value":"cooperação"},
	"bosque":{"belief":"Guardiões do Bosque","festival":"Noite das Lanternas","date":90,"value":"preservação"},
	"serra":{"belief":"Memória da Pedra","festival":"Dia dos Artesãos","date":180,"value":"ofício"},
	"costa":{"belief":"Caminho das Marés","festival":"Celebração das Águas","date":45,"value":"hospitalidade"}
}
static func ensure(r: Dictionary) -> void:
	if not r.has("culture"):
		var t: Dictionary=TRADITIONS.get(r.get("polity",r.id),TRADITIONS.vale)
		r.culture=t.duplicate(true)
		r.culture.merge({"festivals":0,"last_festival":-1,"cancelled":0,"knowledge":0,"last_learning":-1},true)
	for p in r.people:
		if not p.alive or p.life.has("culture"): continue
		var inherited: String=r.culture.belief
		for id in p.parents:
			if id>=0 and id<r.people.size() and r.people[id].life.has("culture"):
				inherited=r.people[id].life.culture.belief
				break
		p.life.culture={"origin":p.get("origin_region",r.id),"belief":inherited,"customs":0,"adopted":false}
static func daily(r: Dictionary,day: int) -> String:
	# Weekly inheritance and cultural contact; migrants keep their old belief.
	if day%7==0:
		ensure(r)
		for p in r.people:
			if not p.alive: continue
			var identity: Dictionary=p.life.culture
			if identity.belief!=r.culture.belief:
				identity.customs=mini(100,int(identity.customs)+1)
				if identity.customs>=26 and not identity.adopted:
					identity.adopted=true
					Chronicle.record(p,day,"cultura","Aprendeu os costumes de "+r.name+".")
		r.culture.knowledge+=1
	if day%360!=int(r.culture.date) or r.culture.last_festival==day: return ""
	ensure(r)
	r.culture.last_festival=day
	var live: Array=r.people.filter(func(p): return p.alive)
	if live.is_empty(): return ""
	var cost:=maxi(2,ceili(float(live.size())*.25))
	if r.food<live.size()*3+cost or r.goods<1:
		r.culture.cancelled+=1
		return r.culture.festival+" foi adiada por falta de recursos."
	r.food-=cost
	r.goods-=1
	r.culture.festivals+=1
	for p in live:
		p.happiness=minf(100.0,float(p.happiness)+6.0)
		p.life.culture.customs=mini(100,int(p.life.culture.customs)+3)
		if p.age>=6: Chronicle.record(p,day,"tradição","Participou de "+r.culture.festival+".")
	return "Celebrou "+r.culture.festival+"."
