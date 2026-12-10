extends RefCounted
const Profile=preload("res://scripts/life/profile.gd")
const Chronicle=preload("res://scripts/life/chronicle.gd")
const Needs=preload("res://scripts/life/needs.gd")
const Household=preload("res://scripts/family/household.gd")
# The existing symmetric score remains authoritative. Clocks use stable
# UIDs, survive serialization, and are evaluated once per elapsed period.
static func decay_pair(a: Dictionary,b: Dictionary,village,day: int) -> float:
	var key: String=village.relation_key(a.id,b.id)
	var score: float=village.relations.get(key,0.0)
	var clocks: Dictionary=a.life.get("affinity_clocks",{})
	var uid: String=Profile.uid_of(b,b.life.region_id)
	var last_contact: int=maxi(int(a.life.contacts.get(b.id,-1)),int(b.life.contacts.get(a.id,-1)))
	var clock: Dictionary=clocks.get(uid,{"last":day if last_contact<0 else last_contact,"evaluated":day if last_contact<0 else last_contact})
	var last: int=maxi(int(clock.last),last_contact)
	var from: int=maxi(int(clock.evaluated),last+7)
	var elapsed:=maxi(0,day-from)
	var family: bool=a.partner==b.id or a.id in b.parents or b.id in a.parents
	var rate: float=.04 if family else (.06 if score<0 else .18)
	score=move_toward(score,0.0,elapsed*rate)
	clock.last=last
	clock.evaluated=maxi(int(clock.evaluated),day)
	clocks[uid]=clock
	a.life.affinity_clocks=clocks
	if village.relations.has(key): village.relations[key]=score
	return score
static func decay(village,day: int) -> void:
	for key in village.relations.keys():
		var ids: PackedStringArray=str(key).split(":")
		if ids.size()!=2: continue
		var i:=int(ids[0])
		var j:=int(ids[1])
		if i<0 or j<0 or i>=village.people.size() or j>=village.people.size(): continue
		var a: Dictionary=village.people[i]
		var b: Dictionary=village.people[j]
		if not a.alive or not b.alive: continue
		if is_zero_approx(decay_pair(a,b,village,day)):
			village.relations.erase(key)
			a.life.affinity_clocks.erase(Profile.uid_of(b,b.life.region_id))
static func encounter(a: Dictionary,b: Dictionary,village,day: int) -> void:
	if a.id==b.id or not a.alive or not b.alive or a.age<3 or b.age<3: return
	var contacts: Dictionary=a.life.contacts
	if int(contacts.get(b.id,-1))==day: return
	var first: Dictionary=a if a.id<b.id else b
	var second: Dictionary=b if a.id<b.id else a
	var old: float=decay_pair(first,second,village,day)
	# Strong dislike discourages interaction; passing near someone does not
	# manufacture friendship. Existing family duties are unaffected.
	if old<=-15.0: return
	var clocks: Dictionary=first.life.affinity_clocks
	clocks[Profile.uid_of(second,second.life.region_id)]={"last":day,"evaluated":day}
	contacts[b.id]=day
	b.life.contacts[a.id]=day
	Profile.capture_contacts(a,village.people,a.life.region_id)
	Profile.capture_contacts(b,village.people,b.life.region_id)
	var key: String=village.relation_key(a.id,b.id)
	var similarity:=1.0-absf(Profile.trait_value(a,"empathy")-Profile.trait_value(b,"empathy"))
	var gain: float=.45+similarity*.6+Profile.trait_value(a,"social")*.35
	var score:=clampf(old+gain,-100.0,100.0)
	village.relations[key]=score
	if old<35.0 and score>=35.0:
		Chronicle.record(a,day,"amizade","Tornou-se amigo de "+b.name,b.id)
		Chronicle.record(b,day,"amizade","Tornou-se amigo de "+a.name,a.id)
	if Household.encounter(a,b,village,day):
		village.events.append(a.name+" e "+b.name+" formaram uma família.")
static func prune(person: Dictionary,day: int) -> void:
	var contacts: Dictionary=person.life.contacts
	for id in contacts.keys():
		if day-int(contacts[id])>90: contacts.erase(id)
	# This is the existing recent-contact window, not a new memory mechanic.
	var global_contacts: Dictionary=person.life.get("contact_uids",{})
	for uid in global_contacts.keys():
		if day-int(global_contacts[uid])>90: global_contacts.erase(uid)
