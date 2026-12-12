extends Node3D
const Species=preload("res://scripts/ecosystem/species.gd")
const Habitat=preload("res://scripts/ecosystem/habitat.gd")
const Population=preload("res://scripts/ecosystem/population.gd")
const FoodWeb=preload("res://scripts/ecosystem/food_web.gd")
const Husbandry=preload("res://scripts/ecosystem/husbandry.gd")
const Migration=preload("res://scripts/ecosystem/migration.gd")
const Visuals=preload("res://scripts/ecosystem/visuals.gd")
const AnimalTriggers=preload("res://scripts/ecosystem/animal_triggers.gd")
const AnimalCombat=preload("res://scripts/ecosystem/combat.gd")
const Taming=preload("res://scripts/ecosystem/taming.gd")
const ExplorationZones=preload("res://scripts/exploration_zones.gd")
var population:=Population.new()
var visuals:=Visuals.new()
var habitats: Dictionary={}
var last_day:=0
var home_point:=Vector2.ZERO
var seed_value:=0
var tick_clock:=0.0
var tick_rng:=RandomNumberGenerator.new()
var last_attack_msec:=0
const TICK_INTERVAL:=0.5
func setup(terrain,regions: Dictionary,home: Vector2,seed_value: int,day: int,frontier: bool = false) -> void:
	self.seed_value=seed_value
	home_point=home
	tick_rng.seed=seed_value+101
	add_child(visuals)
	visuals.terrain=terrain
	habitats["vila_inicial"]=Habitat.create("vila_inicial",home,terrain,seed_value+83)
	for r in regions.values():
		habitats[r.id]=Habitat.create(r.id,r.center,terrain,int(r.seed)+83)
	if frontier:
		add_wild_habitats(terrain,regions,home,seed_value)
	for h in habitats.values():
		# Fase 11: fauna pela zona do centro do habitat (perigo 0..3).
		population.seed(h,day,not frontier,.70 if frontier else 1.0,ExplorationZones.creature_counts_at(h.center.x,h.center.y))
		h.last_day=day
	last_day=day
func add_wild_habitats(terrain, regions: Dictionary, home: Vector2, seed_value: int) -> void:
	var candidates: Array[Vector2] = []
	for z in range(90,935,70):
		for x in range(90,935,70):
			if terrain.depth(x,z) < .055 and terrain.biome(x,z) in ["field","forest","mountain"]:
				candidates.append(Vector2(x,z))
	var centers: Array[Vector2] = [home]
	for region in regions.values():
		centers.append(region.center)
	for i in range(4):
		var best := Vector2.INF
		var score := 0.0
		for p in candidates:
			var distance := INF
			for center in centers:
				distance = minf(distance, p.distance_squared_to(center))
			if distance > score:
				best = p
				score = distance
		if not best.is_finite() or score < 85.0*85.0:
			break
		centers.append(best)
		var key := "selvagem_%d" % (i+1)
		habitats[key] = Habitat.create(key,best,terrain,seed_value+361+97*i)

## Fase 9: gera o tigre de verdade (teto global 1) no habitat mais
## próximo da vila. Só chamado por world.gd quando a visita do tigre
## foi agendada (tiger_state.spawn_pending). Devolve o animal ou {}.
func spawn_tiger(day: int) -> Dictionary:
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_value+day*7919
	return population.spawn_tiger(habitats,home_point,day,rng)


## Fase 14: habitat da Gruta Fria — 2 lobos de covil + 1 coelho,
## presos aos limites da gruta (cave_bounds). Criado pelo mundo
## depois que a gruta nasce (world.gd setup_cave); se o save já
## traz o habitat, não duplica nem repovoa (morte é permanente).
func add_cave_habitat(center: Vector2, den: Vector2, bounds: Rect2) -> void:
	if habitats.has("gruta_fria"):
		return
	var h := Habitat.create("gruta_fria", center, visuals.terrain, seed_value + 977)
	h["cave"] = true
	h["cave_bounds"] = bounds
	habitats["gruta_fria"] = h
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 977
	for i in 2:
		var wolf := population.add(h, "wolf", Species.DATA["wolf"]["adult"] + i, i % 2, false, rng, last_day)
		wolf.position = den + Vector2(float(i) * 2.0 - 1.0, float(i))
	var rabbit := population.add(h, "rabbit", Species.DATA["rabbit"]["adult"], 1, false, rng, last_day)
	rabbit.position = den + Vector2(3.0, -2.0)


