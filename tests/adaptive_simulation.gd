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
	print("ADAPTIVE SIMULATION: ",failures," failures; dormant days=31")
	quit(0 if failures==0 else 1)
