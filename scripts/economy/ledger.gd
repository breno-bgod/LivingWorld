extends RefCounted
# A single transfer changes both accounts. Public cash and private accounts
# retain their existing storage; business capital is a separate account.
var records: Array=[]
const LIMIT := 120
func balance(village,id: int,shops: Dictionary) -> float:
	if id==-1: return float(village.treasury)
	if id==-2: return float(village.sandbox.coins)
	if id>=0 and id<village.people.size(): return float(village.people[id].money)
	if id<=-100 and shops.has(-100-id): return float(shops[-100-id].cash)
	return -1.0
func set_balance(village,id: int,amount: float,shops: Dictionary) -> void:
	if id==-1: village.treasury=amount
	elif id==-2: village.sandbox.coins=roundi(amount)
	elif id>=0 and id<village.people.size(): village.people[id].money=amount
	elif id<=-100 and shops.has(-100-id): shops[-100-id].cash=amount
func transfer(village,shops: Dictionary,from: int,to: int,amount: int,reason: String) -> bool:
	if amount<1 or from==to: return false
	var debit:=balance(village,from,shops)
	var credit:=balance(village,to,shops)
	if not is_finite(debit) or not is_finite(credit) or debit<float(amount) or credit<0.0: return false
	set_balance(village,from,debit-amount,shops)
	set_balance(village,to,credit+amount,shops)
	records.append({"day":village.day,"from":from,"to":to,"amount":amount,"reason":reason})
	if records.size()>LIMIT: records.pop_front()
	return true
