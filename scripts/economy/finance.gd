extends RefCounted
static func ensure(p: Dictionary) -> void:
	if not p.life.has("finance"):
		p.life.finance={"earned":0,"spent":0,"tax":0,"aid":0,"claims":0,"last_paid":-1,"last_purchase":-1}
static func claim(p: Dictionary,amount: int) -> void:
	ensure(p)
	if p.alive and amount>0:
		p.life.finance.claims=mini(24,int(p.life.finance.claims)+amount)
static func payer(p: Dictionary,village,amount: int) -> int:
	if p.age>=18 and p.money>=amount: return p.id
	if p.age<18:
		var id: int=p.life.childhood.guardian
		if id>=0 and id<village.people.size() and village.people[id].alive and village.people[id].money>=amount: return id
	if p.age>=18 and p.partner>=0 and village.people[p.partner].alive and village.people[p.partner].money>=amount: return p.partner
	return -1
static func payroll(village,engine,day: int) -> void:
	for p in village.people:
		ensure(p)
		if not p.alive or p.life.finance.last_paid==day: continue
		var f: Dictionary=p.life.finance
		f.last_paid=day
		var due:=mini(8,int(f.claims))
		var gross:=mini(due,maxi(0,floori(village.treasury)))
		if gross<=0: continue
		var tax:=floori(gross*.15)
		var paid:=gross-tax
		if engine.ledger.transfer(village,engine.shops,-1,p.id,paid,"salário por produção"):
			f.claims-=gross
			f.earned+=paid
			f.tax+=tax
static func summary(p: Dictionary) -> String:
	ensure(p)
	var f: Dictionary=p.life.finance
	return "Saldo: %.0f moedas · Recebido: %d · Despesas: %d · Imposto retido: %d · Assistência: %d refeições · Pagamentos pendentes: %d" % [p.money,f.earned,f.spent,f.tax,f.aid,f.claims]
