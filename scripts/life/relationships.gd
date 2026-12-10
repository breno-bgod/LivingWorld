extends RefCounted
const Profile=preload("res://scripts/life/profile.gd")
const Chronicle=preload("res://scripts/life/chronicle.gd")
const Needs=preload("res://scripts/life/needs.gd")
const Household=preload("res://scripts/family/household.gd")
static func encounter(a: Dictionary,b: Dictionary,village,day: int) -> void:
	if a.id==b.id or not a.alive or not b.alive or a.age<3 or b.age<3: return
	var contacts: Dictionary=a.life.contacts
	if int(contacts.get(b.id,-1))==day: return
	contacts[b.id]=day
	b.life.contacts[a.id]=day
	Profile.capture_contacts(a,village.people,a.life.region_id)
	Profile.capture_contacts(b,village.people,b.life.region_id)
	var key: String=village.relation_key(a.id,b.id)
	var similarity:=1.0-absf(Profile.trait_value(a,"empathy")-Profile.trait_value(b,"empathy"))
	var old: float=village.relations.get(key,0.0)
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
