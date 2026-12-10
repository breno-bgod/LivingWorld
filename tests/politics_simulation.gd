extends SceneTree
const Government=preload("res://scripts/politics/government.gd")
const Culture=preload("res://scripts/politics/culture.gd")
const Laws=preload("res://scripts/politics/laws.gd")
const Continent=preload("res://scripts/continent/engine.gd")
var failures:=0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		push_error("POLITICS TEST FAILED: "+label)
func run() -> void:
	var world=(load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	await process_frame
	var e=world.continent
	var p=e.politics
	var initial: Dictionary=e.snapshot()
	for r in e.regions.values():
		check(not Government.leader(r).is_empty(),"founding leader")
		check(r.has("culture"),"regional tradition")
	var r: Dictionary=e.regions.values()[0]
	var old: Dictionary=Government.leader(r)
	old.alive=false
	Government.daily(r,1)
	check(r.government.leader!=old.uid and not Government.leader(r).is_empty(),"succession")
	e.restore(initial)
	r=e.regions.values()[0]
	r.food=200
	r.goods=20
	var food: int=r.food
	var goods: int=r.goods
	check(not Culture.daily(r,int(r.culture.date)).is_empty(),"festival")
	check(r.food<food and r.goods==goods-1 and r.culture.festivals==1,"festival resources")
	check(Culture.daily(r,int(r.culture.date)).is_empty(),"festival idempotent")
	r.food=0
	r.treasury=10
	r.people[0].money=30
	var coins: int=e.civilization.cash(e.regions)
	Laws.review(r,30)
	Laws.levy(r,30)
	check(r.government.law=="food" and r.government.tax>0,"reserve and levy")
	check(e.civilization.cash(e.regions)==coins,"levy conserves money")
	if not e.civilization.routes.links.is_empty():
		var route: Dictionary=e.civilization.routes.links.values()[0]
		var a: Dictionary=e.regions[route.a]
		var b: Dictionary=e.regions[route.b]
		var rel: Dictionary=p.diplomacy.get_relation(a.id,b.id)
		a.food=300
		b.food=10
		b.treasury=500
		rel.embargo_until=60
		rel.state="embargo"
		check(not e.civilization.trade.send(e.regions,e.civilization.routes,a.id,b.id,"food",10,30,p.diplomacy),"embargo blocks commerce")
		check(p.diplomacy.allowed(a.id,b.id,60),"embargo expires")
		rel.state="alliance"
		rel.score=80.0
		a.government.legitimacy=80.0
		b.government.legitimacy=80.0
		check(p.unions.form(a,b,p.diplomacy,180),"voluntary union")
		var union_id: String=a.government.union
		check(union_id!="" and b.government.union==union_id,"shared political identity")
		check(Continent.valid(e.snapshot()),"union save validation")
		rel.score=-30.0
		p.unions.review(e.regions,p.diplomacy,360)
		check(a.government.union=="" and b.government.union=="","union dissolution")
	e.restore(initial)
	var money: int=e.civilization.cash(e.regions)
	e.advance_day_all(1800,.45,23.0)
	check(e.civilization.cash(e.regions)==money,"five year cash conservation")
	check(Continent.valid(e.snapshot()),"valid political save")
	var snap: Dictionary=e.snapshot()
	e.restore(snap)
	check(e.snapshot()==snap,"political save roundtrip")
	var festivals:=0
	var successions:=0
	for region in e.regions.values():
		festivals+=int(region.culture.festivals)
		successions+=int(region.government.successions)
	print("POLITICS SIMULATION: ",failures," failures; festivals=",festivals,"; leadership changes=",successions,"; relations=",p.diplomacy.relations.size(),"; unions=",p.unions.groups.size())
	quit(0 if failures==0 else 1)
