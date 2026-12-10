extends Node3D
const Species=preload("res://scripts/ecosystem/species.gd")
const Habitat=preload("res://scripts/ecosystem/habitat.gd")
const Population=preload("res://scripts/ecosystem/population.gd")
const FoodWeb=preload("res://scripts/ecosystem/food_web.gd")
const Husbandry=preload("res://scripts/ecosystem/husbandry.gd")
const Migration=preload("res://scripts/ecosystem/migration.gd")
const Visuals=preload("res://scripts/ecosystem/visuals.gd")
var population:=Population.new()
var visuals:=Visuals.new()
var habitats: Dictionary={}
var last_day:=0
func setup(terrain,regions: Dictionary,home: Vector2,seed_value: int,day: int) -> void:
	add_child(visuals)
	visuals.terrain=terrain
	habitats["vila_inicial"]=Habitat.create("vila_inicial",home,terrain,seed_value+83)
	for r in regions.values():
		habitats[r.id]=Habitat.create(r.id,r.center,terrain,int(r.seed)+83)
	for h in habitats.values():
		population.seed(h,day)
		h.last_day=day
	last_day=day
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
		FoodWeb.predation(h,population,rng)
		h.yield=Husbandry.daily(h,day,workers,rng)+FoodWeb.hunt(h,population,day,food<live*2,workers)
		h.last_day=day
		h.claimed=false
		if not r.is_empty():
			r.food=mini(600,int(r.food)+int(h.yield))
			h.claimed=true
	Migration.review(selected,routes,day)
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
static func valid(data: Dictionary) -> bool:
	if data.get("version")!=1 or not data.get("habitats") is Dictionary or not data.get("next_id") is int or not data.get("last_day") is int: return false
	if data.habitats.size()>9: return false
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
