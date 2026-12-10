extends SceneTree
const Save=preload("res://scripts/world_save.gd")
const FileSave=preload("res://scripts/save_file.gd")
const Continent=preload("res://scripts/continent/engine.gd")
const Species=preload("res://scripts/ecosystem/species.gd")
const Memory=preload("res://scripts/social_memory.gd")
const Relationships=preload("res://scripts/life/relationships.gd")
var world
var e
func _initialize() -> void:
	call_deferred("run")
func metrics(mode: String,year: int,cash: int,start: int) -> void:
	var regions: Dictionary={}
	var population:=0
	var historic:=0
	var births:=0
	var deaths:=0
	for r in e.regions.values():
		var live: int=e.population(r)
		population+=live
		historic+=r.people.size()
		births+=int(r.births)
		deaths+=int(r.deaths)
		regions[r.id]={"live":live,"births":r.births,"deaths":r.deaths,"food":r.food,"last_day":r.last_day}
	var fauna: Dictionary={}
	for h in e.ecosystem.habitats.values():
		for kind in Species.WILD: fauna[kind]=int(fauna.get(kind,0))+Species.count(h,kind)
	var snap: Dictionary=e.snapshot()
	print("AUDIT METRIC ",JSON.stringify({"mode":mode,"year":year,"pop":population,"historical":historic,"births":births,"deaths":deaths,"regions":regions,"fauna":fauna,"money_delta":e.civilization.cash(e.regions)-cash,"valid":Continent.valid(snap),"bytes":var_to_bytes(snap).size(),"events":e.chronicles.events.size(),"trades":e.civilization.trade.delivered,"migrations":e.civilization.migrations,"habitats":e.ecosystem.habitats.size(),"cycles":e.scheduler.last_cycles,"skipped":e.scheduler.last_skipped_days,"checks":e.scheduler.last_event_checks,"ms":Time.get_ticks_msec()-start,"ram_static":Performance.get_monitor(Performance.MEMORY_STATIC)}))
func run() -> void:
	world=(load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	await process_frame
	e=world.continent
	var v=world.society
	var initial: Dictionary=e.snapshot()
	var main: Dictionary={"live":13,"workers":8,"houses":6,"food":15}
	var cash: int=e.civilization.cash(e.regions)
	var start:=Time.get_ticks_msec()
	for year in [1,5,10,25,50,75,100]:
		e.advance_day_all(year*360,.45,23.0,main)
		metrics("all",year,cash,start)
	print("AUDIT MIXED_BYTES ",var_to_bytes(Save.snapshot(world)).size())
	e.restore(initial)
	e.scheduler.activation.active.clear()
	start=Time.get_ticks_msec()
	for year in [1,5,10,25,50,75,100]:
		e.advance_day(year*360,.45,23.0,main)
		metrics("sleep",year,cash,start)
	# Real wake reconciliation after 100 years; no local physical clock replay.
	var r: Dictionary=e.regions.values()[0]
	var uid: String=r.people[0].uid
	e.scheduler.activation.radius=128.0
	e.scheduler.update(Vector3(r.center.x,0,r.center.y),e,e.last_day)
	print("AUDIT WAKE ",JSON.stringify({"age":r.people[0].age,"alive":r.people[0].alive,"uid_preserved":r.people[0].uid==uid,"day":r.last_day}))
	e.advance_day(36001,.45,23.0,main)
	print("AUDIT WAKE_NEXT ",JSON.stringify({"alive":r.people[0].alive,"population":e.population(r),"valid":Continent.valid(e.snapshot())}))
	e.restore(initial)
	e.scheduler.activation.radius=128.0
	start=Time.get_ticks_msec()
	var ids: Array=e.regions.keys()
	for d in range(1,3601):
		if (d-1)%30==0:
			var region: Dictionary=e.regions[ids[floori(float(d-1)/30.0)%ids.size()]]
			e.scheduler.update(Vector3(region.center.x,0,region.center.y),e,d-1)
		e.advance_day(d,.45,23.0,main)
		if d in [360,1800,3600]: metrics("rotate",d/360,cash,start)
	e.restore(initial)
	var snapshot: Dictionary=e.snapshot()
	var first: String=e.regions.keys()[0]
	for field in ["food","health","age","alive","due","home_slot","career"]:
		var bad: Dictionary=snapshot.duplicate(true)
		if field=="food": bad.regions[first].erase(field)
		else: bad.regions[first].people[0].erase(field)
		print("AUDIT VALIDATOR ",field," missing accepted=",Continent.valid(bad))
	var bad: Dictionary=snapshot.duplicate(true)
	bad.adaptive.erase("active_steps")
	print("AUDIT VALIDATOR adaptive.active_steps missing accepted=",Continent.valid(bad))
	bad=snapshot.duplicate(true)
	bad.chronicles.states[first].erase("births")
	print("AUDIT VALIDATOR archive.births missing accepted=",Continent.valid(bad))
	bad=snapshot.duplicate(true)
	bad.ecosystem.habitats[first].animals[0].erase("health")
	print("AUDIT VALIDATOR animal.health missing accepted=",Continent.valid(bad))
	var a: Dictionary=v.people[0]
	var b: Dictionary=v.people[12]
	var key: String=v.relation_key(a.id,b.id)
	v.relations[key]=40.0
	a.life.contacts[b.id]=0
	b.life.contacts[a.id]=0
	print("AUDIT AFFINITY ",Relationships.decay_pair(a,b,v,365))
	Memory.learn(a,{"id":10000,"day":0,"kind":"ameaça","subject":a.id,"line":"Teste"},-1,0)
	for i in range(10001,10026): Memory.learn(a,{"id":i,"day":0,"kind":"ajuda","subject":b.id,"line":"Rumor"},-1,1)
	Memory.prune(a,365)
	print("AUDIT MEMORY ",JSON.stringify({"retained":a.experiences.any(func(m): return m.id==10000),"count":a.experiences.size(),"fear":Memory.attitude(a,365).x}))
	# Actual save I/O in isolated CI user://. No user's local save touched.
	var whole: Dictionary=Save.snapshot(world)
	var write1: int=FileSave.write(whole)
	var read1: Dictionary=FileSave.read_file(FileSave.PATH)
	var write2: int=FileSave.write(whole)
	var backup: Dictionary=FileSave.read_file(FileSave.PATH+".bak")
	print("AUDIT DISK ",JSON.stringify({"write1":write1,"write2":write2,"valid":Save.valid(read1),"exact":read1==whole,"backup_exact":backup==whole,"bytes":var_to_bytes(whole).size()}))
	print("AUDIT COMPLETE")
	quit(0)
