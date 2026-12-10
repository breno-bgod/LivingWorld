extends RefCounted
var relations: Dictionary={}
func key(a: String,b: String) -> String:
	return a+"|"+b if a<b else b+"|"+a
func get_relation(a: String,b: String) -> Dictionary:
	var k:=key(a,b)
	if not relations.has(k): relations[k]={"a":a,"b":b,"score":0.0,"state":"neutral","since":0,"embargo_until":-1}
	return relations[k]
func allowed(a: String,b: String,day: int) -> bool:
	return int(relations.get(key(a,b),{}).get("embargo_until",-1))<=day
func review(regions: Dictionary,routes,day: int,history: Array) -> Array:
	var changes: Array=[]
	if day%30!=0: return changes
	var ids: Array=regions.keys()
	for i in range(ids.size()):
		for j in range(i+1,ids.size()):
			var a: Dictionary=regions[ids[i]]
			var b: Dictionary=regions[ids[j]]
			var rel:=get_relation(a.id,b.id)
			var old: String=rel.state
			var trade_count:=0
			for tx in history:
				if tx.day>day-90 and tx.delivered and key(tx.from,tx.to)==key(a.id,b.id): trade_count+=1
			var connected: bool=not routes.get_route(a.id,b.id).is_empty()
			var a_live: int=a.people.filter(func(p): return p.alive).size()
			var b_live: int=b.people.filter(func(p): return p.alive).size()
			var scarcity: bool=a.food<a_live or b.food<b_live
			var shared: bool=a.get("polity",a.id)==b.get("polity",b.id)
			var delta:=minf(6.0,float(trade_count)*1.5)+(2.0 if shared else 0.0)-(3.0 if scarcity and connected else 0.0)
			if trade_count==0 and not scarcity: delta+=.5
			rel.score=clampf(float(rel.score)+delta,-100,100)
			if rel.score<=-45.0 and connected and int(rel.embargo_until)<=day and scarcity:
				rel.embargo_until=day+30
			rel.state="embargo" if int(rel.embargo_until)>day else ("alliance" if rel.score>=45 and connected else ("rivalry" if rel.score<=-20 else "neutral"))
			if rel.state!=old:
				rel.since=day
				changes.append({"a":a.id,"b":b.id,"state":rel.state})
	return changes
