extends RefCounted
const Laws=preload("res://scripts/politics/laws.gd")
const GOODS: Array[String]=["food","wood","stone","goods"]
const LABELS: Dictionary={"food":"alimentos","wood":"madeira","stone":"pedra","goods":"mercadorias"}
var shipments: Array=[]
var history: Array=[]
var next_id:=0
var delivered:=0
func reserve(r: Dictionary,kind: String) -> int:
	if kind=="food": return Laws.reserve(r,kind,maxi(12,r.people.filter(func(p): return p.alive).size()*4))
	return 16
func price(r: Dictionary,kind: String) -> int:
	return int(r.food_price) if kind=="food" else int({"wood":3,"stone":4,"goods":4}[kind])
func send(regions: Dictionary,routes,a: String,b: String,kind: String,count: int,day: int,diplomacy=null) -> bool:
	if a==b or not regions.has(a) or not regions.has(b) or kind not in GOODS or count<1 or shipments.size()>=16: return false
	if diplomacy!=null and not diplomacy.allowed(a,b,day): return false
	var route: Dictionary=routes.get_route(a,b)
	if route.is_empty() or not routes.path_open(route.path): return false
	var seller: Dictionary=regions[a]
	var buyer: Dictionary=regions[b]
	var cost:=price(seller,kind)*count
	if int(seller[kind])-count<reserve(seller,kind) or buyer.treasury<cost or int(buyer[kind])+count>600: return false
	if shipments.any(func(s): return s.to==b and s.kind==kind): return false
	var path: PackedVector2Array=route.path.duplicate()
	if route.a!=a: path.reverse()
	seller[kind]-=count
	buyer.treasury-=cost
	shipments.append({"id":next_id,"from":a,"to":b,"kind":kind,"amount":count,"escrow":cost,"depart":day,"arrive":day+int(route.days),"path":path})
	next_id+=1
	return true
func next_due() -> int:
	var next: int=-1
	for shipment in shipments:
		if next<0 or int(shipment.arrive)<next: next=int(shipment.arrive)
	return next
func settle(regions: Dictionary,day: int,routes=null) -> void:
	for s in shipments.duplicate():
		if day<int(s.arrive): continue
		var seller: Dictionary=regions[s.from]
		var buyer: Dictionary=regions[s.to]
		var interrupted: bool=routes!=null and (routes.blocked(s.from,s.to) or not routes.path_open(s.path))
		var completed: bool=not interrupted and int(buyer[s.kind])+int(s.amount)<=600
		if completed:
			buyer[s.kind]+=s.amount
			seller.treasury+=s.escrow
			delivered+=1
		else:
			seller[s.kind]+=s.amount
			buyer.treasury+=s.escrow
		history.append({"day":day,"from":s.from,"to":s.to,"kind":s.kind,"amount":s.amount,"value":s.escrow,"delivered":completed,"reason":"rota interrompida" if interrupted else ("" if completed else "estoque cheio")})
		if history.size()>160: history.pop_front()
		shipments.erase(s)
func plan(regions: Dictionary,routes,day: int,diplomacy=null) -> void:
	if day%7!=0: return
	for buyer in regions.values():
		for kind in GOODS:
			var target:=reserve(buyer,kind)
			if int(buyer[kind])>=target/2: continue
			var best: Dictionary={}
			var best_cost:=INF
			for seller in regions.values():
				if seller.id==buyer.id or int(seller[kind])<=reserve(seller,kind)+3: continue
				if diplomacy!=null and not diplomacy.allowed(seller.id,buyer.id,day): continue
				var route: Dictionary=routes.get_route(seller.id,buyer.id)
				if route.is_empty(): continue
				var cost: float=price(seller,kind)+float(route.days)*.25
				if cost<best_cost: best=seller; best_cost=cost
			if best.is_empty(): continue
			var count:=mini(12,mini(target-int(buyer[kind]),int(best[kind])-reserve(best,kind)))
			count=mini(count,floori(float(buyer.treasury)/maxi(1,price(best,kind))))
			if send(regions,routes,best.id,buyer.id,kind,count,day,diplomacy): break
func money_in_transit() -> int:
	var amount:=0
	for s in shipments: amount+=int(s.escrow)
	return amount
func snapshot() -> Dictionary:
	return {"shipments":shipments.duplicate(true),"history":history.duplicate(true),"next_id":next_id,"delivered":delivered}
func restore(data: Dictionary) -> void:
	shipments=data.get("shipments",[]).duplicate(true)
	history=data.get("history",[]).duplicate(true)
	next_id=int(data.get("next_id",0))
	delivered=int(data.get("delivered",0))
