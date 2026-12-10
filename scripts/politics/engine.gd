extends RefCounted
const Government=preload("res://scripts/politics/government.gd")
const Laws=preload("res://scripts/politics/laws.gd")
const Culture=preload("res://scripts/politics/culture.gd")
const Diplomacy=preload("res://scripts/politics/diplomacy.gd")
const Unions=preload("res://scripts/politics/unions.gd")
const STATES: Dictionary={"neutral":"Neutralidade","alliance":"Aliança","rivalry":"Rivalidade","embargo":"Embargo comercial"}
var diplomacy:=Diplomacy.new()
var unions:=Unions.new()
var history: Array=[]
func record(day: int,region: String,kind: String,message: String) -> void:
	if message.is_empty(): return
	history.append({"day":day,"region":region,"kind":kind,"text":message})
	if history.size()>240: history.pop_front()
func ensure(regions: Dictionary,day: int) -> void:
	for r in regions.values():
		if not r.has("government"):
			Government.ensure(r,day)
			record(day,r.id,"governo",Government.elect(r,day))
		if not r.has("culture"): Culture.ensure(r)
func daily(regions: Dictionary,routes,day: int,trade_history: Array,scope: Variant=null) -> void:
	ensure(regions,day)
	var selected: Dictionary={}
	for r in regions.values():
		if scope!=null and not scope.has(r.id): continue
		selected[r.id]=r
		record(day,r.id,"governo",Government.daily(r,day))
		Government.review(r,day)
		record(day,r.id,"lei",Laws.review(r,day))
		Laws.levy(r,day)
		record(day,r.id,"cultura",Culture.daily(r,day))
	for change in diplomacy.review(selected,routes,day,trade_history):
		record(day,change.a,"diplomacia",regions[change.a].name+" e "+regions[change.b].name+": "+STATES[change.state]+".")
	for event in unions.review(regions,diplomacy,day,scope): record(day,event.region,"confederação",event.text)
func color_for(r: Dictionary) -> Color:
	var id: String=r.government.union
	return unions.groups[id].color if unions.groups.has(id) else r.color
func report(r: Dictionary,regions: Dictionary) -> String:
	if not r.has("government"): return ""
	var g: Dictionary=r.government
	var c: Dictionary=r.culture
	var l:=Government.leader(r)
	var name: String=l.get("name","Sem representante")
	var lines: Array[String]=["Governo: "+Government.LABELS[g.form]+" · "+name,"Legitimidade %.0f%% · Lei: %s · Tributos %d" % [g.legitimacy,Laws.LABELS[g.law],g.tax],"Crença: "+c.belief+" · Tradição: "+c.festival,"Celebrações: %d · Adiadas: %d" % [c.festivals,c.cancelled]]
	if unions.groups.has(g.union): lines.append(unions.groups[g.union].name)
	for rel in diplomacy.relations.values():
		if r.id not in [rel.a,rel.b]: continue
		var other: String=rel.b if rel.a==r.id else rel.a
		if regions.has(other): lines.append(regions[other].name+": "+STATES[rel.state]+" (%d)" % roundi(rel.score))
	for e in history.slice(-18):
		if e.region==r.id: lines.append("Dia %d: %s" % [e.day,e.text])
	return "\n".join(lines)
func snapshot() -> Dictionary:
	return {"relations":diplomacy.relations.duplicate(true),"unions":unions.groups.duplicate(true),"history":history.duplicate(true)}
func restore(data: Dictionary,regions: Dictionary,day: int) -> void:
	diplomacy.relations=data.get("relations",{}).duplicate(true)
	unions.groups=data.get("unions",{}).duplicate(true)
	history=data.get("history",[]).duplicate(true)
	ensure(regions,day)
static func valid(data: Dictionary,regions: Dictionary) -> bool:
	if not data.get("relations",{}) is Dictionary or not data.get("unions",{}) is Dictionary or not data.get("history",[]) is Array: return false
	if data.get("relations",{}).size()>28 or data.get("unions",{}).size()>4 or data.get("history",[]).size()>240: return false
	for rel in data.get("relations",{}).values():
		if not rel is Dictionary or not regions.has(rel.get("a")) or not regions.has(rel.get("b")) or rel.a==rel.b: return false
		if not STATES.has(rel.get("state")) or not is_finite(float(rel.get("score",0))) or absf(float(rel.score))>100: return false
	for id in data.get("unions",{}):
		var u=data.unions[id]
		if not u is Dictionary or not u.get("members") is Array or u.members.size()!=2 or u.members[0]==u.members[1]: return false
		for member in u.members:
			if not regions.has(member) or regions[member].get("government",{}).get("union","")!=id: return false
	return true
