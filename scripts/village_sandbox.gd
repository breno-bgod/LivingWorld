extends RefCounted

const SocialMemory = preload("res://scripts/social_memory.gd")
const Geo = preload("res://scripts/geometry.gd")

const HOUSE_PRICE = 24
const BUILD_BOARDS = 4
const RENT = 2

var society
var coins := 30
var partner := -1
var leader := -1
var rival := -1
var generosity := 0
var intimidation := 0
var next_memory_id := 0
var news := "A vila ainda está conhecendo você."

func _init(village) -> void:
	society = village

func nearest_person(at: Vector3) -> Dictionary:
	var nearest: Dictionary = {}
	var distance := 5.0
	for person in society.people:
		if person.alive and person.age >= 2:
			var gap: float = person.actor.position.distance_to(at)
			if gap < distance:
				distance = gap
				nearest = person
	return nearest

func nearest_house(at: Vector3) -> Node3D:
	var nearest: Node3D
	var distance := 5.0
	for house in society.houses:
		if house.get_meta("under_construction",false): continue
		var gap: float = house.position.distance_to(at)
		if gap < distance:
			distance = gap
			nearest = house
	return nearest

func remember(person: Dictionary, line: String, trust_change: int) -> void:
	SocialMemory.prune(person,society.day)
	person.trust_day=society.day
	person.player_trust = clampi(person.get("player_trust", 0) + trust_change, -100, 100)
	person.memory.append(line)
	if person.memory.size() > 8:
		person.memory.pop_front()

func spread(at: Vector3, kind: String, line: String, radius: float, subject: int = -1) -> int:
	var event := {"id":next_memory_id,"day":society.day,"kind":kind,"line":line,"subject":subject}
	if subject>=0 and subject<society.people.size(): event.subject_uid=society.people[subject].uid
	var witnesses := 0
	for person in society.people:
		if person.alive and person.age>=6 and person.actor.position.distance_to(at)<=radius:
			SocialMemory.learn(person,event,-1,0)
			witnesses += 1
	if witnesses==0: return 0
	next_memory_id += 1
	if kind=="ajuda":
		generosity += witnesses
	else:
		intimidation += witnesses
	news = "%d morador(es) presenciaram o ocorrido." % witnesses
	return witnesses

func talk(person: Dictionary) -> String:
	if SocialMemory.attitude(person,society.day).x>=8.0:
		return "%s prefere manter distância depois do que aconteceu." % person.name
	if person.get("last_talk", -1) != society.day:
		person.last_talk = society.day
		remember(person, "Conversamos no dia %d." % (society.day + 1), 4)
	return "%s gostou de conversar." % person.name if person.player_trust >= 0 else "%s ainda desconfia de você." % person.name

func flirt(person: Dictionary) -> String:
	if person.age < 18 or person.partner >= 0 or person.get("with_player", false) or person.has("lease") or partner >= 0:
		return "Esse romance não está disponível."
	if SocialMemory.attitude(person,society.day).x>=6.0 or person.get("player_trust", 0) < 8:
		return "Vocês ainda precisam se conhecer melhor."
	if person.get("last_flirt", -1) == society.day:
		return "Vocês já tiveram um encontro hoje."
	person.last_flirt = society.day
	person.affection = person.get("affection", 0) + 1
	if person.affection < 3:
		return "%s quer se encontrar com você de novo." % person.name
	person.with_player = true
	partner = person.id
	for house in society.houses:
		if house.get_meta("player_home", false) and not house.get_meta("ruined", false):
			person.home = society.household_spot(house,person.id)
			break
	remember(person, "Decidimos formar uma família.", 8)
	return "%s agora é seu par." % person.name

func threaten(person: Dictionary) -> String:
	if person.age < 18:
		return "Essa interação está disponível com adultos."
	if person.get("last_threat", -1) == society.day:
		return "Essa ameaça já foi lembrada hoje."
	person.last_threat = society.day
	person.grievance = person.get("grievance", 0) + 3
	spread(person.actor.position, "ameaça", "O jogador ameaçou %s." % person.name, 12.0,person.id)
	return news

