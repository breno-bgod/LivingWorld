extends RefCounted

const LIMIT := 18
const RUMOR_RADIUS := 4.2
const MAX_RUMOR_HOPS := 2
const Profile=preload("res://scripts/life/profile.gd")
const Spatial=preload("res://scripts/life/spatial_index.gd")
# 0: ordinary, 1: significant (90 days), 2: enduring.
static func importance(person: Dictionary,entry: Dictionary) -> int:
	if entry.has("importance"): return int(entry.importance)
	if entry.kind=="enchente": return 2
	if entry.kind=="ameaça" and entry.hops==0 and is_subject(person,entry): return 2
	if entry.hops==0 and (entry.kind=="ameaça" or entry.kind=="ajuda"): return 1
	return 0
static func is_subject(person: Dictionary,entry: Dictionary) -> bool:
	if entry.has("subject_uid"):
		return entry.subject_uid==Profile.uid_of(person,person.get("life",{}).get("region_id","vila_inicial"))
	return entry.get("subject",-1)==person.id
static func weight(person: Dictionary,entry: Dictionary,day: int) -> float:
	var age: float=maxf(0.0,float(day-int(entry.day)))
	match importance(person,entry):
		2: return .35+.65*maxf(0.0,1.0-age/90.0)
		1: return maxf(0.0,1.0-age/90.0)
		_: return maxf(0.0,1.0-age/9.0)
static func permanent_key(entry: Dictionary) -> String:
	return str(entry.kind)+":"+str(entry.get("subject_uid",entry.get("subject",-1)))

# Detail encoded as values and IDs so every perspective survives a save.
static func learn(person: Dictionary, event: Dictionary, source: int, hops: int) -> bool:
	var memories: Array = person.get("experiences",[])
	var receipts: Dictionary = person.get("heard_events",{})
	if receipts.has(event.id) or memories.any(func(e): return e.id==event.id and e.id>=0): return false
	prune(person,int(event.day))
	memories=person.get("experiences",[])
	receipts=person.get("heard_events",{})
	receipts[event.id] = event.day
	person.heard_events = receipts
	var entry := event.duplicate()
	entry.source = source
	entry.hops = hops
	entry.certainty = 1.0 if hops==0 else (.52 if hops==1 else .30)
	var reaction := 4
	if event.kind=="ameaça":
		var personal: bool=is_subject(person,event)
		var family: bool = event.subject>=0 and (event.subject==person.partner or event.subject in person.parents)
		reaction = -16 if personal else (-10 if family or person.personality>=.35 else -3)
	entry.impact = roundi(reaction*entry.certainty)
	entry.importance=importance(person,entry)
	store(person,memories,entry)
	person.player_trust = clampi(person.get("player_trust",0)+entry.impact,-100,100)
	person.trust_day=maxi(int(person.get("trust_day",event.day)),int(event.day))
	person.decision_wait = 0.0
	return true

static func store(person: Dictionary, memories: Array, entry: Dictionary) -> void:
	entry.importance=importance(person,entry)
	if entry.importance==2 and entry.kind=="ameaça" and is_subject(person,entry):
		entry.subject_uid=Profile.uid_of(person,person.get("life",{}).get("region_id","vila_inicial"))
	# Repeated enduring experiences of the same kind/subject retain the
	# first date and count, without growing the working set indefinitely.
	if entry.importance==2:
		for i in range(memories.size()):
			var old: Dictionary=memories[i]
			if importance(person,old)==2 and (permanent_key(old)==permanent_key(entry) or (old.kind=="ameaça" and entry.kind=="ameaça" and is_subject(person,old) and is_subject(person,entry))):
				entry.first_day=old.get("first_day",old.day)
				entry.occurrences=int(old.get("occurrences",1))+1
				if absf(float(old.impact))>absf(float(entry.impact)): entry.impact=old.impact
				memories.remove_at(i)
				break
	memories.append(entry)
	var ordinary:=0
	for item in memories:
		if importance(person,item)<2: ordinary+=1
	while ordinary>LIMIT:
		var index: int=-1
		var lowest: int=3
		for i in range(memories.size()):
			var rank:=importance(person,memories[i])
			if rank<lowest: lowest=rank; index=i
		if index<0 or lowest>=2: break
		memories.remove_at(index)
		ordinary-=1
	person.experiences=memories

