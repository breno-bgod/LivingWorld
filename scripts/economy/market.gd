extends RefCounted
const BASE := {"food":2,"wood":4,"boards":5,"goods":3}
var prices: Dictionary=BASE.duplicate()
var demand: Dictionary={"food":0,"wood":0,"boards":0,"goods":0}
var sales: Dictionary={"food":0,"wood":0,"boards":0,"goods":0}
var last_demand: Dictionary={}
var history: Array=[]
func stock(village,kind: String) -> int:
	match kind:
		"food": return floori(village.food)+int(village.economy.farm.preserved)
		"wood": return int(village.timber)
		"boards": return int(village.economy.planks)
		"goods": return floori(village.goods)
	return 0
func adjust_stock(village,kind: String,delta: int) -> bool:
	if not BASE.has(kind) or stock(village,kind)+delta<0: return false
	match kind:
		"food":
			if delta<0:
				var fresh:=mini(floori(village.food),-delta)
				village.food-=fresh
				village.economy.farm.preserved-=(-delta-fresh)
			else: village.food+=delta
		"wood": village.timber+=delta
		"boards": village.economy.planks+=delta
		"goods": village.goods+=delta
	return true
func quote(kind: String) -> int:
	return int(prices.get(kind,1))
func update(village,live: int,day: int) -> void:
	last_demand=demand.duplicate()
	var targets: Dictionary={"food":maxi(8,live*2),"wood":6,"boards":8,"goods":maxi(6,live)}
	for kind in BASE:
		var availability: float=float(stock(village,kind))/float(targets[kind])
		var pressure: float=clampf(float(demand.get(kind,0)-sales.get(kind,0))/float(maxi(1,targets[kind])),0.0,1.0)
		var desired:=clampi(roundi(float(BASE[kind])*clampf(1.7-availability*.65+pressure*.45,.5,2.5)),1,int(BASE[kind])*3)
		prices[kind]=move_toward(float(quote(kind)),float(desired),1.0)
		prices[kind]=roundi(prices[kind])
		demand[kind]=0
		sales[kind]=0
	history.append({"day":day,"prices":prices.duplicate(),"demand":last_demand.duplicate()})
	if history.size()>90: history.pop_front()
