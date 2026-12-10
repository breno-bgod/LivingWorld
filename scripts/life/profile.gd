extends RefCounted
const EntityRegistry=preload("res://scripts/entities/registry.gd")
const TRAITS := ["ambition","empathy","courage","social","discipline","curiosity"]
const LABELS := ["Ambição","Empatia","Coragem","Sociabilidade","Disciplina","Curiosidade"]
static func uid_of(person: Dictionary,region: String="vila_inicial") -> String:
	return str(person.get("uid",region+":"+str(person.id)))
static func ensure_identity(person: Dictionary,region: String) -> void:
	if not person.has("uid"): person.uid=uid_of(person,region)
	if not person.has("origin_region"): person.origin_region=region
	EntityRegistry.ensure_race(person)
static func ensure(person: Dictionary,seed_value: int,day: int,region: String="vila_inicial") -> void:
	ensure_identity(person,region)
	if person.get("life",{}) is Dictionary and person.get("life",{}).get("version",0)==1: return
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_value+int(person.id)*7919+131
	var traits: Dictionary={}
	for trait_value in TRAITS: traits[trait_value]=rng.randf_range(.15,.90)
	# Existing villagers keep their identities and economic state.
	person.life={"version":1,"traits":traits,"region_id":region,"born_day":day-roundi(float(person.age)*360.0),"social":65.0,"learning":0.0,"leisure":65.0,"stress":0.0,"skills":{},"contacts":{},"goals":[],"biography":[],"last_review":-100,"last_daily":-1,"last_career_change":day-30,"last_social_day":-1,"last_leisure_day":-1,"last_study_day":-1,"known":{}}
static func trait_value(person: Dictionary,key: String) -> float:
	return float(person.get("life",{}).get("traits",{}).get(key,.5))
static func summary(person: Dictionary) -> String:
	var values: Array[String]=[]
	for i in range(TRAITS.size()): values.append("%s %d" % [LABELS[i],roundi(trait_value(person,TRAITS[i])*100.0)])
	return " · ".join(values)

# The local index is never used as a global identity. Reconstruct old
# local contacts before a migration changes their index namespace.
static func capture_contacts(person: Dictionary,records: Array,region: String) -> void:
	var global_contacts: Dictionary=person.life.get("contact_uids",{})
	for id in person.life.get("contacts",{}):
		if id is int and id>=0 and id<records.size():
			var uid:=uid_of(records[id],region)
			global_contacts[uid]=maxi(int(global_contacts.get(uid,-1)),int(person.life.contacts[id]))
	if not global_contacts.is_empty(): person.life.contact_uids=global_contacts
static func local_contacts(person: Dictionary,records: Array,region: String,day: int) -> Dictionary:
	var result: Dictionary={}
	var global_contacts: Dictionary=person.life.get("contact_uids",{})
	for other in records:
		if not other.alive or other.id==person.id: continue
		var uid:=uid_of(other,region)
		if global_contacts.has(uid) and day-int(global_contacts[uid])<=90:
			result[other.id]=global_contacts[uid]
	return result
static func age_stage(person: Dictionary) -> int:
	return 0 if person.age<6 else (1 if person.age<12 else (2 if person.age<18 else (3 if person.age<65 else 4)))
static func working_age(person: Dictionary) -> bool:
	return age_stage(person)==3
