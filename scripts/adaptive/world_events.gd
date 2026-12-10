extends RefCounted
# One queued candidate per remote settlement. Only major events resolve;
# no individual routines, no fabricated battles or duplicate news.
const KINDS: Array[String]=["incêndio","enchente","seca"]
var queue: Array=[]
var news: Array=[]
var next_id:=0
var last_checked:=0
func schedule(r: Dictionary,day: int) -> void:
	if queue.any(func(e): return e.region==r.id): return
	var rng:=RandomNumberGenerator.new()
	rng.seed=int(r.seed)+day*7919+next_id
	queue.append({"id":next_id,"region":r.id,"day":day+rng.randi_range(120,420)})
	next_id+=1
	queue.sort_custom(func(a,b): return a.day<b.day)
func ensure(regions: Dictionary,day: int) -> void:
	# Regions are never deleted; each valid queue has at most one candidate
	# per region. Only a new settlement or old incomplete save needs a scan.
	if queue.size()==regions.size(): return
	for r in regions.values(): schedule(r,day)
func next_due() -> int:
	return -1 if queue.is_empty() else int(queue[0].day)
func resolve(r: Dictionary,h: Dictionary,kind: String,day: int,severity: int,forest=null) -> Dictionary:
	if kind not in KINDS or severity<1 or severity>3 or day<=int(r.get("last_disaster_day",-1)): return {}
	var food:=mini(int(r.food),severity*8)
	var wood:=mini(int(r.wood),severity*6) if kind=="incêndio" else 0
	var water:=mini(int(r.water),severity*10) if kind=="seca" else 0
	r.food-=food
	r.wood-=wood
	r.water-=water
	var pasture:=0.0
	if not h.is_empty():
		pasture=minf(float(h.forage),float(severity)*8.0)
		h.forage-=pasture
	var damaged:=0
	if kind!="seca":
		if not r.has("damaged_lots"): r.damaged_lots={}
		for i in range(r.lots.size()):
			if damaged>=severity: break
			if r.damaged_lots.has(i): continue
			r.damaged_lots[i]=kind
			damaged+=1
	var trees:=0
	if kind=="incêndio" and forest!=null:
		trees=forest.damage_fire(r.center,severity*4,day)
	var closed_until: int=int(r.get("route_closed_until",-1))
	if kind=="enchente":
		closed_until=maxi(closed_until,day+severity*7)
		r.route_closed_until=closed_until
	if food+wood+water+damaged+trees==0 and pasture<=0.0 and kind!="enchente": return {}
	r.last_disaster_day=day
	var message: String="%s em %s: perdas de %d alimentos, %d madeira, %d água, %.0f pastagem; %d residências danificadas." % [kind.capitalize(),r.name,food,wood,water,pasture,damaged]
	if trees>0: message+=" %d árvores morreram." % trees
	if kind=="enchente": message+=" Acessos suspensos até o dia %d." % closed_until
	var event: Dictionary={"day":day,"region":r.id,"kind":kind,"text":message,"food":food,"wood":wood,"water":water,"pasture":pasture,"houses":damaged,"trees":trees,"severity":severity,"route_closed_until":closed_until}
	news.append(event)
	if news.size()>80: news.pop_front()
	return event
func daily(regions: Dictionary,habitats: Dictionary,active: Dictionary,day: int,rain: float,temp: float,forest=null) -> Array:
	var resolved: Array=[]
	last_checked=0
	ensure(regions,day)
	while not queue.is_empty() and int(queue[0].day)<=day and last_checked<2:
		var candidate: Dictionary=queue.pop_front()
		last_checked+=1
		if not regions.has(candidate.region): continue
		var r: Dictionary=regions[candidate.region]
		schedule(r,day)
		if active.has(r.id): continue
		var rng:=RandomNumberGenerator.new()
		rng.seed=int(r.seed)+int(candidate.id)*65537
		var kind: String=""
		if rain>=.72: kind="enchente"
		elif rain<=.24 and temp>=25.0: kind="seca"
		elif rain<.45 and temp>=23.0 and rng.randf()<.35: kind="incêndio"
		# In normal weather many candidates expire without an event.
		if kind=="": continue
		var event:=resolve(r,habitats.get(r.id,{}),kind,day,rng.randi_range(1,3),forest)
		if not event.is_empty(): resolved.append(event)
	return resolved
func snapshot() -> Dictionary:
	return {"queue":queue.duplicate(true),"news":news.duplicate(true),"next_id":next_id}
func restore(data: Dictionary) -> void:
	queue=data.get("queue",[]).duplicate(true)
	news=data.get("news",[]).duplicate(true)
	next_id=int(data.get("next_id",0))
static func valid(data: Dictionary,regions: Dictionary) -> bool:
	if not data.get("queue") is Array or not data.get("news") is Array or not data.get("next_id") is int: return false
	if data.queue.size()>8 or data.news.size()>80 or data.next_id<0: return false
	var seen: Dictionary={}
	var ids: Dictionary={}
	var previous: int=-1
	for item in data.queue:
		if not item is Dictionary or not regions.has(item.get("region")) or not item.get("day") is int or not item.get("id") is int: return false
		if item.day<0 or item.day<previous or seen.has(item.region) or item.id<0 or item.id>=data.next_id or ids.has(item.id): return false
		seen[item.region]=true
		ids[item.id]=true
		previous=item.day
	for event in data.news:
		if not event is Dictionary or not event.get("day") is int or not event.get("text") is String or not regions.has(event.get("region")) or event.get("kind") not in KINDS: return false
		for field in ["food","wood","water","houses","trees"]:
			if event.has(field) and (not event[field] is int or event[field]<0): return false
		if event.has("severity") and (not event.severity is int or event.severity<1 or event.severity>3): return false
	return true
