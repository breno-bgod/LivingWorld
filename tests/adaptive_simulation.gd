extends SceneTree
const Continent=preload("res://scripts/continent/engine.gd")
const Save=preload("res://scripts/world_save.gd")
var failures:=0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		push_error("ADAPTIVE TEST FAILED: "+label)
func run() -> void:
	var world=(load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	await process_frame
	var e=world.continent
	var baseline: Dictionary=e.snapshot()
	var s=e.scheduler
	s.activation.radius=128.0
	var ids: Array=e.regions.keys()
	check(ids.size()>=2,"regions available")
	if ids.size()<2: quit(1); return
	var a: Dictionary=e.regions[ids[0]]
	var b: Dictionary=e.regions[ids[1]]
	# A region farther than the active radius is a sleeping record.
	for r in e.regions.values():
		if r.center.distance_to(a.center)>192.0: b=r; break
	world.player.position=Vector3(a.center.x,0,a.center.y)
	world.refresh_simulation_activity()
	check(s.activation.active.has(a.id) and not s.activation.active.has(b.id),"active versus sleeping")
	var old_people: Array=b.people.duplicate(true)
	var old_animals: Array=e.ecosystem.habitats[b.id].animals.duplicate(true)
	var old_gov: Dictionary=b.government.duplicate(true)
	var start_day: int=e.last_day
	e.advance_day(start_day+30,.45,23.0)
	check(a.last_day==start_day+30 and b.last_day==start_day,"regional clocks")
	check(b.people==old_people and e.ecosystem.habitats[b.id].animals==old_animals and b.government==old_gov,"dormant routines untouched")
	check(s.last_dormant_steps>0,"activity diagnostics")
	var old_age: float=b.people[0].age
	var old_uid: String=b.people[0].uid
	var old_money: int=b.people[0].money
	var old_food: int=b.food
	# Due event goes through the actual scheduler and archives real changes.
	s.events.queue=[{"id":s.events.next_id,"region":b.id,"day":start_day+31}]
	s.events.next_id+=1
	e.advance_day(start_day+31,.9,23.0)
	check(b.food<old_food and b.get("damaged_lots",{}).size()>0,"major event changes persistent resources and buildings")
	check(e.chronicles.query(b.id,"enchente").size()==1,"scheduled event archived")
	check(b.people==old_people,"strategic event does not run sleeping routines")
	var news: Dictionary=s.events.news[-1]
	check(news.route_closed_until>start_day+31 and e.civilization.routes.closed_regions.has(b.id),"flood closes access")
	check(e.chronicles.query(b.id,"enchente")[0].details==news,"historical numerical consequences")
	check(s.summaries[b.id].food==b.food and s.summaries[b.id].damaged_homes==b.damaged_lots.size(),"dormant summary refreshed")
	var before_repeat: Dictionary=b.duplicate(true)
	check(s.events.resolve(b,e.ecosystem.habitats[b.id],"enchente",start_day+31,2).is_empty() and b==before_repeat,"same day disaster cannot apply twice")
	var snap: Dictionary=e.snapshot()
	check(Continent.valid(snap),"valid adaptive save")
	var malformed: Dictionary=snap.duplicate(true)
	malformed.regions[b.id].erase("food")
	check(not Continent.valid(malformed),"missing essential stock rejected")
	e.restore(snap)
	check(e.snapshot()==snap,"adaptive roundtrip")
	b=e.regions[b.id]
	world.day=start_day+31
	world.player.position=Vector3(b.center.x,0,b.center.y)
	world.refresh_simulation_activity()
	check(b.last_day==world.day and is_equal_approx(b.people[0].age,old_age+31.0/360.0),"bounded wake age reconciliation")
	check(b.people[0].uid==old_uid and b.people[0].money==old_money,"wake preserves identity and money")
	check(e.ecosystem.habitats[b.id].animals[0].age==old_animals[0].age+31,"animal age reconciled")
	var age: float=b.people[0].age
	world.refresh_simulation_activity()
	check(b.people[0].age==age,"wake idempotent")
	e.tick(world.player.position,1.0,false,12.0,.8)
	check(e.visuals.active.has(b.id),"wake visual region")
	if e.visuals.active.has(b.id):
		check(e.visuals.active[b.id].houses[0].get_meta("ruined",false),"persistent damage rendered")
	# Repair consumes stock, restores the same loaded house, and is archived.
	var original_lots: int=b.lots.size()
	var repair_slot: int=b.damaged_lots.keys()[0]
	b.wood=100
	b.stone=100
	check(e.civilization.expansion.repair(b,world.terrain,world.day),"repair damaged dwelling")
	check(b.wood==92 and b.stone==96 and b.lots.size()==original_lots and not b.damaged_lots.has(repair_slot),"repair preserves lot and consumes resources")
	e.tick(world.player.position,1.0,false,12.0,.8)
	check(not e.visuals.active[b.id].houses[repair_slot].get_meta("ruined",true),"loaded repaired house updated")
	e.civilization.routes.sync_conditions(e.regions,b.route_closed_until)
	check(not e.civilization.routes.closed_regions.has(b.id),"access reopens after deadline")
	# Controlled shipment: the existing contract refunds both parties
	# if the destination floods before arrival.
	var c=e.civilization
	if not c.routes.links.is_empty():
		var link: Dictionary=c.routes.links.values()[0]
		var source: Dictionary=e.regions[link.a]
		var target: Dictionary=e.regions[link.b]
		source.food=500
		target.food=20
		target.treasury=500
		var money: int=c.cash(e.regions)
		var food: int=source.food+target.food
		check(c.trade.send(e.regions,c.routes,source.id,target.id,"food",5,world.day),"controlled shipment dispatch")
		var shipment: Dictionary=c.trade.shipments[-1]
		target.route_closed_until=int(shipment.arrive)+7
		c.routes.sync_conditions(e.regions,int(shipment.arrive))
		check(c.routes.get_route(source.id,target.id).is_empty(),"blocked route rejects new dispatch")
		c.trade.settle(e.regions,int(shipment.arrive),c.routes)
		check(c.cash(e.regions)==money and source.food+target.food==food,"interrupted shipment refunds cargo and escrow")
		check(c.trade.history[-1].reason=="rota interrompida","interruption recorded")
	# Natural resources use the same sector scope, not the visual radius.
	var forest=world.forest
	var fish=world.fish_ecology
	var tree: Dictionary=forest.records[0]
	var tree_key: Vector2i=forest.sector_key(tree.x,tree.z)
	var other_key:=Vector2i((tree_key.x+4)%8,(tree_key.y+4)%8)
	var age_before: float=tree.age
	var day_before: int=forest.day
	forest.daily(day_before+1,.45,23.0,{other_key:true})
	check(tree.age==age_before and tree.get("last_day",day_before)==day_before,"sleeping tree not updated")
	forest.daily(day_before+2,.45,23.0,{tree_key:true})
	check(is_equal_approx(tree.age,age_before+2.0/360.0),"tree age reconciled without replay")
	forest.simulate(.1)
	check(forest.last_falling_steps==0,"idle forest no per-tree fall work")
	forest.cut(tree,Vector3(tree.x-1,0,tree.z))
	check(forest.falling_ids.has(tree.id),"cut schedules fall")
	forest.simulate(20.0)
	check(tree.state=="fallen" and not forest.falling_ids.has(tree.id),"fall completed and unscheduled")
	forest.rebuild_index()
	check(not forest.falling_ids.has(tree.id),"fall queue rebuild")
	var fish_key: Vector2i=fish.stocks.keys()[0]
	var fish_sector:=Vector2i(floori(fish_key.x/8.0),floori(fish_key.y/8.0))
	var fish_other:=Vector2i((fish_sector.x+4)%8,(fish_sector.y+4)%8)
	var stock: PackedFloat32Array=fish.stocks[fish_key].n.duplicate()
	fish.daily(fish.last_day+1,23.0,.45,0.0,{fish_other:true})
	check(fish.stocks[fish_key].n==stock,"sleeping fish stock unchanged")
	check(fish.last_daily_steps<fish.stocks.size(),"fish scope reduces daily stock updates")
	var whole: Dictionary=Save.snapshot(world)
	check(Save.valid(whole),"valid complete save after resource sleep")
	print("HIBERNATION RESOURCES: tree steps=",forest.last_daily_steps,"/",forest.records.size(),"; fish cells=",fish.last_daily_steps,"/",fish.stocks.size())
	world.show_adaptive_simulation()
	check(is_instance_valid(world.continent_dialog),"diagnostic panel opens")
	# Compare a large strategic advance against individual daily calls.
	# Fixed rain/temp and no active societies; this is a controlled test,
	# not a claim of replaying the entire physical world.
	e.restore(baseline)
	e.scheduler.activation.active.clear()
	if not e.civilization.routes.links.is_empty():
		var link: Dictionary=e.civilization.routes.links.values()[0]
		var seller: Dictionary=e.regions[link.a]
		var buyer: Dictionary=e.regions[link.b]
		seller.food=300
		buyer.food=20
		buyer.treasury=500
		check(e.civilization.trade.send(e.regions,e.civilization.routes,seller.id,buyer.id,"food",5,e.last_day),"strategic existing shipment")
	var fixture: Dictionary=e.snapshot()
	var deadline: int=e.last_day+720
	var residents_before: Dictionary={}
	for r in e.regions.values(): residents_before[r.id]=r.people.duplicate(true)
	var coins: int=e.civilization.cash(e.regions)
	for d in range(e.last_day+1,deadline+1): e.advance_day(d,.9,23.0)
	var stepped: Dictionary=e.snapshot()
	e.restore(fixture)
	e.advance_day(deadline,.9,23.0)
	var jumped: Dictionary=e.snapshot()
	check(jumped==stepped,"strategic jump matches daily calls including history and queue")
	check(e.civilization.cash(e.regions)==coins and e.civilization.trade.shipments.is_empty(),"strategic contract settled without lost money")
	for r in e.regions.values():
		check(r.people==residents_before[r.id],"strategic days do not update individual residents")
	check(e.scheduler.last_skipped_days>680 and e.scheduler.last_cycles<40,"idle days skipped")
	check(e.scheduler.events.news.size()>0 and e.chronicles.query("","enchente").size()>0,"major events preserved")
	check(e.ecosystem.last_day==deadline and e.chronicles.last_day==deadline,"global clocks synchronized")
	check(Continent.valid(jumped),"strategic save valid")
	var invalid: Dictionary=jumped.duplicate(true)
	invalid.adaptive.events.queue[0].id=invalid.adaptive.events.next_id
	check(not Continent.valid(invalid),"invalid event ID rejected")
	print("STRATEGIC SIMULATION: days=720; cycles=",e.scheduler.last_cycles,"; skipped=",e.scheduler.last_skipped_days,"; candidates=",e.scheduler.last_event_checks)
	print("ADAPTIVE SIMULATION: ",failures," failures; dormant days=31")
	quit(0 if failures==0 else 1)
