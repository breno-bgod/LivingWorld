extends SceneTree

const Profile = preload("res://scripts/life/player_profile.gd")
const Save = preload("res://scripts/world_save.gd")
const Talk = preload("res://scripts/life/conversation.gd")
var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, message: String) -> void:
	if not value:
		printerr("FAIL: "+message)
		failures += 1

func run() -> void:
	change_scene_to_file("res://TitleMenu.tscn")
	await scene_changed
	await process_frame
	var menu = current_scene
	menu.saves.clear()
	menu.request_new_campaign()
	var creator = menu.detail_body.get_child(-1)
	check(creator.has_method("change_rank") and is_instance_valid(creator.preview), "title opens the creator and renders a preview")
	creator.profile.name = "Marina do Sal"
	creator.profile.biography = "Quero reconstruir a oficina da minha mãe."
	creator.profile.origin = 1
	creator.profile.temperament = 1
	creator.profile.ambition = 2
	creator.profile.style = 1
	creator.profile.hair = 2
	creator.profile.skin = 3
	creator.change_rank("craft",1)
	creator.change_rank("craft",1)
	creator.change_rank("craft",1)
	creator.change_rank("craft",1)
	creator.change_rank("presence",1)
	creator.change_rank("presence",1)
	creator.change_rank("vigor",1)
	check(creator.remaining() == 0 and creator.profile.skills.craft == 3 and creator.profile.skills.vigor == 0,
		"point budget and rank limit are enforced")
	var selected: Dictionary = creator.profile.duplicate(true)
	creator.refresh_model()
	var preview_mesh: Mesh = creator.preview.model.mesh
	var screenshot := OS.get_environment("LW_CREATOR_SNAPSHOT")
	if not screenshot.is_empty() and DisplayServer.get_name() != "headless":
		for frame in range(5):
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(screenshot)
	creator.submit()
	await scene_changed
	await process_frame
	var game = current_scene
	game.set_physics_process(false)
	check(game.character_profile == selected and game.player.skinned.model.mesh == preview_mesh,
		"the character in the world matches the configured identity and appearance")
	check("reconstruir a oficina" in game.campaign.diary(), "personal backstory appears in the diary")
	check("Viver do meu ofício" in game.campaign.diary(), "ambition appears in the game diary")
	check(game.skill_rank("craft") == 3, "allocated craft skill is active")
	for i in range(8):
		game.record_practice("craft")
	check(game.skill_rank("craft") == 4, "craft improves through practice")
	var artisan := {"career":"artesão", "personality":.5}
	var resident := {"career":"morador", "personality":.5}
	Talk.answer(artisan,[],"introduce",0,"",selected)
	Talk.answer(resident,[],"introduce",0,"",selected)
	var reaction: int = artisan.player_trust
	Talk.answer(artisan,[],"introduce",0,"",selected)
	check(reaction > resident.player_trust and artisan.player_trust == reaction,
		"origins affect different NPCs and introductions can only affect trust once")
	var saved := Save.snapshot(game)
	check(Save.valid(saved) and saved.player.profile == selected and saved.player.practice.craft == 8,
		"identity and advancement are saved")
	var slot := "user://creator-regression-%d.save" % Time.get_ticks_usec()
	check(Save.SaveFile.write(saved,slot) == OK, "saved character writes to disk")
	var entry := Save.read(slot)
	DirAccess.remove_absolute(slot)
	check(not entry.is_empty(), "saved character can be read")
	if not entry.is_empty():
		Save.pending = entry
		reload_current_scene()
		await scene_changed
		await process_frame
		check(current_scene.character_profile == selected and current_scene.skill_rank("craft") == 4,
			"appearance and skill are restored by the normal scene loading path")
	print("CHARACTER CREATOR: ", failures, " failures")
	quit(failures)
