extends RefCounted

const FIELDS = ["policy","proposal","vote_day","report"]
const LABELS = {"balanced":"Rotina da vila","food":"Preparar conservas","homes":"Priorizar moradias"}

var policy := "balanced"
var proposal := ""
var vote_day := -1
var report := "O conselho ainda não votou."

func propose(key: String, day: int) -> String:
	if not key in ["food","homes"]: return "Proposta indisponível."
	if vote_day>=0: return "Já existe uma votação marcada para amanhã."
	proposal = key
	vote_day = day+1
	return "O conselho vai votar amanhã: " + LABELS[key] + "."

func daily(village) -> void:
	if vote_day>=0 and village.day>=vote_day:
		resolve(village)
	if policy=="food" and village.food>=12 and village.economy.farm.salt>0:
		village.economy.farm.conserve(village.economy,{},true)

func resolve(village) -> void:
	var food_votes := 0
	var housing_votes := 0
	var damaged: bool = village.houses.any(func(house): return house.get_meta("integrity",100.0)<80.0)
	for resident in village.people:
		if not resident.alive or resident.age<18.0: continue
		var food_need: float = resident.hunger*.42 + (9.0 if village.food<30.0 else 0.0)
		var home_need: float = (12.0 if damaged else 0.0)+(9.0 if not village.economy.dry(resident.home) else 0.0)
		var influence := clampf(float(resident.get("player_trust",0))*.12,-6.0,6.0)+2.0
		if proposal=="food": food_need += influence
		else: home_need += influence
		if food_need+resident.personality*3.0 >= home_need: food_votes += 1
		else: housing_votes += 1
	if food_votes!=housing_votes:
		policy = "food" if food_votes>housing_votes else "homes"
	report = "%s · %d votos por conservas, %d por moradias." % [LABELS[policy],food_votes,housing_votes]
	village.events.append(report)
	proposal = ""
	vote_day = -1
