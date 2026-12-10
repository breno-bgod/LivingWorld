extends SceneTree
const Migration=preload("res://scripts/civilization/migration.gd")
const Continent=preload("res://scripts/continent/engine.gd")
const Routes=preload("res://scripts/civilization/routes.gd")
const Residents=preload("res://scripts/continent/residents.gd")
var failures:=0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		push_error("CIVILIZATION TEST FAILED: "+label)
func run() -> void:
	var world=(load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	await process_frame
	var e=world.continent
	var c=e.civilization
	var initial: Dictionary=e.snapshot()
	check(c.routes.links.size()>0,"navigable routes")
	if not c.routes.links.is_empty():
		var route: Dictionary=c.routes.links.values()[0]
		var a: Dictionary=e.regions[route.a]
		var b: Dictionary=e.regions[route.b]
		a.food=250
		b.food=10
		b.treasury=500
		var cash: int=c.cash(e.regions)
		var food: int=a.food+b.food
		check(c.trade.send(e.regions,c.routes,a.id,b.id,"food",10,1),"dispatch caravan")
		check(a.food+b.food==food-10 and c.trade.shipments.size()==1,"cargo in transit")
		check(c.cash(e.regions)==cash,"escrow conservation")
		var shipment: Dictionary=c.trade.shipments[0]
		c.trade.settle(e.regions,int(shipment.arrive)-1)
		check(c.trade.shipments.size()==1,"not delivered early")
		c.trade.settle(e.regions,int(shipment.arrive))
		check(c.trade.shipments.is_empty() and a.food+b.food==food,"delivery conserves stock")
		check(c.cash(e.regions)==cash,"delivery conserves coins")
		# Move the original parents and children; no new identity or death.
		var family: Array=Migration.household(a,0,200)
		check(family.size()==4,"whole household")
		var uid: String=a.people[0].uid
		var child_uid: String=a.people[8].uid
		var friend_uid: String=a.people[12].uid
		a.people[0].life.contacts={1:190,12:190}
		a.people[0].experiences=[{"id":77,"day":190,"kind":"ameaça","subject":0,"source":12,"hops":0,"impact":-16,"line":"Ameaça lembrada","certainty":1.0}]
		var origin_count: int=e.population(a)
		var dest_count: int=e.population(b)
		# Give the destination actual capacity without inventing people.
		b.lots.append(b.center+Vector2(30,30))
		check(Migration.move_family(a,b,family,200),"family migration")
		check(e.population(a)==origin_count-4 and e.population(b)==dest_count+4,"population conservation")
		check(c.cash(e.regions)==cash,"migration conserves wealth")
		var moved: Dictionary=b.people.filter(func(p): return p.alive and p.uid==uid)[0]
		var child: Dictionary=b.people.filter(func(p): return p.alive and p.uid==child_uid)[0]
		check(child.parents.has(moved.id) and child.parent_uids.has(uid),"genealogy after migration")
		check(moved.life.region_id==b.id and moved.origin_region==a.id,"origin and destination")
		check(moved.life.contact_uids.has(friend_uid) and moved.life.contacts.has(moved.partner),"migration preserves global and remapped contacts")
		check(not moved.life.contacts.has(12),"no stale local index")
		var memory: Dictionary=moved.experiences[0]
		check(memory.subject_uid==uid and memory.subject==moved.id and memory.source_uid==friend_uid and memory.source==-1 and memory.importance==2,"memory identity remapped on migration")
		check(Continent.valid(e.snapshot()),"valid migrant save")
	e.restore(initial)
	# Favorable but controlled population and stock: prove real construction
	# and founding, separately from the natural five-year experiment.
	var built:=false
	var founded:=false
	var rng:=RandomNumberGenerator.new()
	rng.seed=50
	for source in e.regions.values():
		while e.population(source)<32:
			Residents.create(source,24.0,source.people.size()%2,"agricultor",[],rng,0)
		source.food=400
		source.water=200
		source.wood=100
		source.stone=100
		source.goods=40
		source.treasury=200
		if not built:
			var lots: int=source.lots.size()
			var wood: int=source.wood
			var stone: int=source.stone
			if c.expansion.build(source,e.geography,e.terrain,c.district,180):
				built=true
				check(source.lots.size()==lots+1 and source.wood==wood-8 and source.stone==stone-4,"house uses actual materials")
				var at:=Vector3(source.center.x,0,source.center.y)
				e.tick(at,1.0,false,12.0,.8)
				check(e.visuals.active[source.id].houses.size()==source.lots.size(),"expanded house rendered")
				e.visuals.clear()
		var total: int=e.total_population()
		var coins: int=c.cash(e.regions)
		var old_count: int=e.regions.size()
		if c.expansion.found(e.regions,source,e.geography,e.terrain,c.district,c.routes,e.home,180):
			founded=true
			check(e.regions.size()==old_count+1 and e.total_population()==total,"colony transfers population")
			check(c.cash(e.regions)==coins,"colony transfers wealth")
			var colony: Dictionary=e.regions[ source.id+"_col_180" ]
			check(colony.people_name==source.people_name and colony.food==40 and colony.lots.size()>=3,"colony inherited culture and received supplies")
			check(Continent.valid(e.snapshot()),"colony save")
			break
	check(built,"construction succeeds in favorable terrain")
	check(founded,"founding succeeds in favorable terrain")
	print("CONTROLLED EXPANSION: constructed=",built,"; founded=",founded)
	e.restore(initial)
	var before: int=c.cash(e.regions)
	e.advance_day_all(1800,.45,23.0)
	check(c.cash(e.regions)==before,"five-year conservation")
	check(Continent.valid(e.snapshot()),"five-year valid state")
	check(e.visuals.active.is_empty(),"no remote physical nodes")
	var state: Dictionary=e.snapshot()
	e.restore(state)
	check(e.snapshot()==state,"civilization roundtrip")
	print("CIVILIZATION SIMULATION: ",failures," failures; routes=",c.routes.links.size(),"; deliveries=",c.trade.delivered,"; migrations=",c.migrations,"; settlements=",e.regions.size(),"; population=",e.total_population())
	quit(0 if failures==0 else 1)
