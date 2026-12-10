extends SceneTree
const Save=preload("res://scripts/world_save.gd")
const Continent=preload("res://scripts/continent/engine.gd")
const Relationships=preload("res://scripts/life/relationships.gd")
const Memory=preload("res://scripts/social_memory.gd")
const Species=preload("res://scripts/ecosystem/species.gd")
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var world=(load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	await process_frame
	var e=world.continent
	var v=world.society
	var cash: int=e.civilization.cash(e.regions)
	var origin: Dictionary=e.snapshot()
	var a: Dictionary=v.people[0]
	var b: Dictionary=v.people[1]
	var key: String=v.relation_key(a.id,b.id)
	v.relations[key]=40.0
	a.life.contacts[b.id]=0
	Relationships.prune(a,365)
	print("AUDIT AFFINITY: ",v.relations[key],"; contact retained=",a.life.contacts.has(b.id))
	var memories: Array=[]
	for i in range(19):
		Memory.store(a,memories,{"id":i,"impact":-100 if i==0 else 1,"kind":"ameaça" if i==0 else "ajuda"})
	print("AUDIT MEMORY: important retained=",memories.any(func(m): return m.id==0),"; count=",memories.size())
	var start:=Time.get_ticks_msec()
	for year in [1,5,10,25,50,75,100]:
		e.advance_day(year*360,.45,23.0,{"live":13,"workers":8,"houses":6,"food":15})
		var rows: Dictionary={}
		var population:=0
		var historic:=0
		for r in e.regions.values():
			var live: int=e.population(r)
			population+=live
			historic+=r.people.size()
			rows[r.id]={"live":live,"historical":r.people.size(),"births":r.births,"deaths":r.deaths,"food":r.food}
		var fauna: Dictionary={}
		for h in e.ecosystem.habitats.values():
			for kind in Species.WILD: fauna[kind]=int(fauna.get(kind,0))+Species.count(h,kind)
		var snapshot: Dictionary=e.snapshot()
		print("AUDIT YEAR ",year,": ",JSON.stringify({"population":population,"historical":historic,"regions":rows,"fauna":fauna,"money_delta":e.civilization.cash(e.regions)-cash,"valid":Continent.valid(snapshot),"bytes":var_to_bytes(snapshot).size(),"events":e.chronicles.events.size(),"trades":e.civilization.trade.delivered,"migrations":e.civilization.migrations,"elapsed_ms":Time.get_ticks_msec()-start}))
	var full: Dictionary=Save.snapshot(world)
	print("AUDIT FULL BYTES: ",var_to_bytes(full).size(),"; max=16777216")
	e.restore(origin)
	var broken: Dictionary=e.snapshot()
	var first: String=broken.regions.keys()[0]
	broken.regions[first].erase("food")
	print("AUDIT VALIDATOR: missing food accepted=",Continent.valid(broken))
	print("AUDIT COMPLETE")
	quit(0)
