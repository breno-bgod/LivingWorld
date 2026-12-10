extends SceneTree
const Save=preload("res://scripts/world_save.gd")
const Relationships=preload("res://scripts/life/relationships.gd")
const Needs=preload("res://scripts/life/needs.gd")
var failures:=0
func _initialize() -> void:
	call_deferred("run")
func check(value: bool,label: String) -> void:
	if not value:
		failures+=1
		push_error("LIFE TEST FAILED: "+label)
func run() -> void:
	var world=(load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	await process_frame
	var village=world.society
	check(village.people.size()==13,"founders")
	for p in village.people: check(p.has("life"),"registered resident")
	var a: Dictionary=village.people[0]
	var b: Dictionary=village.people[1]
	a.life.contacts.clear()
	b.life.contacts.clear()
	var key: String=village.relation_key(a.id,b.id)
	village.relations[key]=0.0
	Relationships.encounter(a,b,village,world.day)
	var affinity: float=village.relations[key]
	Relationships.encounter(a,b,village,world.day)
	check(affinity>0.0 and village.relations[key]==affinity,"one encounter per pair per day")
	for p in village.people: p.decision_wait=0.0
	village.life.tick(village,2.1)
	village.life.decide_batch(village,12.0,world.player.position,0.0,-1)
	check(village.life.last_decisions<=village.life.decision_budget,"bounded decision budget")
	var mother: Dictionary=village.people[5]
	mother.due=world.day+1
	mother.pregnancy_partner=4
	var parent: Dictionary=village.people[4]
	parent.health=0.0
	world.advance_day()
	check(not parent.alive,"death processed")
	check(village.people.size()==14,"birth processed")
	var child: Dictionary=village.people[-1]
	check(child.parents.has(4) and child.parents.has(5),"parent identity preserved after bereavement")
	check(child.home==mother.home,"child inherits household")
	check(child.life.biography.any(func(e): return e.kind=="nascimento"),"birth biography")
	check(mother.life.biography.any(func(e): return e.kind=="filho"),"parent biography")
	check(parent.life.biography.any(func(e): return e.kind=="morte"),"death biography")
	var previous_social: float=a.life.social
	Needs.daily(a,village,world.day)
	check(a.life.social==previous_social,"daily needs idempotent")
	for i in range(8):
		world.advance_day()
	check(a.life.last_daily==world.day,"daily cycle")
	check(a.life.last_review>=world.day-7,"career and goals review")
	var snapshot: Dictionary=Save.snapshot(world)
	check(Save.valid(snapshot),"compatible complete save")
	var decoded: Dictionary=bytes_to_var(var_to_bytes(snapshot))
	check(decoded.people[0].life==a.life,"life persisted")
	print("LIFE SIMULATION: ",failures," failures; ",world.day," days; ",village.people.size()," historical residents")
	quit(0 if failures==0 else 1)
