extends RefCounted
# Voluntary confederations keep their settlements and citizens intact.
var groups: Dictionary={}
func form(a: Dictionary,b: Dictionary,relations,day: int) -> bool:
	if a.id==b.id or a.government.union!="" or b.government.union!="": return false
	var rel: Dictionary=relations.get_relation(a.id,b.id)
	if rel.state!="alliance" or rel.score<65 or a.government.legitimacy<55 or b.government.legitimacy<55: return false
	if a.government.leader=="" or b.government.leader=="": return false
	var id: String="union_"+a.id+"_"+b.id+"_"+str(day)
	groups[id]={"id":id,"name":"Confederação de "+a.name+" e "+b.name,"members":[a.id,b.id],"founded":day,"color":a.color.lerp(b.color,.5)}
	a.government.union=id
	b.government.union=id
	return true
func dissolve(id: String,regions: Dictionary) -> bool:
	if not groups.has(id): return false
	for member in groups[id].members:
		if regions.has(member): regions[member].government.union=""
	groups.erase(id)
	return true
func review(regions: Dictionary,relations,day: int,scope: Variant=null) -> Array:
	var events: Array=[]
	if day%180!=0: return events
	for id in groups.keys():
		var group: Dictionary=groups[id]
		var a: Dictionary=regions[group.members[0]]
		var b: Dictionary=regions[group.members[1]]
		if scope!=null and (not scope.has(a.id) or not scope.has(b.id)): continue
		if relations.get_relation(a.id,b.id).score<15 or a.government.legitimacy<25 or b.government.legitimacy<25 or a.government.leader=="" or b.government.leader=="":
			events.append({"region":a.id,"text":group.name+" foi dissolvida."})
			dissolve(id,regions)
	var ids: Array=regions.keys()
	for i in range(ids.size()):
		for j in range(i+1,ids.size()):
			var a: Dictionary=regions[ids[i]]
			var b: Dictionary=regions[ids[j]]
			if scope!=null and (not scope.has(a.id) or not scope.has(b.id)): continue
			if form(a,b,relations,day): events.append({"region":a.id,"text":groups[a.government.union].name+" foi fundada."})
	return events
