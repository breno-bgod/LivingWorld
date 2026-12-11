extends SceneTree

const Talk = preload("res://scripts/life/conversation.gd")
const WorldSave = preload("res://scripts/world_save.gd")
const MobileStick = preload("res://scripts/ui/mobile_stick.gd")
const MobileAction = preload("res://scripts/ui/mobile_action.gd")

func _initialize() -> void:
	run.call_deferred()

func verify(condition: bool, message: String) -> bool:
	if not condition:
		printerr("FAIL: " + message)
		quit(1)
	return condition

func run() -> void:
	WorldSave.next_campaign_seed = 143576
	change_scene_to_file("res://Main.tscn")
	await scene_changed
	await process_frame
	var world = current_scene
	world.set_physics_process(false)
	var camp_system = world.campaign
	if not verify(camp_system != null and camp_system.player_camp == -1 and camp_system.camps.size() >= 4, "unallied campaign has camps"):
		return
	var region_count: int = world.continent.regions.size()
	if not verify(region_count >= 2, "remote communities populated"):
		return
	var travelers := 0
	for region in world.continent.regions.values():
		travelers += region.people.filter(func(p): return p.has("wild_home")).size()
	if not verify(travelers > 0, "lone travelers beyond starting area"):
		return

	var npc: Dictionary = world.society.people[0]
	world.player.position = npc.actor.position + Vector3(.7, 0, 0)
	if not verify(world.interaction_hint().get("kind") == "talk" and world.try_conversation(), "proximity exposes actual dialogue panel"):
		return
	var panel = world.expedition_ui.conversation
	panel.choose("past")
	if not verify("conhecermos" in panel.answer_label.text, "stranger keeps personal history private"):
		return
	panel.choose("greet")
	panel.choose("work")
	var trust: int = npc.player_trust
	panel.choose("greet")
	if not verify(npc.player_trust == trust and trust >= 7, "positive trust and same-day duplicate protection"):
		return
	panel.choose("pressure")
	if not verify(npc.player_trust < trust, "hostile response reduces trust"):
		return
	panel.close()

	var natural_hunt := false
	var natural_cook := false
	for i in range(20):
		world.advance_day()
		natural_hunt = natural_hunt or camp_system.journal.any(func(e): return e.type == "caça")
		natural_cook = natural_cook or camp_system.journal.any(func(e): return e.type == "refeição")
	var shelters: int = camp_system.works.records.filter(func(w): return w.kind == "shelter" and w.complete).size()
	var fires: int = camp_system.works.records.filter(func(w): return w.kind == "fire" and w.complete).size()
	var regional_fires: int = world.continent.regions.values().filter(func(r): return r.get("hearth",false)).size()
	var lone_shelters := 0
	for region in world.continent.regions.values():
		lone_shelters += region.people.filter(func(p): return p.get("wilderness",{}).get("shelter",false)).size()
	print("NPC progression: shelters=", shelters, " fires=", fires, " regional_fires=",regional_fires," lone_shelters=",lone_shelters)
	if not verify(shelters > 0 and fires > 0 and regional_fires > 0 and lone_shelters > 0 and camp_system.player_camp == -1, "camp and remote settlement progress without player supplies"):
		return

	if not verify(natural_hunt and natural_cook, "wildlife was hunted and used to prepare meals without player intervention"):
		return

	var region: Dictionary = world.continent.regions.values()[0]
	var arrival: Vector2 = region.center
	world.player.position = Vector3(arrival.x,world.terrain.height(arrival.x,arrival.y),arrival.y)
	world.continent.visuals.refresh_clock = 1.0
	world.continent.tick(world.player.position,.4,false,10.0,.9)
	var resident_sprites: Dictionary = world.continent.visuals.active.get(region.id,{}).get("sprites",{})
	if not verify(not resident_sprites.is_empty(), "a distant region streams its inhabitants"):
		return
	var visitor: Node3D = resident_sprites.values()[0]
	world.player.position = visitor.global_position
	var remote: Dictionary = world.nearest_speaker()
	if not verify(not remote.is_empty() and remote.community == region.name, "remote resident can be approached and spoken to"):
		return
	Talk.change(remote.person, 23, world.day)
	var result: String = Talk.answer(remote.person, remote.people, "past", world.day, remote.community)
	if not verify(result != "Talvez eu te conte quando nos conhecermos melhor.", "trusted traveler can reveal an origin"):
		return
	var saved: Dictionary = WorldSave.snapshot(world)
	if not verify(WorldSave.valid(saved), "new state is valid for saving") or not verify(saved.continent.regions[region.id].people[remote.person.id].player_trust >= 23, "remote trust is included in the save"):
		return
	var slot := "user://frontier-regression-%d.save" % Time.get_ticks_usec()
	var wrote := WorldSave.SaveFile.write(saved, slot)
	if not verify(wrote == OK, "campaign snapshot can be written"):
		return
	var loaded: Dictionary = WorldSave.read(slot)
	DirAccess.remove_absolute(slot)
	if not verify(not loaded.is_empty() and loaded.data.continent.regions[region.id].people[remote.person.id].player_trust >= 23,
			"trust survives writing and reading a save"):
		return
	var old_camps: Dictionary = saved.frontier.duplicate(true)
	for old in old_camps.camps:
		old.erase("raw_food")
		old.erase("last_hunt")
	if not verify(camp_system.valid(old_camps), "old campaign saves remain readable"):
		return

	var stick := MobileStick.new()
	root.add_child(stick)
	stick.position = Vector2(20,20)
	stick.size = Vector2(140,140)
	stick.knob = Panel.new()
	stick.add_child(stick.knob)
	stick.knob.size = Vector2(42,42)
	stick.moved.connect(func(direction): world.input_vector = direction)
	var jump := MobileAction.new()
	root.add_child(jump)
	jump.position = Vector2(245,20)
	jump.size = Vector2(120,52)
	var taps := [0]
	jump.pressed.connect(func(): taps[0] += 1)
	var first := touch(0, Vector2(138,90), true)
	stick._input(first)
	var second := touch(1, Vector2(275,42), true)
	jump._input(second)
	jump._input(touch(1, Vector2(275,42), false))
	if not verify(world.input_vector.x > .6 and taps[0] == 1 and stick.finger == 0, "second finger activates an action while first finger moves"):
		return
	stick._input(touch(0, Vector2(650,600), false))
	if not verify(world.input_vector == Vector2.ZERO and stick.finger == -1, "release outside the joystick stops movement"):
		return
	print("PASS: unallied simulation, remote residents, hunting and cooking, dialogue persistence and mobile multitouch")
	quit(0)

func touch(index: int, point: Vector2, down: bool) -> InputEventScreenTouch:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = down
	return event
