extends RefCounted
# Derived indexes, never serialized. All family history uses stable resident IDs.
var children: Dictionary={}
func rebuild(people: Array) -> void:
	children.clear()
	for p in people:
		for id in p.get("parents",[]):
			if not id is int or id<0 or id>=people.size() or id==p.id: continue
			if not children.has(id): children[id]=[]
			if not children[id].has(p.id): children[id].append(p.id)
func ancestors(id: int,people: Array,max_depth: int=4) -> Array:
	var result: Array=[]
	var frontier: Array=[id]
	for depth in range(max_depth):
		var next: Array=[]
		for member in frontier:
			if member<0 or member>=people.size(): continue
			for parent in people[member].get("parents",[]):
				if not parent is int or parent<0 or parent>=people.size() or parent==id or result.has(parent): continue
				result.append(parent)
				next.append(parent)
		frontier=next
		if frontier.is_empty(): break
	return result
func kin(a: int,b: int,people: Array) -> bool:
	if a==b: return true
	var aa:=ancestors(a,people)
	var bb:=ancestors(b,people)
	if a in bb or b in aa: return true
	for id in aa:
		if id in bb: return true
	return false
func relatives(id: int,people: Array) -> Array:
	if id<0 or id>=people.size(): return []
	var p: Dictionary=people[id]
	var result: Array=p.get("parents",[]).duplicate()
	if p.partner>=0 and not result.has(p.partner): result.append(p.partner)
	for child in children.get(id,[]):
		if not result.has(child): result.append(child)
	for parent in p.parents:
		for sibling in children.get(parent,[]):
			if sibling!=id and not result.has(sibling): result.append(sibling)
	for ancestor in ancestors(id,people,2):
		if not result.has(ancestor): result.append(ancestor)
	return result.filter(func(other): return other>=0 and other<people.size() and other!=id)
func describe(id: int,people: Array) -> String:
	if id<0 or id>=people.size(): return ""
	var p: Dictionary=people[id]
	var lines: Array[String]=[]
	for member in p.parents:
		if member>=0 and member<people.size(): lines.append("Progenitor: "+people[member].name+(" (falecido)" if not people[member].alive else ""))
	if p.partner>=0 and p.partner<people.size(): lines.append("Par: "+people[p.partner].name)
	for child in children.get(id,[]):
		lines.append("Filho(a): "+people[child].name+(" (falecido)" if not people[child].alive else ""))
	return "\n".join(lines) if not lines.is_empty() else "Sem vínculos familiares registrados."
