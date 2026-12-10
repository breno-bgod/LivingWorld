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
	var Memory=preload("res://scripts/social_memory.gd")
	var Hibernation=preload("res://scripts/adaptive/hibernation.gd")
	check(village.people.size()==13,"founders")
	for p in village.people:
		check(p.has("life"),"registered resident")
		check(p.uid=="vila_inicial:"+str(p.id),"persistent home UID")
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
	# Isolated fixture does not advance the actual world clock.
	var memory_person: Dictionary={"id":0,"uid":"fixture:0","alive":true,"age":30.0,"partner":-1,"parents":[],"personality":.5,"life":{"region_id":"fixture","contacts":{}}}
	check(Memory.learn(memory_person,{"id":0,"day":1,"kind":"ameaça","subject":0,"line":"Ameaça direta"},-1,0),"direct threat learned")
	for i in range(1,26):
		Memory.learn(memory_person,{"id":i,"day":1,"kind":"ajuda","subject":1,"line":"Rumor comum"},-1,1)
	check(memory_person.experiences.any(func(e): return e.id==0),"important memory survives ordinary overflow")
	check(memory_person.experiences.size()<=19,"ordinary working set bounded")
	Memory.remember_flood(memory_person,1,Vector3.ZERO)
	Memory.prune(memory_person,366)
	check(memory_person.experiences.size()==2 and Memory.attitude(memory_person,366).x>=5.0 and Memory.attitude(memory_person,366).y==0.0,"ordinary forgotten, lasting threat still affects behavior")
	check(memory_person.player_trust<0,"trust follows enduring experience after long absence")
	var single: Dictionary={"id":3,"uid":"fixture:3","alive":true,"age":30.0,"partner":-1,"parents":[],"personality":.5,"life":{"region_id":"fixture","contacts":{}}}
	Memory.learn(single,{"id":99,"day":1,"kind":"ajuda","subject":3,"line":"Ajuda direta"},-1,0)
	Memory.prune(single,100)
	check(single.player_trust==0 and single.experiences.is_empty(),"single memory and trust expire")
	Memory.learn(single,{"id":100,"day":100,"kind":"ameaça","subject":3,"subject_uid":"other:3","line":"Outro sujeito"},-1,0)
	check(single.experiences[0].importance==1,"global subject overrides local index")
	var duplicate: Dictionary=memory_person.duplicate(true)
	Hibernation.residents([memory_person],360,726)
	check(memory_person.age>duplicate.age and memory_person.experiences==duplicate.experiences,"sleep preserves enduring memory")
	var nonfamily: Dictionary=village.people[12]
	var other_key: String=village.relation_key(a.id,nonfamily.id)
	village.relations[other_key]=40.0
	a.life.contacts[nonfamily.id]=world.day
	nonfamily.life.contacts[a.id]=world.day
	Relationships.decay_pair(a,nonfamily,village,world.day+365)
	check(is_zero_approx(float(village.relations[other_key])),"affinity decays after one year")
	Relationships.decay_pair(a,nonfamily,village,world.day+365)
	check(is_zero_approx(float(village.relations[other_key])),"decay idempotent")
	village.relations.erase(other_key)
	a.life.affinity_clocks.erase(nonfamily.uid)
	a.life.contacts.erase(nonfamily.id)
	nonfamily.life.contacts.erase(a.id)
	print("MEMORY TEST: 25 ordinary experiences; lasting threat and flood retained; affinity 40 to 0 after 365 days")
	for p in village.people: p.decision_wait=0.0
	village.life.tick(village,2.1)
	village.life.decide_batch(village,12.0,world.player.position,0.0,-1)
	check(village.life.last_decisions<=village.life.decision_budget,"bounded decision budget")
	# Same individual task executor, two rates. Test the actual scheduler,
	# independent of the render camera and without inventing stock or wages.
	var far:=Vector3(2,0,2)
	var phase: float=a.actor.action_phase
	var old_task: String=a.task
	var old_wait: float=a.decision_wait
	a.task="rest"
	a.decision_wait=100.0
	a.actor.position=a.home
	a.energy=20.0
	var energy: float=a.energy
	var virtual_steps:=0
	for i in range(20):
		village.simulate(.05,22.0,far,0.0,30.0)
		virtual_steps+=village.life.last_virtual_steps
		check(village.life.last_virtual_steps<=8 and village.life.last_physical_steps==0,"virtual budget")
	check(a.actor.action_phase==phase,"remote visual animation suspended")
	check(a.energy>energy,"remote task still executes")
	check(virtual_steps<20*village.people.size(),"reduced task calls")
	var saved_position: Vector3=a.actor.position
	var id: int=a.id
	village.simulate(.05,22.0,a.actor.position,0.0,30.0)
	check(village.life.last_physical_steps>0 and a.id==id,"physical resume same identity")
	check(a.actor.position.distance_to(saved_position)<1.0,"no transition teleport")
	a.task=old_task
	a.decision_wait=old_wait
	print("VIRTUAL NPC TEST: 20 ticks; remote task calls=",virtual_steps,"; animation suspended")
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
	check(child.life.childhood.guardian==mother.id,"living parent guardian")
	check(village.family.tree.children[4].has(child.id),"genealogy keeps deceased parent")
	check(village.kin(child.id,10),"siblings recognized")
	var care=preload("res://scripts/family/childhood.gd")
	check(care.care(mother,child,world.day),"guardian care action")
	check(not care.care(mother,child,world.day),"care once per day")
	var pupil: Dictionary=village.people[11]
	var mentor_id: int=pupil.life.schooling.mentor
	check(mentor_id>=0,"mentor assigned")
	if mentor_id>=0:
		var education=preload("res://scripts/family/education.gd")
		check(education.lesson(pupil,village.people[mentor_id],world.day),"apprenticeship lesson")
		check(not education.lesson(pupil,village.people[mentor_id],world.day),"lesson once per day")
		check(pupil.life.schooling.apprenticeship>=1,"trade learned")
	check(mother.life.biography.any(func(e): return e.kind=="filho"),"parent biography")
	check(parent.life.biography.any(func(e): return e.kind=="morte"),"death biography")
	var previous_social: float=a.life.social
	Needs.daily(a,village,world.day)
	check(a.life.social==previous_social,"daily needs idempotent")
	for i in range(8):
		world.advance_day()
	check(a.life.last_daily==world.day,"daily cycle")
	check(a.life.last_review>=world.day-7,"career and goals review")
	Memory.remember_flood(a,world.day,a.home)
	var snapshot: Dictionary=Save.snapshot(world)
	check(Save.valid(snapshot),"compatible complete save")
	var decoded: Dictionary=bytes_to_var(var_to_bytes(snapshot))
	check(decoded.people[0].life==a.life and decoded.people[0].uid==a.uid,"life and UID persisted")
	var collision: Dictionary=decoded.duplicate(true)
	collision.people[1].uid=collision.people[0].uid
	check(not Save.valid(collision),"duplicate home identity rejected")
	check(decoded.people[-1].life.childhood==child.life.childhood,"guardianship persisted")
	check(decoded.people[11].life.schooling==pupil.life.schooling,"education persisted")
	# Courtship requires several separate encounters, not a single affinity threshold.
	a.partner=-1
	b.partner=-1
	a.happiness=80.0
	b.happiness=80.0
	a.health=100.0
	b.health=100.0
	a.life.stress=0.0
	b.life.stress=0.0
	a.life.household.courtship.clear()
	b.life.household.courtship.clear()
	village.relations[key]=100.0
	for offset in range(1,4):
		Relationships.encounter(a,b,village,world.day+offset)
		if offset<3: check(a.partner<0,"no instant marriage")
	check(a.partner==b.id and b.partner==a.id,"mutual courtship")
	var sibling: Dictionary=village.people[10]
	check(care.play(pupil,sibling,world.day),"child play action")
	check(not care.play(pupil,sibling,world.day),"play once per day")
	# Exercise actual saved-scene reconstruction, not just dictionary serialization.
	var restored_guardian: int=child.life.childhood.guardian
	var historical_count: int=village.people.size()
	var original_day: int=world.day
	var saved: Dictionary=bytes_to_var(var_to_bytes(Save.snapshot(world)))
	world.free()
	Save.pending={"data":saved,"backup":false}
	var resumed=(load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(resumed)
	resumed.set_physics_process(false)
	await process_frame
	var restored_village=resumed.society
	check(restored_village.people.size()==historical_count,"actual save resident count")
	var restored_child: Dictionary=restored_village.people[-1]
	check(restored_child.life.childhood.guardian==restored_guardian,"actual save guardian")
	check(restored_village.family.tree.children[4].has(restored_child.id),"rebuilt genealogy after load")
	check(restored_village.people[0].partner==1 and restored_village.people[0].uid=="vila_inicial:0","restored union and identity")
	check(restored_village.people[0].experiences==saved.people[0].experiences,"enduring memory survives real save reload")
	check(restored_village.commerce.snapshot()==saved.commerce,"commerce snapshot restored")
	check(resumed.continent.snapshot()==saved.continent,"continent persisted in real reload")
	var registry=preload("res://scripts/entities/registry.gd").new()
	var old_record: Dictionary={"id":0,"uid":"home:0","alive":true}
	var other_record: Dictionary={"id":0,"uid":"region:0","alive":true,"race_id":"elf_fixture"}
	var emigrated: Dictionary={"id":1,"uid":"region:0","alive":false,"emigrated":true}
	var animal: Dictionary={"id":0,"kind":"wolf"}
	var tree: Dictionary={"id":0,"state":"alive"}
	registry.rebuild([old_record],{"r":{"id":"r","people":[emigrated,other_record]}},{"r":{"id":"r","animals":[animal]}},[tree])
	check(registry.entries.size()==4 and registry.collisions.is_empty(),"registry namespaces and migration history")
	check(old_record.race_id=="human" and other_record.race_id=="elf_fixture","race defaults without overwrite")
	check(registry.lookup("npc","region:0").region=="r","registry resolves destination")
	animal["health"]=42
	check(registry.lookup("animal","0").record.health==42,"registry shares authoritative state")
	check(not registry.register("tree","0","",tree) and registry.collisions.size()==1,"duplicate identity rejected")
	registry.rebuild([old_record],{}, {},[tree])
	check(registry.lookup("animal","0").is_empty() and registry.collisions.is_empty(),"registry removes stale references")
	check(not registry.valid_race({"race_id":""}),"empty race rejected")
	check(resumed.entity_registry.lookup("npc","vila_inicial:0").record.uid=="vila_inicial:0","registry rebuilt on actual load")
	print("LIFE SIMULATION: ",failures," failures; ",original_day," days; ",historical_count," historical residents")
	quit(0 if failures==0 else 1)
