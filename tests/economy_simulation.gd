extends SceneTree
const Businesses=preload("res://scripts/economy/businesses.gd")
const Save=preload("res://scripts/world_save.gd")
var failures:=0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		push_error("ECONOMY TEST FAILED: "+label)
func run() -> void:
	var world=(load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	await process_frame
	var v=world.society
	var e=v.commerce
	var owner: Dictionary=v.people[0]
	var buyer: Dictionary=v.people[1]
	owner.money=60.0
	buyer.money=40.0
	var initial: float=e.total_cash(v)
	check(e.ledger.transfer(v,e.shops,-1,owner.id,5,"test"),"valid transfer")
	check(not e.ledger.transfer(v,e.shops,owner.id,buyer.id,10000,"test"),"insufficient funds")
	check(is_equal_approx(initial,e.total_cash(v)),"transfer conserves money")
	e.claim(owner,6)
	e.start_day(v,1)
	check(owner.life.finance.claims==0 and owner.life.finance.earned>=5,"funded payroll")
	check(is_equal_approx(initial,e.total_cash(v)),"payroll conserves money")
	# Isolate deterministic opening from autonomous openings.
	var shop: Dictionary=Businesses.find(e,"bakery")
	if shop.is_empty():
		check(Businesses.open(v,e,owner,"bakery"),"new business")
		shop=Businesses.find(e,"bakery")
	check(not shop.is_empty(),"bakery exists")
	if not shop.is_empty():
		v.food=100.0
		var before: int=e.market.stock(v,"food")+int(shop.stock)
		Businesses.restock(v,e,shop,13)
		check(e.market.stock(v,"food")+int(shop.stock)==before,"stock transfer conserved")
		var cash: float=e.total_cash(v)
		var inventory: int=int(shop.stock)
		check(Businesses.sell(v,e,shop,buyer.id),"private sale")
		check(int(shop.stock)==inventory-1,"sale consumes stock")
		check(is_equal_approx(cash,e.total_cash(v)),"sale conserves money")
		Businesses.inherit(v,e,int(shop.owner),buyer.id)
		check(shop.owner==buyer.id,"business inheritance")
		Businesses.close(v,e,shop)
		check(not shop.active and shop.stock==0,"liquidation")
		check(is_equal_approx(cash,e.total_cash(v)),"liquidation conserves money")
	var poor: Dictionary=v.people[3]
	poor.money=0.0
	poor.partner=-1
	v.food=20.0
	var old_aid: int=poor.life.finance.aid
	check(e.meal(v,poor),"community aid")
	check(poor.life.finance.aid==old_aid+1 and v.food==19.0,"aid uses real food")
	var price: int=e.market.quote("food")
	v.food=0.0
	v.economy.farm.preserved=0
	e.market.demand.food=50
	e.market.update(v,13,2)
	check(e.market.quote("food")>price,"scarcity increases price")
	var saved: Dictionary=e.snapshot()
	e.restore(saved)
	check(e.snapshot()==saved,"market snapshot")
	print("ECONOMY SIMULATION: ",failures," failures")
	quit(0 if failures==0 else 1)
