extends SceneTree
const Save=preload("res://scripts/world_save.gd")
const EngineScript=preload("res://scripts/continent/engine.gd")
var failures:=0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		push_error("CONTINENT TEST FAILED: "+label)
func run() -> void:
	var world=(load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	await process_frame
	var e=world.continent
	check(e.regions.size()>=3,"at least three independent settlements")
	check(e.geography.cells.size()==1024,"territorial map")
	check(e.visuals.active.is_empty(),"no distant visual nodes")
	var original: Dictionary=e.snapshot()
	var ids: Array=e.regions.keys()
	var seen: Dictionary={}
	for r in e.regions.values():
		check(r.lots.size()>=3,"physical settlement plots")
		check(e.territory_at(Vector3(r.center.x,0,r.center.y))==r.id,"territory ownership")
		for p in r.people:
			check(not seen.has(p.uid),"unique global identity")
			seen[p.uid]=true
			check(p.life.region_id==r.id,"regional origin")
		for lot in r.lots:
			check(world.terrain.depth(lot.x,lot.y)<.06,"dry house")
	# Controlled regression: two compatible pairs retain progress even
	# when several other candidates are present.
	var test_region: Dictionary=e.regions.values()[0].duplicate(true)
	var singles: Array=[]
	for id in [12,13,14,15]:
		var p: Dictionary=test_region.people[id]
		p.partner=-1
		p.candidate=-1
		p.courtship=0
		p.health=100.0
		p.happiness=80.0
		singles.append(p)
	var Residents=preload("res://scripts/continent/residents.gd")
	for week in range(1,5): Residents.review_courtship(test_region,singles,week*7)
	for p in singles: check(p.partner>=0,"stable courtship completes")
	for r in e.regions.values():
		for p in r.people:
			if p.age>=6: check(not p.life.goals.is_empty(),"shared personal goals")
	var main_food: float=world.society.food
	var main_cash: float=world.society.treasury
	var cash: int=e.civilization.cash(e.regions)
	e.advance_day_all(720,.45,23.0)
	check(e.last_day==720,"two years simulated")
	check(world.society.food==main_food and world.society.treasury==main_cash,"independent economies")
	check(e.visuals.active.is_empty(),"offscreen data only")
	var total_population: int=e.total_population()
	for r in e.regions.values():
		check(r.last_day==720,"regional clock")
		check(e.population(r)>0,"region survives two years")
		check(r.food>=0 and r.treasury>=0,"nonnegative resources")
	check(e.civilization.cash(e.regions)==cash,"continental monetary conservation including escrow")
	var after: Dictionary=e.snapshot()
	e.advance_day_all(720,.45,23.0)
	check(after==e.snapshot(),"day idempotent")
	check(EngineScript.valid(after),"valid persisted territory data")
	e.restore(original)
	check(e.snapshot()==original,"snapshot round trip")
	if not ids.is_empty():
		var r: Dictionary=e.regions[ids[0]]
		var at:=Vector3(r.center.x,0,r.center.y)
		e.tick(at,1.0,false,12.0,.8)
		check(e.visuals.active.has(r.id),"nearby settlement streams in")
		if e.visuals.active.has(r.id):
			var entry: Dictionary=e.visuals.active[r.id]
			check(entry.houses.size()==r.lots.size(),"actual house geometry")
			check(entry.sprites.size()>0 and entry.sprites.size()<=18,"bounded visible residents")
		e.tick(world.society.center,1.0,false,12.0,.8)
		check(e.visuals.active.is_empty(),"remote settlement streams out")
	print("CONTINENT SIMULATION: ",failures," failures; ",e.regions.size()," remote settlements; ",total_population," survivors at day 720")
	quit(0 if failures==0 else 1)
