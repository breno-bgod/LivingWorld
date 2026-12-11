extends SceneTree

const Save = preload("res://scripts/world_save.gd")
const Items = preload("res://scripts/inventory/item_catalog.gd")

const SET := ["Casaco de trilha","Calças de campo","Capacete de couro","Luvas de linho","Botas altas","Armadura de couro","Escudo de madeira","Espada curta"]
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(result: bool, message: String) -> void:
	if not result:
		failures += 1
		printerr("FAIL: "+message)

func run() -> void:
	Save.next_campaign_seed = 143576
	change_scene_to_file("res://Main.tscn")
	await scene_changed
	await process_frame
	var game = current_scene
	game.set_physics_process(false)
	var visual = game.player.skinned
	var original_skeleton: Skeleton3D = visual.skeleton
	game.bag = {"Erva":40,"Couro":40,"Ferramentas":8,"Madeira":40,"Pedra":20}
	check("bancada" in game.craft_inventory_item("Capacete de couro"), "headgear requires a workbench")
	var point := Vector2(game.player.position.x,game.player.position.z)
	var bench: Dictionary = game.campaign.works.order("bench",point,point,-1,0,true)
	game.campaign.works.advance(bench,10.0)
	for item in SET:
		check(Items.group(item) == "Equipamento", item+" is listed under equipment")
		check(game.craft_inventory_item(item).begins_with("Fabricado"), item+" craft")
		var old: Array = visual.model.mesh.surface_get_arrays(0)
		check(game.use_inventory_item(item).begins_with("Equipado"), item+" equips")
		if Items.EQUIPMENT[item].slot in Items.GARMENT_SLOTS:
			var new: Array = visual.model.mesh.surface_get_arrays(0)
			check(old[Mesh.ARRAY_VERTEX] != new[Mesh.ARRAY_VERTEX] or old[Mesh.ARRAY_COLOR] != new[Mesh.ARRAY_COLOR],
				item+" modifies the rendered player mesh")
	check(game.loadout.equipped.size() == Items.GEAR_SLOTS.size() and game.player.skinned.skeleton == original_skeleton,
		"all eight slots equip independently without rebuilding the skeleton")
	check(is_instance_valid(visual.carried_shield) and is_instance_valid(visual.carried_hand), "sword and shield remain visible")
	check(game.loadout.protection(game.bag) > .55 and game.loadout.protection(game.bag) <= .75, "mixed armor contributes protection")
	game.player.animate(.16,.24,false)
	check(game.player.skinned.skeleton == original_skeleton, "gear stays on the walking rig")

	check(game.craft_inventory_item("Capuz de linho").begins_with("Fabricado"), "alternate headgear craft")
	var before: Dictionary = game.loadout.equipped.duplicate()
	var helmet_mesh: Mesh = visual.model.mesh
	game.toggle_backpack()
	var backpack = game.expedition_ui.backpack
	backpack.select_tab("Equipamento")
	backpack.on_card_action("Capuz de linho",false)
	backpack.select_tab("Equipados")
	before.head = "Capuz de linho"
	check(game.loadout.equipped == before and visual.model.mesh != helmet_mesh, "backpack switches only the head slot")
	check(backpack.grid.get_child_count() == 8 and backpack.preview.actor.model.mesh == visual.model.mesh, "wardrobe tab shows eight slots and mirrors the current mesh")
	var capture := OS.get_environment("LW_GEAR_SCREENSHOT")
	if not capture.is_empty() and DisplayServer.get_name() != "headless":
		for frame in range(5):
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(capture)
	backpack.on_card_action("Capuz de linho",false)
	check(not game.loadout.equipped.has("head") and game.bag["Capuz de linho"] == 1, "unequipping leaves the item in the bag")
	game.use_inventory_item("Capacete de couro")
	game.toggle_backpack()
	var mixed: Dictionary = game.loadout.equipped.duplicate()
	var saved := Save.snapshot(game)
	var slot := "user://wardrobe-regression-%d.save" % Time.get_ticks_usec()
	check(Save.valid(saved) and Save.SaveFile.write(saved,slot) == OK, "mixed set can be saved")
	var loaded := Save.read(slot)
	DirAccess.remove_absolute(slot)
	check(not loaded.is_empty(), "mixed set can be read")
	if not loaded.is_empty():
		Save.pending = loaded
		reload_current_scene()
		await scene_changed
		await process_frame
		game = current_scene
		check(game.loadout.equipped == mixed and "Capacete de couro" in game.player.skinned.mesh_key,
			"load restores the active slots and visible pieces")
	print("WARDROBE: ",failures," failures")
	quit(failures)
