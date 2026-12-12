extends VBoxContainer

const Profile = preload("res://scripts/life/player_profile.gd")
const Races = preload("res://scripts/life/races.gd")
# Fase 15: a prévia usa a fábrica de humanoide primitivo (mesma
# interface do rig antigo). Para voltar ao visual antigo, trocar
# este preload para res://scripts/animation/rpg_actor_visual.gd.
const Visual = preload("res://scripts/animation/primitive_humanoid.gd")
const Art = preload("res://scripts/ui/kenney_theme.gd")

var stage: Node3D
var actor: Visual
var shown_profile: Dictionary = {}
var turn := 0.0

func _ready() -> void:
	custom_minimum_size.x = 220
	var surface := SubViewportContainer.new()
	surface.custom_minimum_size = Vector2(220,270)
	surface.stretch = true
	add_child(surface)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.size = Vector2i(220,270)
	surface.add_child(viewport)
	surface.visibility_changed.connect(func(): update_visibility(viewport))
	update_visibility(viewport)
	stage = Node3D.new()
	viewport.add_child(stage)
	var atmosphere := WorldEnvironment.new()
	atmosphere.environment = Environment.new()
	atmosphere.environment.background_mode = Environment.BG_COLOR
	atmosphere.environment.background_color = Color("#493d32")
	atmosphere.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.environment.ambient_light_color = Color("#f7e3ca")
	atmosphere.environment.ambient_light_energy = .55
	stage.add_child(atmosphere)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38,-24,0)
	sun.light_energy = .8
	stage.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.16
	camera.position = Vector3(.20,1.12,-4.0)
	stage.add_child(camera)
	camera.look_at(Vector3(0,.88,0))
	camera.current = true
	var rotate := Button.new()
	rotate.text = "Girar personagem"
	rotate.custom_minimum_size.y = 34
	add_child(rotate)
	Art.action(rotate,false)
	rotate.pressed.connect(func():
		turn += PI*.25
		if is_instance_valid(actor):
			actor.rotation.y = turn)

func update_visibility(viewport: SubViewport) -> void:
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_visible_in_tree() else SubViewport.UPDATE_DISABLED

func show_character(profile: Dictionary, gear: Dictionary = {}) -> void:
	if not is_instance_valid(actor) or shown_profile != profile:
		shown_profile = profile.duplicate(true)
		if is_instance_valid(actor):
			stage.remove_child(actor)
			actor.queue_free()
		actor = Visual.new()
		stage.add_child(actor)
		actor.setup(Color(Profile.SHIRTS[profile.shirt]), Color(Profile.SKIN[profile.skin]),
			Color(Profile.HAIR[profile.hair]), Profile.clothing(profile), profile.body, 2, 1.0)
		# Fase 13: a prévia mostra as proporções da raça escolhida.
		actor.set_race(Races.id_at(int(profile.get("race", 0))))
		actor.rotation.y = turn
	actor.set_inventory_gear(gear)
