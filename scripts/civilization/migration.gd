extends RefCounted
const Chronicle=preload("res://scripts/life/chronicle.gd")
const Profile=preload("res://scripts/life/profile.gd")
const Memory=preload("res://scripts/social_memory.gd")
# An ID in a region is a storage index, not a person's identity. A departed
# record stays as historical evidence; only the destination record is alive.
static func lineage(r: Dictionary) -> void:
	for p in r.people:
		if not p.has("origin_region"): p.origin_region=r.id
		if not p.has("parent_uids"):
			p.parent_uids=[]
			for id in p.parents: p.parent_uids.append(r.people[id].uid)
		if not p.has("ancestor_depth"):
			var depths: Dictionary={}
			for uid in p.parent_uids: depths[uid]=1
			for id in p.parents:
				var parent: Dictionary=r.people[id]
				for uid in parent.get("ancestor_depth",{}):
					var depth: int=int(parent.ancestor_depth[uid])+1
					if depth<=4: depths[uid]=mini(int(depths.get(uid,4)),depth)
			# Preserve older cross-region ancestry when exact depth is unavailable.
			for uid in p.get("ancestor_uids",[]):
				if not depths.has(uid): depths[uid]=4
			p.ancestor_depth=depths
			p.ancestor_uids=depths.keys()
		if not p.has("migration_day"): p.migration_day=-1000
static func usable_homes(r: Dictionary) -> int:
	return maxi(0,r.lots.size()-r.get("damaged_lots",{}).size())
static func household(r: Dictionary,id: int,day: int) -> Array:
	if id<0 or id>=r.people.size(): return []
	var p: Dictionary=r.people[id]
	if not p.alive or p.age<18 or p.age>=65 or p.health<40 or p.due>=0 or day-int(p.get("migration_day",-1000))<180: return []
	var ids: Array=[id]
	if p.partner>=0:
		var other: Dictionary=r.people[p.partner]
		if not other.alive or other.due>=0 or other.health<40 or day-int(other.get("migration_day",-1000))<180: return []
		ids.append(other.id)
	for child in r.people:
		if not child.alive or child.age>=18: continue
		if not child.parents.any(func(parent): return parent in ids): continue
		for parent in child.parents:
			if r.people[parent].alive and not parent in ids: return []
		ids.append(child.id)
	ids.sort()
	return ids
static func move_family(source: Dictionary,target: Dictionary,ids: Array,day: int) -> bool:
	ids=ids.duplicate()
	ids.sort()
	if source.id==target.id or ids.is_empty() or target.lots.is_empty(): return false
	for i in range(1,ids.size()):
		if ids[i]==ids[i-1]: return false
	var live: int=target.people.filter(func(p): return p.alive).size()
	if live+ids.size()>96 or live+ids.size()>usable_homes(target)*5: return false
	for id in ids:
		if id<0 or id>=source.people.size() or not source.people[id].alive: return false
		var p: Dictionary=source.people[id]
		if p.due>=0 or (p.partner>=0 and not p.partner in ids): return false
	# Preserve all global links even if a parent remains in another region.
	lineage(source)
	lineage(target)
	var mapping: Dictionary={}
	for i in range(ids.size()): mapping[ids[i]]=target.people.size()+i
	var copies: Array=[]
	var slot: int=-1
	var occupancy: Dictionary={}
	for p in target.people:
		if p.alive: occupancy[p.home_slot]=int(occupancy.get(p.home_slot,0))+1
	for i in range(target.lots.size()):
		if target.get("damaged_lots",{}).has(i): continue
		if slot<0 or int(occupancy.get(i,0))<int(occupancy.get(slot,0)): slot=i
	if slot<0: return false
	for id in ids:
		var old: Dictionary=source.people[id]
		var p: Dictionary=old.duplicate(true)
		p.id=mapping[id]
		p.parents=[]
		for parent in old.parents:
			if mapping.has(parent): p.parents.append(mapping[parent])
		p.partner=mapping.get(old.partner,-1)
		p.pregnancy_partner=-1
		p.home_slot=slot
		p.candidate=-1
		p.courtship=0
		p.migration_day=day
		p.life.region_id=target.id
		Profile.capture_contacts(p,source.people,source.id)
		# Rebuild local contact indexes after all family members arrive.
		p.life.contacts={}
		Memory.remap(p,source.people,source.id,mapping)
		for event in p.life.biography:
			var other: int=event.get("other",-1)
			if not event.has("other_uid") and other>=0 and other<source.people.size(): event.other_uid=source.people[other].uid
			event.other=mapping.get(other,-1)
		p.erase("emigrated")
		p.erase("migrated_to")
		Chronicle.record(p,day,"migração","Mudou-se de "+source.name+" para "+target.name+".")
		copies.append(p)
	for id in ids:
		var old: Dictionary=source.people[id]
		Chronicle.record(old,day,"migração","Partiu para "+target.name+".")
		old.alive=false
		old.emigrated=true
		old.migrated_to=target.id
		old.money=0
		old.partner=-1
	for p in copies: target.people.append(p)
	for p in copies: p.life.contacts=Profile.local_contacts(p,target.people,target.id,day)
	source["emigration"]=int(source.get("emigration",0))+ids.size()
	target["immigration"]=int(target.get("immigration",0))+ids.size()
	return true
static func review(regions: Dictionary,routes,day: int,diplomacy=null) -> bool:
	if day%30!=0: return false
	for source in regions.values():
		var live: int=source.people.filter(func(p): return p.alive).size()
		if live<10: continue
		var pressure: bool=source.food<live*2 or live>usable_homes(source)*4
		if not pressure: continue
		for target in regions.values():
			if source.id==target.id or routes.get_route(source.id,target.id).is_empty(): continue
			if diplomacy!=null and not diplomacy.allowed(source.id,target.id,day): continue
			var other_live: int=target.people.filter(func(p): return p.alive).size()
			if target.food<maxi(12,other_live*3) or other_live>=usable_homes(target)*4: continue
			for p in source.people:
				if not p.alive or Profile.trait_value(p,"ambition")<.55: continue
				var ids:=household(source,p.id,day)
				if ids.is_empty() or live-ids.size()<8 or other_live+ids.size()>usable_homes(target)*4: continue
				if move_family(source,target,ids,day): return true
	return false