func hire(person: Dictionary) -> String:
	if person.age < 18 or person.age >= 65 or person.career != "desempregado" or coins < 8:
		return "A contratação custa 8 moedas e exige um adulto desempregado."
	if SocialMemory.attitude(person,society.day).x>=8.0:
		return "%s recusou o trabalho por causa da ameaça que lembra." % person.name
	coins -= 8
	person.money += 8
	person.career = "agricultor"
	remember(person, "O jogador me deu trabalho.", 16)
	spread(person.actor.position, "ajuda", "O jogador contratou %s." % person.name, 12.0,person.id)
	return "%s começou a produzir alimentos para a vila." % person.name

func buy(house: Node3D) -> String:
	if not is_instance_valid(house) or house.get_meta("ruined", false):
		return "Aproxime-se de uma casa habitável."
	if house.get_meta("player_owned", false):
		return "A casa já é sua."
	if coins < HOUSE_PRICE:
		return "A casa custa %d moedas." % HOUSE_PRICE
	coins -= HOUSE_PRICE
	var old_owner: int = house.get_meta("owner_id",-1)
	if old_owner>=0 and old_owner<society.people.size() and society.people[old_owner].alive:
		society.people[old_owner].money += HOUSE_PRICE
	else:
		society.treasury += HOUSE_PRICE
	house.remove_meta("owner_id")
	house.set_meta("player_owned", true)
	return "Casa comprada. Você pode morar nela ou alugá-la."

func build(at: Vector3, style: int = -1) -> String:
	var terrain = society.terrain
	if at.x < 5 or at.z < 5 or at.x > 1019 or at.z > 1019:
		return "Escolha um terreno dentro do mapa."
	var chosen: int = society.houses.size() % 3 if style < 0 else posmod(style,3)
	var grade: Dictionary = society.plot(at,0.0,chosen)
	if grade.depth > 0.05:
		return "Escolha um terreno seco, incluindo a entrada da casa."
	if grade.level-grade.low > .90 or grade.level-grade.approach > .85 or grade.approach-grade.level > .55:
		return "Procure um lote mais plano: desnível máximo de 0,90 m sob a casa."
	if not society.plot_clear(at):
		return "Deixe espaço entre as construções e os canteiros existentes."
	if terrain.village_path(at.x, at.z) > 0.20:
		return "Deixe o caminho da vila livre."
	if not society.forest.nearest(at, 4.0).is_empty():
		return "Limpe o terreno ao redor antes de construir."
	society.queue_work(at,chosen,true,BUILD_BOARDS)
	return "Obra encomendada: %s. A equipe vai buscar %d tábuas na serraria." % [Geo.HOUSE_STYLES[chosen],BUILD_BOARDS]

func rent(house: Node3D, person: Dictionary) -> String:
	if not is_instance_valid(house) or not house.get_meta("player_owned", false) or house.get_meta("ruined", false):
		return "Aproxime-se de uma casa sua que esteja habitável."
	if house.get_meta("tenant", -1) >= 0 or house.get_meta("player_home", false):
		return "Esta casa já está ocupada."
	if person.is_empty() or person.age < 18 or person.get("with_player", false):
		return "Um adulto disponível precisa estar perto para aceitar o aluguel."
	var household: Array[int] = [person.id]
	if person.partner >= 0:
		household.append(person.partner)
	for member in society.people:
		if member.alive and member.age < 18:
			for parent in member.parents:
				if parent in household:
					household.append(member.id)
					break
	for member_id in household:
		if society.people[member_id].has("lease"):
			return "A família já tem um contrato de aluguel."
	var rate: int = house.get_meta("rent_rate",RENT)
	if person.money < rate:
		return "%s não tem renda para o aluguel de hoje." % person.name
	house.set_meta("tenant", person.id)
	for member_id in household:
		var member: Dictionary = society.people[member_id]
		member.previous_home = member.home
		member.lease = house
		member.home = society.household_spot(house,member.id)
	if rate==0:
		remember(person,"O jogador ofereceu moradia à minha família.",12)
		spread(person.actor.position,"ajuda","O jogador ofereceu moradia à família de %s." % person.name,10.0,person.id)
	else:
		remember(person, "Aluguei uma casa do jogador.", 8)
	return "A família de %s mudou de casa. Aluguel diário: %d moedas." % [person.name, rate]

