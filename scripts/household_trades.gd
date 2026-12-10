extends RefCounted

const TRACKS = ["terraplenagem","transporte","carpintaria","escadas"]

static func practice(person: Dictionary, role: int, effort: float) -> void:
	var skills: Dictionary = person.get("trade_skills",{})
	var key: String = TRACKS[role]
	skills[key] = minf(100.0,float(skills.get(key,0.0))+effort)
	person.trade_skills = skills

static func quality(crew: Array, people: Array) -> float:
	var total := 0.0
	for i in TRACKS.size():
		if i>=crew.size() or crew[i]<0: continue
		var person: Dictionary = people[crew[i]]
		total += person.get("trade_skills",{}).get(TRACKS[i],0.0)
	return roundf(60.0+total*.10)

static func learn_from_family(person: Dictionary, people: Array) -> void:
	if person.age<12.0 or person.age>=24.0: return
	for parent_id in person.parents:
		if parent_id<0 or parent_id>=people.size(): continue
		var mentor: Dictionary = people[parent_id]
		if not mentor.alive or not mentor.career in ["agricultor","lenhador","artesão","pescador"]: continue
		if person.actor.position.distance_squared_to(mentor.actor.position)>225.0: continue
		person.mentor = parent_id
		person.apprentice_days = int(person.get("apprentice_days",0))+1
		if person.age>=18 and person.career in ["morador","desempregado"] and person.apprentice_days>=5:
			person.career = mentor.career
		return

static func inherit(village, deceased: Dictionary) -> void:
	var heir: int = deceased.partner
	if heir<0 or not village.people[heir].alive:
		heir = -1
		for resident in village.people:
			if resident.alive and deceased.id in resident.parents:
				heir = resident.id
				break
	if heir>=0:
		village.people[heir].money += deceased.money
		preload("res://scripts/life/chronicle.gd").record(village.people[heir],village.day,"herança","Recebeu a herança de "+deceased.name,deceased.id)
	else: village.treasury+=deceased.money
	for house in village.houses:
		if house.get_meta("owner_id",-1)==deceased.id:
			house.set_meta("owner_id",heir)
	village.commerce.inherit(village,deceased.id,heir)
	deceased.money = 0.0
