extends RefCounted
const Profile=preload("res://scripts/life/profile.gd")
const Chronicle=preload("res://scripts/life/chronicle.gd")
const Finance=preload("res://scripts/economy/finance.gd")
const LABELS := {"bakery":"Padaria","shop":"Armazém"}
const START := 12
static func open(village,engine,owner: Dictionary,kind: String) -> bool:
	if not LABELS.has(kind) or not owner.alive or owner.age<18 or owner.age>=65 or owner.money<START+8: return false
	for shop in engine.shops.values():
		if shop.active and (shop.owner==owner.id or shop.kind==kind): return false
	var id: int=engine.next_shop
	engine.next_shop+=1
	var record: Dictionary={"id":id,"owner":owner.id,"kind":kind,"cash":0.0,"stock":0,"active":true,"opened":village.day,"last_day":-1,"revenue":0,"cost":0,"sold":0,"idle_days":0}
	engine.shops[id]=record
	if not engine.ledger.transfer(village,engine.shops,owner.id,-100-id,START,"capital inicial"):
		engine.shops.erase(id)
		return false
	Chronicle.record(owner,village.day,"negócio","Fundou "+LABELS[kind]+".")
	return true
static func find(engine,kind: String) -> Dictionary:
	for shop in engine.shops.values():
		if shop.active and shop.kind==kind: return shop
	return {}
static func close(village,engine,shop: Dictionary) -> void:
	if not shop.active: return
	# Liquidation returns existing inventory, never produces extra units.
	var kind: String="food" if shop.kind=="bakery" else "goods"
	engine.market.adjust_stock(village,kind,int(shop.stock))
	shop.stock=0
	var owner: int=shop.owner
	var recipient: int=owner if owner>=0 and owner<village.people.size() and village.people[owner].alive else -1
	var amount:=floori(shop.cash)
	if amount>0: engine.ledger.transfer(village,engine.shops,-100-int(shop.id),recipient,amount,"liquidação de negócio")
	shop.active=false
	if recipient>=0: Chronicle.record(village.people[recipient],village.day,"negócio","Encerrou "+LABELS[shop.kind]+".")
static func inherit(village,engine,deceased: int,heir: int) -> void:
	for shop in engine.shops.values():
		if not shop.active or shop.owner!=deceased: continue
		if heir>=0 and heir<village.people.size() and village.people[heir].alive:
			shop.owner=heir
			Chronicle.record(village.people[heir],village.day,"herança","Herdou "+LABELS[shop.kind]+".",deceased)
		else: close(village,engine,shop)
static func restock(village,engine,shop: Dictionary,live: int) -> void:
	var kind: String="food" if shop.kind=="bakery" else "goods"
	var reserve: int=live if kind=="food" else 2
	var available: int=maxi(0,engine.market.stock(village,kind)-reserve)
	var unit: int=engine.market.quote(kind)
	var count: int=mini(mini(4,8-int(shop.stock)),mini(available,floori(float(shop.cash)/unit)))
	if count<=0: return
	if engine.ledger.transfer(village,engine.shops,-100-int(shop.id),-1,count*unit,"compra de insumos"):
		engine.market.adjust_stock(village,kind,-count)
		shop.stock+=count
		shop.cost+=count*unit
static func sell(village,engine,shop: Dictionary,buyer: int) -> bool:
	if shop.is_empty() or not shop.active or shop.stock<1: return false
	var kind: String="food" if shop.kind=="bakery" else "goods"
	var price: int=engine.market.quote(kind)+1
	if not engine.ledger.transfer(village,engine.shops,buyer,-100-int(shop.id),price,"venda "+LABELS[shop.kind]): return false
	shop.stock-=1
	shop.sold+=1
	shop.revenue+=price
	shop.idle_days=0
	if buyer>=0:
		Finance.ensure(village.people[buyer])
		village.people[buyer].life.finance.spent+=price
	return true
static func daily(village,engine,live: int,day: int) -> void:
	# At most two active local businesses. Review entry weekly, not each frame.
	if day%7==1:
		for kind in LABELS:
			if not find(engine,kind).is_empty(): continue
			var candidate: Dictionary={}
			var best: float=-INF
			for p in village.people:
				if not p.alive or p.age<18 or p.age>=65 or p.money<28 or Profile.trait_value(p,"ambition")<.55: continue
				if engine.shops.values().any(func(s): return s.active and s.owner==p.id): continue
				var score: float=p.money*.10+Profile.trait_value(p,"ambition")*20.0
				if score>best: candidate=p; best=score
			if not candidate.is_empty(): open(village,engine,candidate,kind)
	for shop in engine.shops.values():
		if not shop.active or shop.last_day==day: continue
		shop.last_day=day
		if shop.owner<0 or shop.owner>=village.people.size() or not village.people[shop.owner].alive:
			close(village,engine,shop)
			continue
		shop.idle_days+=1
		restock(village,engine,shop,live)
		# Owner distributions come from actual available cash above working capital.
		var dividend:=mini(3,maxi(0,floori(shop.cash)-START))
		if dividend>0 and engine.ledger.transfer(village,engine.shops,-100-int(shop.id),shop.owner,dividend,"lucro distribuído"):
			Finance.ensure(village.people[shop.owner])
			village.people[shop.owner].life.finance.earned+=dividend
		if shop.idle_days>=30 and shop.stock==0 and shop.cash<engine.market.quote("food"): close(village,engine,shop)
