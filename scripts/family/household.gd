extends RefCounted
const Chronicle=preload("res://scripts/life/chronicle.gd")
const Profile=preload("res://scripts/life/profile.gd")
static func ensure(p: Dictionary) -> void:
	if not p.life.has("household"): p.life.household={"courtship":{},"union_day":-1,"last_courtship":-1}
static func consent(p: Dictionary,other: Dictionary,village) -> bool:
	if not p.alive or p.age<18 or p.partner>=0 or p.get("with_player",false) or p.has("lease"): return false
	if p.health<35.0 or p.happiness<25.0 or p.life.stress>75.0: return false
	var score: float=village.relations.get(village.relation_key(p.id,other.id),0.0)
	return score>=55.0+Profile.trait_value(p,"ambition")*5.0-Profile.trait_value(p,"empathy")*5.0
static func encounter(a: Dictionary,b: Dictionary,village,day: int) -> bool:
	ensure(a)
	ensure(b)
	if a.sex==b.sex or not consent(a,b,village) or not consent(b,a,village) or village.kin(a.id,b.id): return false
	var ca: Dictionary=a.life.household.courtship
	var cb: Dictionary=b.life.household.courtship
	var count: int=mini(int(ca.get(b.id,0)),int(cb.get(a.id,0)))+1
	ca[b.id]=count
	cb[a.id]=count
	if count==1:
		Chronicle.record(a,day,"namoro","Começou a conhecer "+b.name,b.id)
		Chronicle.record(b,day,"namoro","Começou a conhecer "+a.name,a.id)
	if count<3: return false
	village.pair(a.id,b.id)
	a.life.household.union_day=day
	b.life.household.union_day=day
	ca.clear()
	cb.clear()
	# The existing property and rental system remains authoritative.
	# Share one home only if both are free of leases and a dry home exists.
	if village.economy.dry(a.home): b.home=a.home
	elif village.economy.dry(b.home): a.home=b.home
	return true
static func consider_pregnancy(p: Dictionary,village,day: int) -> void:
	if p.sex!=1 or p.age<18 or p.age>=46 or p.partner<0 or p.due>=0 or day-p.last_birth<=540: return
	var partner: Dictionary=village.people[p.partner]
	if not partner.alive or partner.age<18 or partner.health<45.0 or p.health<45.0 or p.hunger>45.0 or partner.hunger>45.0: return
	if p.life.stress>65.0 or partner.life.stress>65.0 or not village.economy.dry(p.home): return
	var chance: float=.002+Profile.trait_value(p,"empathy")*.002+Profile.trait_value(partner,"empathy")*.001
	if village.rng.randf()<chance:
		p.due=day+270
		p.pregnancy_partner=p.partner
		Chronicle.record(p,day,"gestação","Iniciou uma gestação.")