func cycle_rent(house: Node3D) -> String:
	if not is_instance_valid(house) or not house.get_meta("player_owned",false):
		return "Somente o proprietário pode definir o aluguel."
	var options := [0,2,4]
	var old: int = house.get_meta("rent_rate",RENT)
	var rate: int = options[(options.find(old)+1)%options.size()]
	house.set_meta("rent_rate",rate)
	return "Aluguel atualizado para %d moedas por dia." % rate

func settle(house: Node3D) -> String:
	if not is_instance_valid(house) or not house.get_meta("player_owned", false) or house.get_meta("ruined", false) or house.get_meta("tenant", -1) >= 0:
		return "Aproxime-se de uma casa sua, livre e habitável."
	for other in society.houses:
		other.remove_meta("player_home")
	house.set_meta("player_home", true)
	for person in society.people:
		if person.alive and (person.id == partner or person.get("player_family", false)):
			person.home = society.household_spot(house,person.id)
	return "Esta é sua casa. Seu par e seus filhos podem morar aqui."

func adopt(house: Node3D) -> String:
	if partner < 0 or not is_instance_valid(house) or not house.get_meta("player_home", false) or house.get_meta("ruined", false):
		return "Para adotar, forme um casal e escolha uma casa para a família."
	if society.people.any(func(person): return person.alive and person.get("player_family", false)):
		return "Sua família já tem uma criança."
	society.add_person(3.0, society.rng.randi_range(0, 1), "morador")
	var child: Dictionary = society.people[-1]
	child.player_family = true
	child.parents = [partner]
	child.home = society.household_spot(house,child.id)
	child.actor.position = child.home
	society.family.daily(society,society.day)
	preload("res://scripts/life/chronicle.gd").record(child,society.day,"adoção","Foi adotado pela família do jogador.",partner)
	preload("res://scripts/life/chronicle.gd").record(society.people[partner],society.day,"adoção","Adotou "+child.name,child.id)
	return "%s entrou para sua família." % child.name

func daily(day: int) -> void:
	if partner >= 0 and not society.people[partner].alive:
		partner = -1
	for person in society.people:
		if person.alive and person.age >= 18 and person.age < 65:
			if person.career == "morador":
				person.career = "desempregado"
	for house in society.houses:
		var tenant: int = house.get_meta("tenant", -1)
		if tenant < 0:
			continue
		var person: Dictionary = society.people[tenant]
		var rate: int = house.get_meta("rent_rate",RENT)
		if house.get_meta("ruined", false) or not person.alive or person.money < rate:
			for member in society.people:
				if member.get("lease") == house:
					member.home = member.previous_home
					member.erase("lease")
			house.remove_meta("tenant")
			news = "O contrato da família de %s terminou." % person.name
		else:
			if rate>0 and society.commerce.ledger.transfer(society,society.commerce.shops,person.id,-2,rate,"aluguel"):
				person.life.finance.spent+=rate
	if day % 3 == 0 or leader < 0 or not society.people[leader].alive:
		elect()

func elect() -> void:
	var best := -INF
	var next := -1
	var threat_score := 5
	rival = -1
	for person in society.people:
		if not person.alive or person.age < 18:
			continue
		var score: float = person.happiness + person.education + 0.6 * person.get("player_trust", 0) + 3 * person.personality
		if score > best:
			best = score
			next = person.id
		var grievance: int = person.get("grievance", 0)
		if grievance > threat_score and grievance > person.get("player_trust", 0):
			rival = person.id
			threat_score = grievance
	if next != leader:
		leader = next
		if leader >= 0:
			news = "%s assumiu a liderança da vila." % society.people[leader].name

func apply_policy() -> void:
	if leader >= 0 and society.food < 26 and society.economy.field_food > 0:
		news = "%s pediu ajuda para levar a colheita ao celeiro." % society.people[leader].name
	if rival >= 0 and society.goods >= 1:
		society.goods -= 1
		news = "%s desviou mercadorias da vila." % society.people[rival].name
