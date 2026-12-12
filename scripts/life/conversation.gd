extends RefCounted

const PlayerProfile = preload("res://scripts/life/player_profile.gd")
const Memory = preload("res://scripts/social_memory.gd")
const Goals = preload("res://scripts/life/goals.gd")
const Races = preload("res://scripts/life/races.gd")

const BACKGROUNDS := [
	["Parti quando a colheita acabou. Na estrada, aprendi a reconhecer o que ainda dava para comer.", 3],
	["Costumava levar mercadorias entre dois vales. Juntei algumas moedas para recomeçar por aqui.", 23],
	["Fiquei com poucas coisas depois que a água levou nosso abrigo. Guardei o que pude carregar.", 1],
	["Trabalhei em oficinas antes de chegar. O que economizei ainda me ajuda quando o trabalho falta.", 13],
	["Viajei com minha família por algum tempo. A gente dividia a comida e guardava um pouco para o inverno.", 7],
]
const OPTIONS := {
	"introduce": "Contar de onde venho.",
	"greet": "Prazer em conhecer você.",
	"work": "Como você sobrevive por aqui?",
	"past": "Como você chegou até aqui?",
	"dream": "O que você quer para o futuro?",
	"pressure": "Você está escondendo algo. Conte logo.",
}

static func seed(person: Dictionary, rng: RandomNumberGenerator) -> void:
	var origin := rng.randi_range(0, BACKGROUNDS.size()-1)
	person["background"] = origin
	person.money = BACKGROUNDS[origin][1] + rng.randi_range(0, 5)

static func opening(person: Dictionary) -> String:
	var trust := int(person.get("player_trust", 0))
	if trust <= -12:
		return "Espero que desta vez você respeite meu espaço."
	if trust >= 12:
		return "Que bom ver você. Como vão as coisas?"
	# Fase 13: cada povo cumprimenta do seu jeito (só a abertura;
	# confiança e tópicos não mudam).
	return String(Races.data_of(Races.race_of_person(person)).get("greeting", "Oi. Tudo bem por aí?"))

static func answer(person: Dictionary, crowd: Array, topic: String, day: int, community: String, player_profile: Dictionary = {}) -> String:
	Memory.prune(person, day)
	var trust := int(person.get("player_trust", 0))
	var replies: Dictionary = person.get("dialogue_replies", {})
	var presence := int(player_profile.get("skills",{}).get("presence",0))
	if topic == "introduce" and PlayerProfile.valid(player_profile):
		var reaction := PlayerProfile.first_impression(player_profile,person)
		if not person.get("knows_player_origin", false):
			person["knows_player_origin"] = true
			change(person, reaction+presence, day)
		var name_and_origin := "%s, %s" % [player_profile.name,PlayerProfile.ORIGINS[player_profile.origin].to_lower()]
		if reaction < 0:
			return "%s. Vou guardar o nome. O que me interessa é como você age por aqui." % name_and_origin
		if reaction > 1:
			return "%s. Conheço gente que teve uma vida parecida. Vai ser bom conversar." % name_and_origin
		return "%s. Então é de lá que você vem. Prazer em conhecer." % name_and_origin
	if topic == "pressure":
		change(person, -9, day)
		return "Minha vida é assunto meu. Se quiser conversar, mude o tom."
	match topic:
		"greet":
			reward(person, replies, topic, day, 4+presence)
			return "Foi bom conversar." if trust > -10 else "Certo. Podemos começar de novo, aos poucos."
		"work":
			if trust < -12:
				return "Ainda prefiro guardar isso para mim."
			reward(person, replies, topic, day, 3)
			return routine(person, community)
		"past", "dream":
			var openness := roundi(float(person.get("personality", .5))*7)
			var threshold := 5+openness if topic == "past" else 3+openness
			if trust < threshold:
				return "Talvez eu te conte quando nos conhecermos melhor."
			reward(person, replies, topic, day, 2)
			if topic == "dream":
				match Goals.choose_ambition(person):
					"enterprise": return "Quero ganhar o suficiente para abrir uma oficina e viver do meu trabalho."
					"family": return "Sonho com um lar que possa dividir com quem eu gosto."
					"leadership": return "Quero que as pessoas confiem em mim para conduzir este grupo."
					_: return "Quero aprender um ofício e ter com que me sustentar."
			return history(person, crowd, day)
	return "Ainda não sei o que te dizer."

static func reward(person: Dictionary, replies: Dictionary, topic: String, day: int, amount: int) -> void:
	if replies.get(topic, -1) == day:
		return
	replies[topic] = day
	person["dialogue_replies"] = replies
	change(person, amount, day)

static func change(person: Dictionary, amount: int, day: int) -> void:
	person["player_trust"] = clampi(int(person.get("player_trust", 0))+amount, -100, 100)
	person["trust_day"] = day
	person["decision_wait"] = 0.0

static func routine(person: Dictionary, community: String) -> String:
	if person.has("wild_home") or community.is_empty():
		return "Vivo por minha conta. Procuro comida e escolho com cuidado onde passo a noite."
	if float(person.get("money", 0.0)) <= 4.0:
		return "Em %s eu faço o que aparece. Ultimamente, quase tudo que ganho vira comida." % community
	if float(person.get("money", 0.0)) >= 23.0:
		return "As coisas andam bem em %s. Consegui guardar dinheiro e já posso investir no meu trabalho." % community
	match str(person.get("task", "")):
		"frontier_hunt", "caçador": return "Quando a reserva baixa eu saio atrás de caça. O que trago vai para a fogueira."
		"frontier_cook", "cozinheiro": return "Estou preparando o que o pessoal trouxe para todo mundo poder comer."
		"frontier_build", "wood", "lenhador": return "Hoje estou juntando madeira e ajudando a levantar abrigo."
		_: return "Em %s, cada um ajuda como pode. Eu cuido de %s e ajudo a repor a comida e a água." % [community, person.get("career","tarefas do dia")]

static func history(person: Dictionary, crowd: Array, day: int) -> String:
	var memories: Array = person.get("experiences", [])
	for index in range(memories.size()-1, -1, -1):
		var entry: Dictionary = memories[index]
		if entry.kind == "enchente" and Memory.weight(person, entry, day) > .25:
			return Memory.describe(entry, crowd)
	var background := int(person.get("background", -1))
	if background >= 0 and background < BACKGROUNDS.size():
		return BACKGROUNDS[background][0]
	return "Passei por muita coisa antes de te conhecer. Por enquanto prefiro falar do presente."
