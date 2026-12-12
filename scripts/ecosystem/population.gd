extends RefCounted
const Species=preload("res://scripts/ecosystem/species.gd")
const Habitat=preload("res://scripts/ecosystem/habitat.gd")
var next_id:=0
func add(h: Dictionary,kind: String,age: int,sex: int,domestic: bool,rng: RandomNumberGenerator,day: int,mother: int=-1,father: int=-1) -> Dictionary:
	var a:=Species.create(next_id,kind,age,sex,domestic,Habitat.point(h,rng,domestic),day)
	a.mother=mother
	a.father=father
	next_id+=1
	h.animals.append(a)
	return a
# Fase 11: "counts" opcional vem da tabela de fauna por perigo
# (exploration_zones.gd) — presa perto do spawn, lobo mais fundo.
# Sem counts, comportamento antigo. O tigre nunca entra aqui.
func seed(h: Dictionary,day: int,domesticated: bool = true,density: float = 1.0,counts: Dictionary = {}) -> void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=int(h.seed)
	for kind in Species.WILD:
		var count: int=int(counts.get(kind,{"rabbit":16,"deer":10,"wolf":3,"goat":8,"hen":10}[kind]))
		for i in range(roundi(count*density)):
			var info: Dictionary=Species.DATA[kind]
			add(h,kind,rng.randi_range(info.adult,info.adult*2),i%2,false,rng,day)
	if not domesticated:
		return
	# Initial domestic animals are taken from the wild stock, not cloned.
	for kind in ["goat","hen"]:
		for a in h.animals:
			if a.kind==kind and a.age>=Species.DATA[kind].adult:
				a.domestic=true
				a.position=Habitat.point(h,rng,true)
				if Species.count(h,kind,1)>=2: break
func remove(h: Dictionary,a: Dictionary,cause: String) -> void:
	h.animals.erase(a)
	h.deaths+=1
	if cause=="predation": h.predation+=1
	if cause=="hunt": h.hunted+=1

## Fase 9: quantos tigres existem em TODOS os habitats (teto global 1).
static func count_tigers(habitats: Dictionary) -> int:
	var total := 0
	for h in habitats.values():
		total += Species.count(h, "tiger")
	return total

## Fase 9: gera o tigre de verdade, uma única vez (teto 1), no habitat
## mais próximo da vila inicial. Só chamado quando Tiger.should_visit()
## abriu uma visita (society.gd daily marca spawn_pending e world.gd
## advance_day chama isto). Devolve o animal ou {} quando já existe um.
func spawn_tiger(habitats: Dictionary, home: Vector2, day: int, rng: RandomNumberGenerator) -> Dictionary:
	if count_tigers(habitats) > 0:
		return {}
	var best: Dictionary = {}
	var best_d2 := INF
	for h in habitats.values():
		var d2 := Vector2(h.center).distance_squared_to(home)
		if d2 < best_d2:
			best_d2 = d2
			best = h
	if best.is_empty():
		return {}
	var tiger := add(best, "tiger", Species.DATA["tiger"]["adult"], 0, false, rng, day)
	tiger["spawn_day"] = day
	return tiger
func daily(h: Dictionary,day: int,rng: RandomNumberGenerator) -> void:
	var dead: Array=[]
	var births: Array=[]
	var males: Dictionary={}
	var counts: Dictionary={}
	for a in h.animals:
		var key: String=a.kind+str(a.domestic)
		counts[key]=int(counts.get(key,0))+1
		if a.sex==0 and a.age>=Species.DATA[a.kind].adult and a.health>45: males[key]=a.id
	var demand:=0.0
	for a in h.animals:
		var info: Dictionary=Species.DATA[a.kind]
		demand+=float(info.feed)*(.65 if a.age<info.adult else 1.0)
	# Equal access avoids starving the last species in insertion order.
	var ration:=clampf(float(h.forage)/maxf(.001,demand),0,1)
	for a in h.animals:
		var info: Dictionary=Species.DATA[a.kind]
		a.age+=1
		if a.kind!="wolf":
			var feed: float=info.feed*(.65 if a.age<info.adult else 1.0)
			h.forage=maxf(0.0,float(h.forage)-feed*ration)
			a.hunger=clampf(float(a.hunger)+9.0-21.0*ration,0,100)
		else: a.hunger=minf(100.0,a.hunger+1.8)
		# Fase 12: animal domado e cuidado pelo jogador — a fome
		# nao passa do ponto de dano enquanto ele acompanha.
		# Fase 14: o covil da gruta e um encontro fixo, nao uma
		# teia alimentar — os lobos cacam fora da gruta e o coelho
		# vive da boca da caverna; sem isso o covil se extinguia
		# sozinho (predacao + fome) antes de o jogador chegar.
		if bool(a.get("tamed", false)) or bool(h.get("cave", false)): a.hunger=minf(float(a.hunger),40.0)
		a.health=clampf(a.health+(1.0 if a.hunger<45 else -2.0)-maxf(0.0,a.hunger-75.0)*.07,0,100)
		if a.health<=0 or (a.age>=info.life and not bool(h.get("cave", false))):
			dead.append(a)
			continue
		var key: String=a.kind+str(a.domestic)
		var cap: int=info.cap if not a.domestic else (12 if a.kind=="goat" else 16)
		if a.due>=0 and day>=a.due:
			var count:=mini(int(info.litter),mini(cap-int(counts[key]),Habitat.CAPACITY-h.animals.size()-births.size()))
			for i in range(maxi(0,count)):
				births.append({"kind":a.kind,"domestic":a.domestic,"mother":a.id,"father":a.father})
				counts[key]+=1
			a.due=-1
		# Fase 12: domado nao reproduz nesta fase (criacao adiada).
		# Fase 14: o covil tem exatamente 2 lobos + 1 coelho.
		if a.sex==1 and not bool(a.get("tamed", false)) and not bool(h.get("cave", false)) and a.age>=info.adult and a.age<info.life*.75 and a.due<0 and a.health>65 and a.hunger<25 and males.has(key) and int(counts[key])<cap:
			var density: float=float(counts[key])/float(cap)
			if rng.randf()<float(info.chance)*(1.0-density):
				a.due=day+int(info.gestation)
				a.father=males[key]
		# Fase 12: quem move o animal domado e o mundo (segue o
		# jogador) — a rotina diaria nao o teleporta de volta.
		# Fase 14: a fauna da gruta fica na gruta — a rotina diaria
		# nao a teleporta para os sitios externos do habitat.
		if day%14==a.id%14 and not bool(a.get("tamed", false)) and not bool(h.get("cave", false)): a.position=Habitat.point(h,rng,a.domestic)
	for a in dead: remove(h,a,"natural")
	for b in births:
		add(h,b.kind,0,rng.randi_range(0,1),b.domestic,rng,day,b.mother,b.father)
		h.births+=1