## Fase 9: onde está o tigre, se existir um: {"habitat": h, "animal": a}.
func find_tiger() -> Dictionary:
	for h in habitats.values():
		for animal in h.animals:
			if String(animal.kind)=="tiger":
				return {"habitat":h,"animal":animal}
	return {}


## Fase 9: loop de decisão dos animais, a cada 0,5 s, só nos habitats
## perto do observador (mesmo raio de visuals.tick). Antes, o animal
## só mudava de lugar 1 vez por dia (Population.daily). Agora a presa
## foge do jogador, o predador persegue a presa e o tigre caça — com
## o jogador como presa quando ele chega perto demais.
## Devolve eventos para o mundo aplicar: {"type":"predator_attack",
## "kind": "tiger"/"wolf", "damage": float}. O dano passa por
## take_combat_hit() no mundo (armadura reduz), nunca direto aqui.
func tick(dt: float, observer: Vector3, day: int) -> Array:
	tick_clock+=dt
	if tick_clock<TICK_INTERVAL:
		return []
	tick_clock=0.0
	var events: Array=[]
	var pending_kills: Array=[]
	var center:=Vector2(observer.x,observer.z)
	for h in habitats.values():
		if center.distance_squared_to(h.center)>170.0*170.0:
			continue
		for animal in h.animals:
			AnimalTriggers.ensure_animal_fields(animal)
			# Fase 12: animal domado nao decide sozinho aqui — o
			# mundo o move (segue o jogador ou espera). Ele continua
			# podendo ser presa de predador no calculo abaixo.
			if bool(animal.get("tamed", false)):
				continue
			var kind:=String(animal.kind)
			var pos:=Vector2(animal.position)
			var player_d2:=pos.distance_squared_to(center)
			var threat:=INF
			if player_d2<15.0*15.0:
				threat=sqrt(player_d2)
			var prey_d:=INF
			var prey: Dictionary={}
			if AnimalTriggers.is_predator(kind):
				for other in h.animals:
					if other==animal or not AnimalTriggers.is_prey(String(other.kind)):
						continue
					var d:=pos.distance_to(Vector2(other.position))
					if d<prey_d:
						prey_d=d
						prey=other
				# O jogador também é presa para o predador.
				if player_d2<prey_d*prey_d:
					prey_d=sqrt(player_d2)
			elif AnimalTriggers.is_prey(kind):
				# A presa também foge do predador, não só do jogador.
				for other in h.animals:
					if other==animal or not AnimalTriggers.is_predator(String(other.kind)):
						continue
					threat=minf(threat,pos.distance_to(Vector2(other.position)))
			var decision: Dictionary=AnimalTriggers.decide_animal(animal,threat,prey_d,tick_rng)
			match String(decision.get("action","graze")):
				"flee","hide":
					var away: Vector2=(pos-center).normalized() if pos.distance_to(center)>0.1 else Vector2.from_angle(tick_rng.randf()*TAU)
					_move_animal(h,animal,pos+away*2.0,day)
					AnimalTriggers.record_escape(animal)
				"stalk":
					if not prey.is_empty():
						_move_animal(h,animal,pos.move_toward(Vector2(prey.position),1.0),day)
					elif prey_d<INF:
						_move_animal(h,animal,pos.move_toward(center,1.0),day)
				"hunt":
					var target_pos:=center if prey.is_empty() and prey_d<INF else (Vector2(prey.position) if not prey.is_empty() else pos)
					_move_animal(h,animal,pos.move_toward(target_pos,2.5),day)
					if pos.distance_to(target_pos)<=2.0:
						if prey.is_empty():
							# Fase 9.1: telegraph — o predador se prepara
							# (wind-up) antes de bater, para esquiva/parry
							# serem legiveis. Dano/cooldown inalterados.
							var now:=Time.get_ticks_msec()
							var windup_until:=int(animal.get("windup_until_msec",0))
							if windup_until==0:
								animal["windup_until_msec"]=now+AnimalCombat.ENEMY_WINDUP_MSEC
								events.append({"type":"predator_windup","kind":kind})
							elif now>=windup_until and now-last_attack_msec>=2000:
								animal["windup_until_msec"]=0
								last_attack_msec=now
								events.append({"type":"predator_attack","kind":kind,"damage":AnimalCombat.attack_damage(kind)})
						else:
							# Adiado para depois do laço: remover durante
							# a iteração pularia o próximo animal.
							pending_kills.append({"habitat":h,"prey":prey})
							animal["health"]=100.0
							animal["hunger"]=0.0
				"graze","rest":
					if tick_rng.randf()<0.3:
						_move_animal(h,animal,pos+Vector2.from_angle(tick_rng.randf()*TAU)*0.5,day)
	for kill in pending_kills:
		var prey_animal: Dictionary=kill["prey"]
		if bool(prey_animal.get("tamed", false)):
			# Fase 12: morte de domado e permanente e visivel —
			# o mundo deixa a carcaca com loot e avisa o jogador.
			events.append({"type":"tamed_killed","kind":String(prey_animal.kind),"name":Taming.display_name(prey_animal),"position":Vector2(prey_animal.position)})
		population.remove(kill["habitat"],prey_animal,"predation")
	return events


