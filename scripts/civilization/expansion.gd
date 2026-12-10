extends RefCounted
const Migration=preload("res://scripts/civilization/migration.gd")
const MAX_LOTS:=12
const MAX_REGIONS:=8
var history: Array=[]
func record(day: int,kind: String,id: String,message: String) -> void:
	history.append({"day":day,"kind":kind,"region":id,"text":message})
	if history.size()>200: history.pop_front()
func repair(r: Dictionary,terrain,day: int) -> bool:
	var damaged: Dictionary=r.get("damaged_lots",{})
	if damaged.is_empty() or r.wood<8 or r.stone<4: return false
	# Reuse the existing construction costs; one repaired lot per review.
	var ids: Array=damaged.keys()
	ids.sort()
	for slot in ids:
		var point: Vector2=r.lots[slot]
		if terrain.depth(point.x,point.y)>.08: continue
		r.wood-=8
		r.stone-=4
		damaged.erase(slot)
		record(day,"construção",r.id,"Restaurou uma residência danificada com 8 madeira e 4 pedra.")
		return true
	return false
func build(r: Dictionary,geography,terrain,district,day: int) -> bool:
	if r.lots.size()>=MAX_LOTS or r.wood<8 or r.stone<4: return false
	var live: int=r.people.filter(func(p): return p.alive).size()
	if live<=Migration.usable_homes(r)*4: return false
	var plots: Array=geography.choose_plots(terrain,r.center,district,1,r.lots)
	if plots.is_empty(): return false
	r.wood-=8
	r.stone-=4
	r.lots.append(plots[0])
	var load: Dictionary={}
	for p in r.people:
		if p.alive: load[p.home_slot]=int(load.get(p.home_slot,0))+1
	var slot:=0
	for i in range(r.lots.size()-1):
		if int(load.get(i,0))>int(load.get(slot,0)): slot=i
	for p in r.people:
		if not p.alive or p.age<18 or p.home_slot!=slot: continue
		var ids:=Migration.household(r,p.id,day)
		if ids.is_empty() or ids.size()>5: continue
		for id in ids: r.people[id].home_slot=r.lots.size()-1
		break
	record(day,"construção",r.id,"Construiu uma nova residência com madeira e pedra do estoque.")
	return true
func found(regions: Dictionary,source: Dictionary,geography,terrain,district,routes,home: Vector2,day: int) -> bool:
	if regions.size()>=MAX_REGIONS: return false
	var live: int=source.people.filter(func(p): return p.alive).size()
	if live<30 or source.food<live*4+40 or source.water<50 or source.wood<20 or source.stone<12 or source.goods<4 or source.treasury<50: return false
	var families: Array=[]
	var selected: Array=[]
	for p in source.people:
		if not p.alive or p.age<18 or p.age>=65 or p.career not in ["agricultor","coletor"]: continue
		var ids:=Migration.household(source,p.id,day)
		if ids.is_empty() or ids.any(func(id): return id in selected): continue
		families.append(ids)
		selected.append_array(ids)
		if families.size()>=2: break
	if families.size()<2 or selected.size()<4 or selected.size()>10: return false
	var q:=Vector2.ZERO
	var lots: Array=[]
	for ring in [80.0,112.0,144.0]:
		for i in range(16):
			var at: Vector2=source.center+Vector2.from_angle(float(i)*TAU/16.0)*ring
			if at.distance_to(home)<130.0 or not geography.dry_plot(terrain,at,5.0,3.5) or not geography.tree_clear(at,2.0): continue
			if regions.values().any(func(r): return at.distance_to(r.center)<78.0): continue
			var existing: Array=[]
			for region in regions.values(): existing.append_array(region.lots)
			var candidates: Array=geography.choose_plots(terrain,at,district,4,existing)
			if candidates.size()<3 or routes.between(source.center,at).is_empty(): continue
			q=at
			lots=candidates
			break
		if not lots.is_empty(): break
	if lots.is_empty(): return false
	var id: String=source.id+"_col_"+str(day)
	var r: Dictionary={"id":id,"name":"Nova "+str(source.name),"people_name":source.people_name,"specialty":source.specialty,"color":source.color,"center":q,"lots":lots,"jobs":source.jobs.duplicate(),"names":source.names.duplicate(),"seed":int(source.seed)+day*19,"people":[],"food":40,"water":40,"wood":12,"stone":8,"goods":4,"treasury":30,"food_price":source.food_price,"births":0,"deaths":0,"last_production":0,"last_day":day,"polity":source.get("polity",source.id),"founded":day}
	# Prevalidated disjoint households; one transaction preserves their money.
	if not Migration.move_family(source,r,selected,day): return false
	source.food-=40
	source.water-=40
	source.wood-=12
	source.stone-=8
	source.goods-=4
	source.treasury-=30
	regions[id]=r
	record(day,"fundação",id,"Famílias de "+source.name+" fundaram "+r.name+".")
	return true
