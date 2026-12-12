extends RefCounted
const Races=preload("res://scripts/life/races.gd")
# Derived index; simulation owners retain authoritative records.
var entries: Dictionary={}
var collisions: Array[String]=[]
var counts: Dictionary={}
var revision: int=0

static func valid_race(person: Dictionary) -> bool:
	if not person.has("race_id"): return true
	return Races.is_known(person.race_id)

static func ensure_race(person: Dictionary) -> void:
	# Fase 13: raça desconhecida/ausente vira humano — save antigo
	# (antes das raças) carrega limpo, todo mundo humano.
	person.race_id=Races.sanitize(person.get("race_id","human"))

func register(kind: String,uid: String,region: String,record: Dictionary) -> bool:
	if uid.is_empty() or kind.is_empty(): return false
	var key: String=kind+"/"+uid
	if entries.has(key):
		collisions.append(key)
		return false
	entries[key]={"kind":kind,"uid":uid,"region":region,"record":record}
	counts[kind]=int(counts.get(kind,0))+1
	return true

func lookup(kind: String,uid: String) -> Dictionary:
	return entries.get(kind+"/"+uid,{})

func rebuild(home_people: Array,regions: Dictionary,habitats: Dictionary,trees: Array) -> void:
	entries.clear()
	collisions.clear()
	counts.clear()
	for person in home_people:
		ensure_race(person)
		register("npc",str(person.get("uid","vila_inicial:"+str(person.id))),"vila_inicial",person)
	for region in regions.values():
		for person in region.people:
			if person.get("emigrated",false): continue
			ensure_race(person)
			register("npc",str(person.uid),str(region.id),person)
	for habitat in habitats.values():
		for animal in habitat.animals:
			register("animal",str(animal.id),str(habitat.id),animal)
	for tree in trees:
		register("tree",str(tree.id),"",tree)
	revision+=1

func report() -> String:
	return "Registro: %d NPCs (inclui falecidos) · %d animais · %d árvores (inclui registros antigos) · %d colisões de ID" % [int(counts.get("npc",0)),int(counts.get("animal",0)),int(counts.get("tree",0)),collisions.size()]
