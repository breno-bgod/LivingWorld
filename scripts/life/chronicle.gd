extends RefCounted
# Important milestones are retained for the whole life, unlike recent rumors.
static func record(person: Dictionary,day: int,kind: String,message: String,other: int=-1) -> void:
	if not person.has("life"): return
	var history: Array=person.life.biography
	if not history.is_empty():
		var previous: Dictionary=history.back()
		if previous.day==day and previous.kind==kind and previous.text==message and previous.other==other: return
	history.append({"day":day,"age":float(person.age),"kind":kind,"text":message,"other":other})
static func observe(person: Dictionary,day: int) -> void:
	var known: Dictionary=person.life.known
	var stage:=0 if person.age<6 else (1 if person.age<12 else (2 if person.age<18 else (3 if person.age<65 else 4)))
	if known.is_empty():
		record(person,day,"registro","Registro de vida iniciado nesta comunidade.")
	else:
		if known.get("career","")==person.career: pass
		else: record(person,day,"profissão","Passou a trabalhar como %s." % person.career)
		if known.get("partner",-1)!=person.partner:
			record(person,day,"família","Formou uma união." if person.partner>=0 else "A união terminou.",person.partner)
		if known.get("stage",stage)!=stage:
			record(person,day,"idade",["Primeira infância","Começou a idade escolar","Entrou na adolescência","Chegou à idade adulta","Chegou à velhice"][stage]+".")
		if known.get("ill",false)!=person.ill:
			record(person,day,"saúde","Adoeceu." if person.ill else "Recuperou a saúde.")
		if known.get("home",person.home).distance_squared_to(person.home)>1.0:
			record(person,day,"moradia","Mudou de residência.")
	known.merge({"career":person.career,"partner":person.partner,"stage":stage,"ill":person.ill,"home":person.home},true)
static func describe(person: Dictionary,limit: int=12) -> String:
	var lines: Array[String]=[]
	for entry in person.get("life",{}).get("biography",[]).slice(-limit):
		lines.append("Dia %d · %d anos — %s" % [entry.day+1,floori(entry.age),entry.text])
	return "\n".join(lines)
