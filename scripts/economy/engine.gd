extends RefCounted
const Ledger=preload("res://scripts/economy/ledger.gd")
const Market=preload("res://scripts/economy/market.gd")
const Finance=preload("res://scripts/economy/finance.gd")
const Businesses=preload("res://scripts/economy/businesses.gd")
var ledger:=Ledger.new()
var market:=Market.new()
var shops: Dictionary={}
var next_shop:=0
var last_day:=-1
func register(p: Dictionary) -> void:
	Finance.ensure(p)
func claim(p: Dictionary,amount: int) -> void:
	Finance.claim(p,amount)
func start_day(village,day: int) -> void:
	if last_day==day: return
	last_day=day
	var live: int=0
	for p in village.people:
		if p.alive: live+=1
	market.update(village,live,day)
	Finance.payroll(village,self,day)
	Businesses.daily(village,self,live,day)
func meal(village,p: Dictionary) -> bool:
	register(p)
	market.demand.food+=1
	var bakery:=Businesses.find(self,"bakery")
	if not bakery.is_empty():
		var payer:=Finance.payer(p,village,market.quote("food")+1)
		if payer>=0 and Businesses.sell(village,self,bakery,payer):
			market.sales.food+=1
			return true
	if not village.economy.has_meal(): return false
	var price:=market.quote("food")
	var payer:=Finance.payer(p,village,price)
	if payer>=0 and ledger.transfer(village,shops,payer,-1,price,"refeição"):
		village.people[payer].life.finance.spent+=price
		market.sales.food+=1
	else:
		p.life.finance.aid+=1
	return village.economy.take_meal()
func discretionary(village,p: Dictionary,day: int) -> void:
	register(p)
	if p.age<18 or p.hunger>35.0 or p.money<16 or p.life.finance.last_purchase==day or day%7!=p.id%7: return
	var store:=Businesses.find(self,"shop")
	if store.is_empty(): return
	market.demand.goods+=1
	p.life.finance.last_purchase=day
	if Businesses.sell(village,self,store,p.id):
		market.sales.goods+=1
		p.life.leisure=minf(100.0,float(p.life.leisure)+12.0)
func inherit(village,deceased: int,heir: int) -> void:
	Businesses.inherit(village,self,deceased,heir)
func total_cash(village) -> float:
	var total: float=float(village.treasury)+float(village.sandbox.coins)
	for p in village.people: total+=float(p.money)
	for shop in shops.values(): total+=float(shop.cash)
	return total
func snapshot() -> Dictionary:
	return {"version":1,"prices":market.prices.duplicate(true),"demand":market.demand.duplicate(true),"sales":market.sales.duplicate(true),"last_demand":market.last_demand.duplicate(true),"history":market.history.duplicate(true),"shops":shops.duplicate(true),"next_shop":next_shop,"last_day":last_day,"ledger":ledger.records.duplicate(true)}
func restore(data: Dictionary) -> void:
	market=Market.new()
	ledger=Ledger.new()
	shops={}
	next_shop=0
	last_day=-1
	if data.get("version",0)!=1: return
	for key in Market.BASE:
		market.prices[key]=clampi(int(data.get("prices",{}).get(key,Market.BASE[key])),1,int(Market.BASE[key])*3)
		market.demand[key]=maxi(0,int(data.get("demand",{}).get(key,0)))
		market.sales[key]=maxi(0,int(data.get("sales",{}).get(key,0)))
	market.last_demand=data.get("last_demand",{}).duplicate(true)
	market.history=data.get("history",[]).slice(-90)
	shops=data.get("shops",{}).duplicate(true)
	next_shop=int(data.get("next_shop",0))
	last_day=int(data.get("last_day",-1))
	ledger.records=data.get("ledger",[]).slice(-120)
func report(village) -> String:
	var lines: Array[String]=["Tesouro: %.0f moedas" % village.treasury,"Preço por unidade · comida %d · tora %d · tábua %d · mercadoria %d" % [market.quote("food"),market.quote("wood"),market.quote("boards"),market.quote("goods")]]
	for shop in shops.values():
		if not shop.active: continue
		var owner: String=village.people[shop.owner].name if shop.owner>=0 and shop.owner<village.people.size() else "Comunidade"
		lines.append("%s de %s · Caixa %.0f · Estoque %d · Vendas %d · Receita %d · Insumos %d" % [Businesses.LABELS[shop.kind],owner,shop.cash,shop.stock,shop.sold,shop.revenue,shop.cost])
	if shops.values().all(func(s): return not s.active): lines.append("Ainda não há negócios privados ativos.")
	return "\n".join(lines)