static func remember_flood(person: Dictionary, day: int, at: Vector3) -> void:
	person.recovery_left = 42.0
	var memories: Array = person.get("experiences",[])
	if memories.any(func(entry): return entry.kind=="enchente" and entry.day==day): return
	store(person,memories,{"id":-1,"day":day,"kind":"enchente","source":-1,
		"hops":0,"certainty":1.0,"impact":0,"point":at,
		"line":"Tive de fugir da água no dia %d." % (day+1)})

static func exchange(people: Array, day: int, spatial = null) -> int:
	var contacts := 0
	for listener in people:
		if not listener.alive or listener.age<6: continue
		var best: Dictionary = {}
		var source_id := -1
		var receipts: Dictionary = listener.get("heard_events",{})
		var listener_pos: Vector3 = Spatial.position_of(listener)
		var candidates: Array=people if spatial==null else spatial.query(listener_pos,RUMOR_RADIUS,12).map(func(id): return people[id])
		for speaker in candidates:
			if speaker.id==listener.id or not speaker.alive or speaker.age<6: continue
			var position: Vector3 = Spatial.position_of(speaker)
			if listener_pos.distance_squared_to(position)>RUMOR_RADIUS*RUMOR_RADIUS: continue
			for entry in speaker.get("experiences",[]):
				if entry.kind=="enchente" or entry.hops>=MAX_RUMOR_HOPS or day-entry.day>3: continue
				if not best.is_empty() and (entry.day<best.day or (entry.day==best.day and (entry.id<best.id or (entry.id==best.id and entry.hops>=best.hops)))): continue
				if receipts.has(entry.id): continue
				best = entry
				source_id = speaker.id
		if source_id>=0:
			var rumor: Dictionary=best.duplicate()
			# Hearsay must be classified from the listener's perspective.
			rumor.erase("importance")
			rumor.erase("first_day")
			rumor.erase("occurrences")
			rumor.source_uid=Profile.uid_of(people[source_id],listener.life.region_id)
			rumor.source_name=people[source_id].name
			if learn(listener,rumor,source_id,best.hops+1): contacts+=1
	return contacts

static func prune(person: Dictionary, day: int) -> void:
	var receipts: Dictionary = person.get("heard_events",{})
	for event_id in receipts.keys():
		if day-int(receipts[event_id])>3: receipts.erase(event_id)
	var memories: Array=person.get("experiences",[])
	var anchor:=0.0
	for entry in memories.duplicate():
		entry.importance=importance(person,entry)
		if entry.importance==2: anchor+=float(entry.impact)*.35
		elif weight(person,entry,day)<=0.0: memories.erase(entry)
	# All existing sources of trust (conversation, employment, threats)
	# share the same clock. Do not replay daily decay while asleep.
	if person.has("player_trust"):
		var previous: int=int(person.get("trust_day",day))
		var elapsed:=maxi(0,day-previous)
		var floor_value:=clampf(anchor,-35.0,35.0)
		person.player_trust=roundi(move_toward(float(person.player_trust),floor_value,float(elapsed)))
		person.trust_day=maxi(previous,day)

static func attitude(person: Dictionary, day: int) -> Vector2:
	var fear := 0.0
	var goodwill := 0.0
	for entry in person.get("experiences",[]):
		var recency:=weight(person,entry,day)
		if entry.kind=="ameaça":
			fear += absf(entry.impact)*recency
		elif entry.kind=="ajuda":
			goodwill += entry.impact*recency
	return Vector2(clampf(fear-goodwill*.35,0.0,50.0),goodwill)

static func describe(entry: Dictionary, people: Array) -> String:
	if entry.kind=="enchente": return entry.line
	if entry.get("hops",0)>0:
		var name: String=str(entry.get("source_name",""))
		if name=="" and entry.source>=0 and entry.source<people.size(): name=people[entry.source].name
		return ("%s me contou: %s" % [name,entry.line]) if name!="" else "Ouvi dizer: "+str(entry.line)
	return "Presenciei: " + str(entry.line)
static func remap(person: Dictionary,records: Array,region: String,mapping: Dictionary) -> void:
	for entry in person.get("experiences",[]):
		for field in ["source","subject"]:
			var id: int=int(entry.get(field,-1))
			if id<0 or id>=records.size(): continue
			if not entry.has(field+"_uid"): entry[field+"_uid"]=Profile.uid_of(records[id],region)
			if field=="source" and not entry.has("source_name"): entry.source_name=records[id].name
			entry[field]=mapping.get(id,-1)
		entry.importance=importance(person,entry)

