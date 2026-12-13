extends SceneTree

const Survival = preload("res://scripts/player_survival.gd")
const Save = preload("res://scripts/world_save.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	if not condition:
		printerr("FAIL: "+message)
		failures += 1

func run() -> void:
	for hazard in ["food","hydration","sleep_reserve","energy","cold","heat"]:
		var survivor := Survival.new()
		var temperature := 23.0
		if hazard == "cold":
			temperature = -12.0
		elif hazard == "heat":
			temperature = 48.0
		else:
			survivor.set(hazard, 0.0)
		survivor.advance(12.0,0.0,false,temperature)
		check(survivor.health < 100.0 and survivor.health > 0.0, hazard+" causes gradual damage")
	var starving := Survival.new()
	starving.food = 0.0
	check(starving.strength() < 1.0, "hunger weakens movement")
	starving.advance(400.0,0.0,false,23.0)
	check(starving.health == 0.0, "neglected hunger can kill")

	Save.next_campaign_seed = 143576
	change_scene_to_file("res://Main.tscn")
	await scene_changed
	await process_frame
	var world = current_scene
	world.set_physics_process(false)
	var campaign = world.campaign
	world.bag.clear()
	var original: int = world.forest.harvested
	world.begin_action("chop")
	check(world.action.is_empty() and world.forest.harvested == original, "bare hands cannot cut a tree")
	world.bag = {"Madeira":3, "Pedra":1}
	check("bancada" in world.craft_inventory_item("Machado de lenhador"), "recipe needs a workbench")
	check(world.bag.Madeira == 3 and world.bag.Pedra == 1, "failed craft leaves materials")
	var xz := Vector2(world.player.position.x,world.player.position.z)
	var bench: Dictionary = campaign.works.order("bench",xz,xz,-1,0,true)
	campaign.works.advance(bench,10.0)
	check(world.craft_inventory_item("Machado de lenhador").begins_with("Fabricado"), "workbench craft creates a real axe")
	check(not world.has_action_tool("chop"), "an axe in the bag still needs equipping")
	world.loadout.equip("Machado de lenhador",world.bag)
	check(world.has_action_tool("chop"), "equipped axe enables cutting")
	var tree: Dictionary = world.forest.records[0]
	tree.state = "fallen"
	check(world.forest.take_log(tree) == 10 and world.forest.take_log(tree) == 0, "tree gives exactly ten wood once")
	var key := Vector2i(-42,-31)
	var occupancy: Callable = world.flora.occupied_ground
	world.flora.occupied_ground = Callable()
	world.flora.plant(key, xz + Vector2(1,1), "Graveto")
	world.flora.occupied_ground = occupancy
	if world.flora.cells.has(key):
		var stick := {"key":key,"kind":"Graveto"}
		check(world.flora.collect(stick) == "Graveto" and world.flora.collect(stick).is_empty(), "stick gives exactly one collectible graveto (A5 kindling resource)")
	else:
		check(false, "stick fixture placed")
	var tasks := {}
	var residents: Array = world.society.people
	campaign.camps[residents[0].camp].water = 4
	campaign.camps[residents[0].camp].food = 4
	residents[0].thirst = 95.0
	residents[1].hunger = 87.0
	residents[1].thirst = 0.0
	residents[2].energy = 20.0
	for i in range(3):
		var decision: Dictionary = campaign.decide(residents[i],world.society,13.0,Vector3.INF,0.0)
		tasks[decision.task] = true
	check(tasks.size() == 3, "neighbors choose distinct responses to thirst, hunger and exhaustion")
	world.set_physics_process(true)
	for i in range(9):
		await physics_frame
	check(world.world_time > 0.0, "world continues simulating through regular physics ticks")
	print("SURVIVAL AND WORKSHOP: ", failures, " failures")
	quit(failures)
