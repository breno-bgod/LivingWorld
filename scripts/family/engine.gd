extends RefCounted
const Genealogy=preload("res://scripts/family/genealogy.gd")
const Childhood=preload("res://scripts/family/childhood.gd")
const Education=preload("res://scripts/family/education.gd")
const Household=preload("res://scripts/family/household.gd")
const Chronicle=preload("res://scripts/life/chronicle.gd")
var tree:=Genealogy.new()
var dependents: Dictionary={}
func register(p: Dictionary) -> void:
	Childhood.ensure(p)
	Education.ensure(p)
	Household.ensure(p)
func refresh(village) -> void:
	tree.rebuild(village.people)
	dependents.clear()
	for p in village.people:
		if not p.alive or p.age>=18: continue
		var guardian: int=p.life.childhood.guardian
		if guardian<0: continue
		if not dependents.has(guardian): dependents[guardian]=[]
		dependents[guardian].append(p.id)
func daily(village,day: int) -> void:
	tree.rebuild(village.people)
	for p in village.people:
		if not p.alive: continue
		register(p)
		Childhood.daily(p,village,tree,day)
		Education.review(p,village,day)
	refresh(village)
func restore(village,day: int) -> void:
	tree.rebuild(village.people)
	for p in village.people:
		register(p)
		if not p.alive: continue
		if p.life.childhood.last_daily<0: Childhood.daily(p,village,tree,day)
		if p.life.schooling.last_review==-100: Education.review(p,village,day)
	refresh(village)

func describe(p: Dictionary,village) -> String:
	var child: Dictionary=p.life.childhood
	var school: Dictionary=p.life.schooling
	var lines: Array[String]=[tree.describe(p.id,village.people)]
	if p.age<18:
		lines.append("Cuidado %d%% · Dias de brincadeira %d" % [roundi(child.care),child.play_days])
		var guardian: int=child.guardian
		if guardian>=0 and guardian<village.people.size(): lines.append("Responsável: "+village.people[guardian].name)
	if school.mentor>=0 and school.mentor<village.people.size():
		lines.append("Mentor: "+village.people[school.mentor].name+" · "+school.subject)
	lines.append("Lições: %d · Dias de aprendizagem: %d" % [school.lessons,school.apprenticeship])
	return "\n".join(lines)
