extends SceneTree
const Archive=preload("res://scripts/chronicles/archive.gd")
const Genealogy=preload("res://scripts/chronicles/genealogy.gd")
const Migration=preload("res://scripts/civilization/migration.gd")
const Continent=preload("res://scripts/continent/engine.gd")
var failures:=0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		push_error("CHRONICLES TEST FAILED: "+label)
func run() -> void:
	var world=(load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	await process_frame
	var e=world.continent
	var initial: Dictionary=e.snapshot()
	var index:=Genealogy.new()
	index.rebuild(e.regions,world.society.people)
	var r: Dictionary=e.regions.values()[0]
	var uid: String=r.people[0].uid
	var child_uid: String=r.people[8].uid
	check(index.children[uid].has(child_uid),"descendant link")
	check(index.family(child_uid,"ancestors").any(func(p): return p.uid==uid),"ancestor link")
	check(index.biography(child_uid).contains("Biografia registrada"),"biography")
	var a: Dictionary=e.regions.values()[0]
	var b: Dictionary=e.regions.values()[1]
	b.lots.append(b.center+Vector2(30,30))
	check(Migration.move_family(a,b,Migration.household(a,0,200),200),"migration fixture")
	index.rebuild(e.regions,world.society.people)
	check(index.people[uid].region==b.id and index.children[uid].has(child_uid),"migrant identity and family")
	e.restore(initial)
	e.advance_day_all(1800,.45,23.0)
	var archive=e.chronicles
	check(archive.years.size()>=24,"five annual censuses and baseline")
	check(archive.query("","cultura").size()>0,"cultural events archived")
	check(archive.query("","governo").size()>0,"leaders archived")
	var saved: Dictionary=e.snapshot()
	check(Continent.valid(saved),"valid archive save")
	e.restore(saved)
	check(e.snapshot()==saved,"archive snapshot roundtrip")
	archive=e.chronicles
	var event_count: int=archive.events.size()
	e.advance_day_all(1800,.45,23.0)
	check(archive.events.size()==event_count,"idempotent archive")
	var id: String=e.regions.keys()[0]
	var state: Dictionary=archive.states[id].duplicate(true)
	state.population=0
	archive.measure(1801,id,id,state)
	check(archive.query(id,"declínio").size()==1,"abandonment recorded")
	state.population=1
	archive.measure(1802,id,id,state)
	check(archive.query(id,"retorno").size()==1,"repopulation recorded")
	# Keep events after the short source log rolls over.
	check(archive.query("","governo",0,1).size()==1,"filtered pagination")
	var isolated:=Archive.new()
	isolated.initialize({},0)
	var source: Array=[]
	for d in range(1,301):
		source.append({"day":d,"region":"test","kind":"governo","text":"Evento "+str(d)})
		if source.size()>10: source.pop_front()
		isolated.daily({},d,source,[],[])
	check(source.size()==10 and isolated.events.size()==300,"archive survives source rollover")
	check(isolated.query("test","governo",299,1)[0].day==1,"oldest event still queryable")
	check(isolated.query("test","governo",301,1).is_empty() and isolated.query("","",301,1).is_empty(),"history out-of-range page empty")
	isolated.record(301,"test","governo","Evento 301")
	check(isolated.query("test","governo",0,1)[0].day==301,"query index refreshes")
	var loaded:=Archive.new()
	loaded.restore(isolated.snapshot())
	check(loaded.query("test","governo",300,1)[0].day==1,"query index rebuilt on restore")
	world.show_world_chronicles()
	await process_frame
	check(is_instance_valid(world.continent_dialog),"historical browser opens")
	print("CHRONICLES SIMULATION: ",failures," failures; events=",event_count,"; censuses=",archive.years.size(),"; identities=",index.people.size())
	quit(0 if failures==0 else 1)
