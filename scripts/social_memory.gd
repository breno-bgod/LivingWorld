extends RefCounted

const LIMIT := 18
const RUMOR_RADIUS := 4.2
const MAX_RUMOR_HOPS := 2

# Detail encoded as values and IDs so every perspective survives a save.
static func learn(person: Dictionary, event: Dictionary, source: int, hops: int) -> bool:
	var memories: Array = person.get("experiences",[])
	var receipts: Dictionary = person.get("heard_events",{})
	if receipts.has(event.id): return false
	receipts[event.id] = event.day
	person.heard_events = receipts
	var entry := event.duplicate()
	entry.source = source
	entry.hops = hops
	entry.certainty = 1.0 if hops==0 else (.52 if hops==1 else .30)
	var reaction := 4
	if event.kind=="ameaça":
		var personal: bool = event.subject==person.id
		var family: bool = event.subject>=0 and (event.subject==person.partner or event.subject in person.parents)
		reaction = -16 if personal else (-10 if family or person.personality>=.35 else -3)
	entry.impact = roundi(reaction*entry.certainty)
	store(person,memories,entry)
	person.player_trust = clampi(person.get("player_trust",0)+entry.impact,-100,100)
	person.decision_wait = 0.0
	return true

static func store(person: Dictionary, memories: Array, entry: Dictionary) -> void:
	memories.append(entry)
	if memories.size()>LIMIT: memories.pop_front()
	person.experiences = memories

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
		var listener_pos: Vector3 = listener.actor.position
		var candidates: Array=people if spatial==null else spatial.query(listener_pos,RUMOR_RADIUS,12).map(func(id): return people[id])
		for speaker in candidates:
			if speaker.id==listener.id or not speaker.alive or speaker.age<6: continue
			var position: Vector3 = speaker.actor.position
			if listener_pos.distance_squared_to(position)>RUMOR_RADIUS*RUMOR_RADIUS: continue
			for entry in speaker.get("experiences",[]):
				if entry.kind=="enchente" or entry.hops>=MAX_RUMOR_HOPS or day-entry.day>3: continue
				if not best.is_empty() and (entry.day<best.day or (entry.day==best.day and (entry.id<best.id or (entry.id==best.id and entry.hops>=best.hops)))): continue
				if receipts.has(entry.id): continue
				best = entry
				source_id = speaker.id
		if source_id>=0 and learn(listener,best,source_id,best.hops+1):
			contacts += 1
	return contacts

static func prune(person: Dictionary, day: int) -> void:
	var receipts: Dictionary = person.get("heard_events",{})
	for event_id in receipts.keys():
		if day-receipts[event_id]>3: receipts.erase(event_id)

static func attitude(person: Dictionary, day: int) -> Vector2:
	var fear := 0.0
	var goodwill := 0.0
	for entry in person.get("experiences",[]):
		var recency := maxf(0.0,1.0-float(day-entry.day)/9.0)
		if entry.kind=="ameaça":
			fear += absf(entry.impact)*recency
		elif entry.kind=="ajuda":
			goodwill += entry.impact*recency
	return Vector2(clampf(fear-goodwill*.35,0.0,50.0),goodwill)

static func describe(entry: Dictionary, people: Array) -> String:
	if entry.kind=="enchente": return entry.line
	if entry.source>=0 and entry.source<people.size():
		return "%s me contou: %s" % [people[entry.source].name,entry.line]
	return "Presenciei: " + str(entry.line)
