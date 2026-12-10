extends RefCounted
const Routes=preload("res://scripts/civilization/routes.gd")
const Trade=preload("res://scripts/civilization/trade.gd")
const Migration=preload("res://scripts/civilization/migration.gd")
const Expansion=preload("res://scripts/civilization/expansion.gd")
var routes:=Routes.new()
var trade:=Trade.new()
var expansion:=Expansion.new()
var district
var forest
var migrations:=0
func setup(terrain,trees,exhibition,regions: Dictionary) -> void:
	district=exhibition
	forest=trees
	routes.setup(terrain)
	for r in regions.values(): Migration.lineage(r)
	routes.rebuild(regions)
func daily(world,day: int,scope: Variant=null) -> void:
	var selected: Dictionary=world.regions if scope==null else world.scheduler.activation.subset(world.regions)
	if selected.is_empty(): routes.sync_conditions(world.regions,day)
	else: routes.refresh_if_changed(world.regions,day)
	var due:=trade.next_due()
	if due>=0 and due<=day: trade.settle(world.regions,day,routes)
	if selected.is_empty(): return
	trade.plan(selected,routes,day,world.politics.diplomacy)
	if Migration.review(selected,routes,day,world.politics.diplomacy): migrations+=1
	if day%30==0:
		world.geography.index_trees(forest)
		for r in selected.values():
			if not expansion.repair(r,world.terrain,day):
				expansion.build(r,world.geography,world.terrain,district,day)
	if day%180==0:
		for r in selected.values():
			if expansion.found(world.regions,r,world.geography,world.terrain,district,routes,world.home,day):
				routes.rebuild(world.regions)
				world.geography.rebuild(world.terrain,world.regions,world.home)
				break
func cash(regions: Dictionary) -> int:
	var result:=trade.money_in_transit()
	for r in regions.values():
		result+=int(r.treasury)
		for p in r.people: result+=int(p.money)
	return result
func snapshot() -> Dictionary:
	return {"trade":trade.snapshot(),"history":expansion.history.duplicate(true),"migrations":migrations}
func restore(data: Dictionary,regions: Dictionary) -> void:
	trade.restore(data.get("trade",{}))
	expansion.history=data.get("history",[]).duplicate(true)
	migrations=int(data.get("migrations",0))
	for r in regions.values(): Migration.lineage(r)
	routes.rebuild(regions)