## Move um animal com limites: dentro do mapa, em terra seca e a no
## máximo 96 m do centro do habitat. Movimento inválido é ignorado —
## o animal fica onde está em vez de atravessar água ou sumir do mapa.
func _move_animal(h: Dictionary, animal: Dictionary, target: Vector2, day: int) -> void:
	var next:=target
	next.x=clampf(next.x,4.0,1020.0)
	next.y=clampf(next.y,4.0,1020.0)
	var to_center:=next-Vector2(h.center)
	if to_center.length()>96.0:
		next=Vector2(h.center)+to_center.normalized()*96.0
	# Fase 14: fauna da gruta não sai da gruta — o covil é o
	# território dela, e o jogador só a encontra lá dentro.
	if h.get("cave_bounds") is Rect2:
		var bounds: Rect2 = h["cave_bounds"]
		next = next.clamp(bounds.position + Vector2.ONE, bounds.end - Vector2.ONE)
	if visuals.terrain!=null and visuals.terrain.depth(next.x,next.y)>.12:
		return
	animal.position=next
	animal["last_move"]=day


func daily(regions: Dictionary,routes,day: int,rain: float,temp: float,main: Dictionary,scope: Variant=null) -> void:
	if day<=last_day: return
	last_day=day
	var selected: Dictionary={}
	for h in habitats.values():
		if scope!=null and not scope.has(h.id): continue
		selected[h.id]=h
		var r: Dictionary=regions.get(h.id,{})
		var live: int=0
		var workers: int=0
		var houses: int=0
		var food: float=0
		if h.id=="vila_inicial":
			live=int(main.get("live",0))
			workers=int(main.get("workers",0))
			houses=int(main.get("houses",0))
			food=float(main.get("food",0))
		elif not r.is_empty():
			for p in r.people:
				if not p.alive: continue
				live+=1
				if p.age>=18 and p.age<65 and p.health>40: workers+=1
			houses=r.lots.size()
			food=r.food
		var rng:=RandomNumberGenerator.new()
		rng.seed=int(h.seed)+day*65537
		Habitat.grow(h,rain,temp,houses)
		population.daily(h,day,rng)
		# Fase 14: sem predacao dentro do covil (encontro fixo).
		if not bool(h.get("cave", false)):
			FoodWeb.predation(h,population,rng)
		var hunt := FoodWeb.hunt(h,population,day,food<live*2,workers) if not bool(main.get("frontier", false)) or not r.is_empty() else 0
		h.yield = Husbandry.daily(h,day,workers,rng)
		if r.get("frontier", false):
			r["raw_food"] = mini(40, int(r.get("raw_food", 0))+hunt)
			if hunt > 0:
				for hunter in r.people:
					if hunter.alive and hunter.age >= 18 and not hunter.has("wild_home"):
						hunter.task = "caçador"
						break
			for person in r.people:
				var supplies: Dictionary = person.get("wilderness", {})
				if person.alive and person.has("wild_home") and supplies.get("fire", false) and int(supplies.raw) == 0 and day%6 == person.id%6:
					var prey := prey_near(person.wild_home, 32.0, dry_hunt_route)
					supplies.raw = take_prey(prey)
		else:
			h.yield += hunt
		h.last_day=day
		h.claimed=false
		if not r.is_empty():
			r.food=mini(600,int(r.food)+int(h.yield))
			h.claimed=true
	Migration.review(selected,routes,day)
