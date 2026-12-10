extends RefCounted
const TRAITS := ["ambition","empathy","courage","social","discipline","curiosity"]
const LABELS := ["Ambição","Empatia","Coragem","Sociabilidade","Disciplina","Curiosidade"]
static func ensure(person: Dictionary,seed_value: int,day: int) -> void:
	if person.get("life",{}) is Dictionary and person.get("life",{}).get("version",0)==1: return
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_value+int(person.id)*7919+131
	var traits: Dictionary={}
	for trait_value in TRAITS: traits[trait_value]=rng.randf_range(.15,.90)
	# Existing villagers keep their identities and economic state.
	person.life={"version":1,"traits":traits,"region_id":"vila_inicial","born_day":day-roundi(float(person.age)*360.0),"social":65.0,"learning":0.0,"leisure":65.0,"stress":0.0,"skills":{},"contacts":{},"goals":[],"biography":[],"last_review":-100,"last_daily":-1,"last_career_change":day-30,"last_social_day":-1,"last_leisure_day":-1,"last_study_day":-1,"known":{}}
static func trait_value(person: Dictionary,key: String) -> float:
	return float(person.get("life",{}).get("traits",{}).get(key,.5))
static func summary(person: Dictionary) -> String:
	var values: Array[String]=[]
	for i in range(TRAITS.size()): values.append("%s %d" % [LABELS[i],roundi(trait_value(person,TRAITS[i])*100.0)])
	return " · ".join(values)
