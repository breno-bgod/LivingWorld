extends RefCounted
const Demography=preload("res://scripts/chronicles/demography.gd")
var events: Array=[]
var years: Array=[]
var states: Dictionary={}
var last_day:=-1
var home_day:=-1
var baseline:=0
var annual_trade: Dictionary={}
# Lazy query indexes, reconstructed only when history changes or on load.
var query_index: Dictionary={}
var indexed_size: int=-1
func rebuild_query_index() -> void:
	query_index.clear()
	for i in range(events.size()):
		var event: Dictionary=events[i]
		for key in [str(event.region)+"|", "|"+str(event.kind),str(event.region)+"|"+str(event.kind)]:
			if not query_index.has(key): query_index[key]=[]
			query_index[key].append(i)
	indexed_size=events.size()
func record(day: int,id: String,kind: String,message: String,details: Dictionary={}) -> void:
	var entry: Dictionary={"day":day,"region":id,"kind":kind,"text":message}
	if not details.is_empty(): entry.details=details.duplicate(true)
	events.append(entry)
func initialize(regions: Dictionary,day: int) -> void:
	baseline=day
	last_day=day
	for r in regions.values():
		var state:=Demography.measure(r)
		states[r.id]=state
		record(day,r.id,"registro","Início do arquivo histórico de "+r.name+".")
		years.append({"day":day,"region":r.id,"stats":state.duplicate(true),"trade":0})
func import_retained(politics: Array,expansion: Array) -> void:
	# Older saves contain only the recent operational logs. Do not fabricate lost history.
	for source in [politics,expansion]:
		for event in source:
			record(int(event.day),str(event.region),str(event.kind),str(event.text))
	events.sort_custom(func(a,b): return a.day<b.day)
	indexed_size=-1
func measure(day: int,id: String,name: String,state: Dictionary) -> void:
	var old: Dictionary=states.get(id,{})
	if old.is_empty():
		record(day,id,"registro" if id=="vila_inicial" else "fundação","Início do registro de "+name+"." if id=="vila_inicial" else "Novo assentamento registrado: "+name+".")
	elif int(old.population)>0 and int(state.population)==0:
		record(day,id,"declínio",name+" ficou sem habitantes vivos.")
	elif int(old.population)==0 and int(state.population)>0:
		record(day,id,"retorno",name+" voltou a ter habitantes.")
	if not old.is_empty() and int(old.population)>0 and int(state.population)>0 and int(state.population)%10==0 and int(old.population)<int(state.population):
		record(day,id,"população",name+" alcançou %d habitantes." % state.population)
	if not old.is_empty():
		for key in ["births","deaths","immigration","emigration"]:
			var delta: int=int(state[key])-int(old.get(key,0))
			if delta>0:
				var kind: String={"births":"nascimento","deaths":"morte","immigration":"migração","emigration":"migração"}[key]
				var action: String={"births":"nascimento(s)","deaths":"falecimento(s)","immigration":"chegada(s) de migrantes","emigration":"partida(s) de migrantes"}[key]
				record(day,id,kind,"%s: %d %s." % [name,delta,action])
	states[id]=state.duplicate(true)
	if day%360==0 or old.is_empty():
		years.append({"day":day,"region":id,"stats":state.duplicate(true),"trade":int(annual_trade.get(id,0))})
		annual_trade[id]=0
func daily(regions: Dictionary,day: int,politics: Array,expansion: Array,trade: Array,scope: Variant=null) -> void:
	if day<=last_day: return
	for source in [politics,expansion]:
		for event in source:
			if int(event.day)>last_day and int(event.day)<=day:
				record(int(event.day),str(event.region),str(event.kind),str(event.text))
	for tx in trade:
		if int(tx.day)<=last_day or int(tx.day)>day or not tx.delivered: continue
		for id in [tx.from,tx.to]: annual_trade[id]=int(annual_trade.get(id,0))+1
	for r in regions.values():
		if scope!=null and not scope.has(r.id) and states.has(r.id): continue
		measure(day,r.id,r.name,Demography.measure(r))
	last_day=day
func capture_home(village,day: int) -> void:
	if day<=home_day: return
	measure(day,"vila_inicial","Vila inicial",Demography.home(village))
	home_day=day
func query(region: String="",kind: String="",offset: int=0,limit: int=60) -> Array:
	var result: Array=[]
	if limit<=0: return result
	if region=="" and kind=="":
		for i in range(events.size()-1-maxi(0,offset),maxi(-1,events.size()-1-maxi(0,offset)-limit),-1):
			result.append(events[i])
		return result
	if indexed_size!=events.size(): rebuild_query_index()
	var indexes: Array=query_index.get(region+"|"+kind,[])
	for i in range(indexes.size()-1-maxi(0,offset),maxi(-1,indexes.size()-1-maxi(0,offset)-limit),-1):
		result.append(events[indexes[i]])
	return result
func yearly(region: String="") -> String:
	var lines: Array[String]=[]
	for row in years:
		if region!="" and row.region!=region: continue
		var s: Dictionary=row.stats
		lines.append("Dia %d · %s · População %d (%d crianças, %d idosos) · Nascimentos %d · Mortes %d · Casas %d · Tesouro %d · Entregas %d" % [row.day,row.region,s.population,s.children,s.elders,s.births,s.deaths,s.homes,s.treasury,row.trade])
	return "\n".join(lines)
func snapshot() -> Dictionary:
	return {"version":1,"events":events.duplicate(true),"years":years.duplicate(true),"states":states.duplicate(true),"last_day":last_day,"home_day":home_day,"baseline":baseline,"annual_trade":annual_trade.duplicate(true)}
func restore(data: Dictionary) -> void:
	events=data.events.duplicate(true)
	indexed_size=-1
	query_index.clear()
	years=data.years.duplicate(true)
	states=data.states.duplicate(true)
	last_day=data.last_day
	home_day=data.home_day
	baseline=data.baseline
	annual_trade=data.annual_trade.duplicate(true)
static func valid(data: Dictionary) -> bool:
	if data.get("version")!=1: return false
	for key in ["last_day","home_day","baseline"]:
		if not data.get(key) is int: return false
	for key in ["states","annual_trade"]:
		if not data.get(key) is Dictionary: return false
	for key in ["events","years"]:
		if not data.get(key) is Array: return false
	for event in data.events:
		if not event is Dictionary or not event.get("day") is int or not event.get("region") is String or not event.get("kind") is String or not event.get("text") is String: return false
	for row in data.years:
		if not row is Dictionary or not row.get("day") is int or not row.get("region") is String or not row.get("stats") is Dictionary or not row.get("trade") is int: return false
		for key in ["population","children","elders","births","deaths","homes","treasury"]:
			if not row.stats.get(key) is int: return false
	for state in data.states.values():
		if not state is Dictionary or not state.get("population") is int: return false
	return true
