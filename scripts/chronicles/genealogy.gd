extends RefCounted
const Memory=preload("res://scripts/social_memory.gd")
# Index rebuilt only when opening the historical browser. Migrants have
# several storage records, but exactly one canonical identity.
var people: Dictionary={}
var children: Dictionary={}
func add_region(id: String,records: Array) -> void:
	for p in records:
		var uid: String=p.get("uid",id+":"+str(p.id))
		# A departure record must never replace the final record, including
		# when the person died after moving. Among departures keep the latest.
		if people.has(uid):
			var previous: Dictionary=people[uid].person
			if p.get("emigrated",false) and (not previous.get("emigrated",false) or int(p.get("migration_day",-1000))<=int(previous.get("migration_day",-1000))): continue
			if previous.alive and not p.alive: continue
		var parents: Array=p.get("parent_uids",[]).duplicate()
		if not p.has("parent_uids"):
			for k in p.get("parents",[]):
				if k>=0 and k<records.size(): parents.append(records[k].get("uid",id+":"+str(k)))
		people[uid]={"uid":uid,"region":id,"person":p,"parents":parents}
func rebuild(regions: Dictionary,home: Array) -> void:
	people.clear()
	children.clear()
	add_region("vila_inicial",home)
	for r in regions.values(): add_region(r.id,r.people)
	for entry in people.values():
		for parent in entry.parents:
			if not children.has(parent): children[parent]=[]
			children[parent].append(entry.uid)
func search(query: String,region: String="") -> Array:
	var matches: Array=[]
	var q:=query.strip_edges().to_lower()
	for e in people.values():
		if region!="" and e.region!=region: continue
		if q.is_empty() or str(e.person.name).to_lower().contains(q) or e.uid.to_lower().contains(q): matches.append(e.uid)
	matches.sort_custom(func(a,b): return str(people[a].person.name).naturalnocasecmp_to(str(people[b].person.name))<0)
	return matches
func label(uid: String) -> String:
	if not people.has(uid): return uid
	var p: Dictionary=people[uid].person
	return "%s [%s] · %s" % [p.name,uid,"vivo" if p.alive else ("emigrado" if p.get("emigrated",false) else "falecido")]
func family(uid: String,direction: String,depth: int=4,limit: int=100) -> Array:
	var result: Array=[]
	var visited: Dictionary={uid:true}
	var frontier: Array=[uid]
	for level in range(1,depth+1):
		var next: Array=[]
		for key in frontier:
			if not people.has(key): continue
			var links: Array=people[key].parents if direction=="ancestors" else children.get(key,[])
			for relative in links:
				if visited.has(relative): continue
				visited[relative]=true
				result.append({"uid":relative,"generation":level})
				next.append(relative)
				if result.size()>=limit: return result
		frontier=next
		if frontier.is_empty(): break
	return result
func biography(uid: String) -> String:
	if not people.has(uid): return ""
	var e: Dictionary=people[uid]
	var p: Dictionary=e.person
	var lines: Array[String]=[label(uid),"Território atual ou final: "+e.region,"Origem: "+str(p.get("origin_region",e.region)),"Idade registrada: %d · Profissão: %s" % [floori(p.age),p.career],"","Pais: "+", ".join(e.parents.map(func(k): return label(k))),"Filhos: "+", ".join(children.get(uid,[]).map(func(k): return label(k)))]
	for direction in ["ancestors","descendants"]:
		lines.append("\n"+("Ancestrais" if direction=="ancestors" else "Descendentes")+" (até 4 gerações)")
		for relative in family(uid,direction): lines.append("%dª geração · %s" % [relative.generation,label(relative.uid)])
	lines.append("\nBiografia registrada")
	for event in p.get("life",{}).get("biography",[]):
		lines.append("Dia %d · %d anos · %s" % [int(event.day),floori(float(event.age)),event.text])
	var lasting: Array=[]
	for entry in p.get("experiences",[]):
		if Memory.importance(p,entry)==2: lasting.append(entry)
	if not lasting.is_empty():
		lines.append("\nMemórias marcantes")
		for entry in lasting:
			lines.append("Dia %d · %s (ocorrências: %d)" % [int(entry.get("first_day",entry.day)),entry.line,int(entry.get("occurrences",1))])
	return "\n".join(lines)