func prey_near(origin: Vector2, limit: float, reachable: Callable) -> Dictionary:
	var prey := {}
	var best := limit*limit
	for h in habitats.values():
		if origin.distance_squared_to(h.center) > pow(limit+96.0, 2):
			continue
		var reserve := {}
		for animal in h.animals:
			if not animal.domestic:
				reserve[animal.kind] = int(reserve.get(animal.kind, 0))+1
		for animal in h.animals:
			var spec: Dictionary = Species.DATA[animal.kind]
			if animal.domestic or bool(animal.get("tamed", false)) or spec.meat <= 0 or animal.age < spec.adult or animal.due >= 0:
				continue
			if int(reserve.get(animal.kind, 0)) <= maxi(3, ceili(spec.cap*.28)):
				continue
			var distance: float = origin.distance_squared_to(animal.position)
			if distance < best and reachable.call(origin, animal.position):
				best = distance
				prey = {"habitat":h, "animal":animal, "portions":spec.meat, "name":spec.label}
	return prey

func dry_hunt_route(origin: Vector2, target: Vector2) -> bool:
	for step in range(1, 9):
		var point := origin.lerp(target, step/8.0)
		if visuals.terrain.depth(point.x, point.y) > .14:
			return false
	return true

func take_prey(prey: Dictionary) -> int:
	if prey.is_empty() or not prey.animal in prey.habitat.animals:
		return 0
	population.remove(prey.habitat, prey.animal, "hunt")
	return prey.portions

func claim_home(day: int) -> int:
	var h: Dictionary=habitats.get("vila_inicial",{})
	if h.is_empty() or h.last_day!=day or h.claimed: return 0
	h.claimed=true
	return int(h.yield)
func report() -> String:
	var lines: Array[String]=[]
	for h in habitats.values():
		lines.append("%s · Pastagem %.0f/%.0f" % [h.id,h.forage,h.capacity])
		var species: Array[String]=[]
		for kind in Species.WILD: species.append("%s %d selvagens / %d domésticos" % [Species.DATA[kind].label,Species.count(h,kind,0),Species.count(h,kind,1)])
		lines.append(" · ".join(species))
		lines.append("Nascimentos %d · Mortes %d · Predação %d · Caça %d · Domesticados %d · Leite/ovos %d" % [h.births,h.deaths,h.predation,h.hunted,h.tamed,h.products])
	return "\n\n".join(lines)
func snapshot() -> Dictionary:
	return {"version":1,"last_day":last_day,"next_id":population.next_id,"habitats":habitats.duplicate(true)}
func restore(data: Dictionary) -> void:
	if data.get("version",0)!=1: return
	visuals.clear()
	last_day=int(data.last_day)
	population.next_id=int(data.next_id)
	habitats=data.habitats.duplicate(true)
	# Fase 12: campos de doma vindos do save sao saneados aqui —
	# tipo errado volta a selvagem em vez de quebrar o load.
	for h in habitats.values():
		for animal in h.animals:
			Taming.sanitize_animal(animal)
static func valid(data: Dictionary) -> bool:
	if data.get("version")!=1 or not data.get("habitats") is Dictionary or not data.get("next_id") is int or not data.get("last_day") is int: return false
	if data.habitats.size()>13: return false
	var ids: Dictionary={}
	for id in data.habitats:
		var h=data.habitats[id]
		if not h is Dictionary or h.get("id")!=id or not h.get("animals") is Array or h.animals.size()>Habitat.CAPACITY: return false
		if not h.get("sites") is Array or h.sites.is_empty() or h.sites.size()>96: return false
		if not h.get("center") is Vector2 or not h.center.is_finite(): return false
		if not is_finite(float(h.get("forage",-1))) or float(h.forage)<0 or float(h.forage)>100: return false
		for p in h.sites:
			if not p is Vector2 or not p.is_finite(): return false
		for a in h.animals:
			if not a is Dictionary or not a.get("id") is int or a.id<0 or a.id>=data.next_id or ids.has(a.id): return false
			if not Species.DATA.has(a.get("kind")) or not a.get("position") is Vector2 or not a.position.is_finite(): return false
			if not a.get("domestic") is bool or not a.get("age") is int or a.age<0: return false
			ids[a.id]=true
	return true
