extends SceneTree
const Species=preload("res://scripts/ecosystem/species.gd")
const Ecosystem=preload("res://scripts/ecosystem/engine.gd")
const Migration=preload("res://scripts/ecosystem/migration.gd")
const Husbandry=preload("res://scripts/ecosystem/husbandry.gd")
const FoodWeb=preload("res://scripts/ecosystem/food_web.gd")
var failures:=0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool,label: String) -> void:
	if not ok:
		failures+=1
		push_error("ECOLOGY TEST FAILED: "+label)
func run() -> void:
	var world=(load("res://Main.tscn") as PackedScene).instantiate()
	root.add_child(world)
	world.set_physics_process(false)
	await process_frame
	var e=world.continent
	var eco=e.ecosystem
	var start: Dictionary=e.snapshot()
	# Fase 11/14: além das regiões e da vila, o ecossistema tem
	# habitats selvagens (frontier) e o habitat da gruta — a
	# contagem é maior que regiões+1 por desenho.
	var regions_present: bool = eco.habitats.has("vila_inicial")
	for region_id in e.regions.keys():
		regions_present = regions_present and eco.habitats.has(region_id)
	check(regions_present and eco.habitats.size() >= e.regions.size() + 1, "regional habitats")
	var h: Dictionary=eco.habitats["vila_inicial"]
	var rng:=RandomNumberGenerator.new()
	rng.seed=43
	var count: int=h.animals.size()
	check(Husbandry.tame(h,"goat",rng),"domestication")
	check(h.animals.size()==count,"domestication preserves individuals")
	# Fase 11: fauna por perigo — a vila (perigo 0) não tem lobos.
	# A predação é testada num habitat selvagem com lobo e presa
	# (rabbit/deer/goat/hen não-domésticos, regra do FoodWeb).
	var wolf_habitat: Dictionary = {}
	var wolf: Dictionary = {}
	for habitat in eco.habitats.values():
		var wolves: Array = habitat.animals.filter(func(a): return a.kind == "wolf")
		var prey: Array = habitat.animals.filter(func(a): return not a.domestic and a.kind in ["rabbit", "deer", "goat", "hen"])
		if not wolves.is_empty() and not prey.is_empty():
			wolf_habitat = habitat
			wolf = wolves[0]
			break
	check(not wolf_habitat.is_empty(), "wild habitat with wolf and prey")
	if not wolf_habitat.is_empty():
		wolf.hunger = 90.0
		var wolf_count: int = wolf_habitat.animals.size()
		FoodWeb.predation(wolf_habitat, eco.population, rng)
		check(wolf_habitat.animals.size() == wolf_count - 1 and wolf_habitat.predation == 1, "predation consumes prey")
	var ids: Array=eco.habitats.keys()
	var target: Dictionary=eco.habitats[ids[1]]
	var rabbit: Dictionary=h.animals.filter(func(a): return a.kind=="rabbit")[0]
	var before: int=h.animals.size()+target.animals.size()
	check(Migration.transfer(h,target,rabbit.id,30,rng),"wild migration")
	check(h.animals.size()+target.animals.size()==before and target.animals.has(rabbit),"migration preserves identity")
	var mother: Dictionary=h.animals.filter(func(a): return a.kind=="rabbit" and a.sex==1)[0]
	mother.due=1
	eco.population.daily(h,1,rng)
	check(h.births>0,"births occur")
	check(h.animals.any(func(a): return a.mother==mother.id),"parent identity")
	eco.visuals.tick(eco.habitats,Vector3(h.center.x,0,h.center.y),1.0,false,12.0,.8)
	check(eco.visuals.nodes.size()>0 and eco.visuals.nodes.size()<=24,"bounded visible animals")
	eco.visuals.tick(eco.habitats,Vector3.ZERO,1.0,true,12.0,.8)
	check(eco.visuals.nodes.is_empty(),"unload visuals")
	e.restore(start)
	e.advance_day_all(1800,.45,23.0,{"live":13,"workers":8,"houses":4,"food":15})
	var total:=0
	var births:=0
	var deaths:=0
	var hunted:=0
	var products:=0
	var predators:=0
	var species_totals: Dictionary={}
	var initial_count:=0
	for habitat in start.ecosystem.habitats.values(): initial_count+=habitat.animals.size()
	for habitat in eco.habitats.values():
		check(habitat.forage>=0 and habitat.forage<=habitat.capacity,"bounded forage")
		check(habitat.animals.size()<=100,"bounded population")
		check(habitat.animals.size()>0,"habitat survives")
		total+=habitat.animals.size()
		births+=habitat.births
		deaths+=habitat.deaths
		hunted+=habitat.hunted
		products+=habitat.products
		predators+=Species.count(habitat,"wolf")
		for kind in Species.WILD: species_totals[kind]=int(species_totals.get(kind,0))+Species.count(habitat,kind)
	check(births>0 and deaths>0 and products>0,"active life and husbandry")
	check(initial_count+births-deaths==total,"birth death accounting")
	check(predators>0,"predators survive normal climate")
	for kind in Species.WILD: check(int(species_totals[kind])>0,"species survives normal climate "+kind)
	print("SPECIES AFTER FIVE YEARS: ",species_totals)
	check(Ecosystem.valid(eco.snapshot()),"valid ecosystem data")
	var snap: Dictionary=e.snapshot()
	e.advance_day_all(1800,.45,23.0)
	check(e.snapshot()==snap,"day idempotent")
	e.restore(snap)
	check(e.snapshot()==snap,"save roundtrip")
	var home_yield: int=eco.claim_home(1800)
	check(home_yield>=0 and eco.claim_home(1800)==0,"claim once")
	print("ECOSYSTEM SIMULATION: ",failures," failures; animals=",total,"; births=",births,"; deaths=",deaths,"; hunted=",hunted,"; products=",products,"; wolves=",predators)
	quit(0 if failures==0 else 1)
