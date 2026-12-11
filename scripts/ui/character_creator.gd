extends VBoxContainer

const Profile = preload("res://scripts/life/player_profile.gd")
const Visual = preload("res://scripts/animation/rpg_actor_visual.gd")
signal completed(profile: Dictionary)

var profile := Profile.blank()
var name_input: LineEdit
var rank_labels := {}
var rank_buttons := {}
var points_label: Label
var summary: Label
var origin_text: Label
var preview_stage: Node3D
var preview: Node3D
var preview_pending := false
var preview_turn := 0.0

func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 16)
	add_child(layout)
	build_preview(layout)
	var tabs := TabContainer.new()
	tabs.size_flags_horizontal = SIZE_EXPAND_FILL
	tabs.custom_minimum_size.y = 354
	layout.add_child(tabs)
	var identity := page(tabs, "Identidade")
	name_input = LineEdit.new()
	name_input.placeholder_text = "Nome do personagem"
	name_input.max_length = 28
	name_input.text = profile.name
	name_input.text_changed.connect(func(value: String):
		profile.name = value
		refresh())
	row(identity, "Nome", name_input)
	option(identity, "Origem", "origin", Profile.ORIGINS)
	origin_text = Label.new()
	origin_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	identity.add_child(origin_text)
	option(identity, "Temperamento", "temperament", Profile.TEMPERAMENTS)
	option(identity, "Ambição", "ambition", Profile.AMBITIONS)
	var backstory := LineEdit.new()
	backstory.max_length = 160
	backstory.placeholder_text = "Uma lembrança ou motivo para começar de novo"
	backstory.text_changed.connect(func(value: String): profile.biography = value.strip_edges())
	row(identity, "Passado pessoal", backstory)

	var looks := page(tabs, "Aparência")
	option(looks, "Corpo", "body", ["Ombros largos", "Ombros estreitos"])
	option(looks, "Cabelo", "cut", Profile.CUTS)
	option(looks, "Cor do cabelo", "hair", ["Castanho", "Preto", "Ruivo", "Dourado", "Grisalho"])
	option(looks, "Tom de pele", "skin", ["Claro", "Dourado", "Bronze", "Castanho", "Escuro"])
	option(looks, "Roupa", "style", Profile.STYLES)
	option(looks, "Cor da roupa", "shirt", ["Azul", "Verde", "Vinho", "Terra", "Lilás"])

	var skills := page(tabs, "Habilidades")
	points_label = Label.new()
	skills.add_child(points_label)
	for key in Profile.ATTRIBUTES:
		var attribute := HBoxContainer.new()
		skills.add_child(attribute)
		var text := Label.new()
		text.text = Profile.ATTRIBUTES[key]+" · "+Profile.SKILL_LINES[key]
		text.size_flags_horizontal = SIZE_EXPAND_FILL
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		attribute.add_child(text)
		var minus := action(attribute, "−", change_rank.bind(key, -1))
		var rank := Label.new()
		rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rank.custom_minimum_size.x = 26
		attribute.add_child(rank)
		var plus := action(attribute, "+", change_rank.bind(key, 1))
		rank_labels[key] = rank
		rank_buttons[key] = [minus,plus]

	var footer := HBoxContainer.new()
	add_child(footer)
	summary = Label.new()
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.size_flags_horizontal = SIZE_EXPAND_FILL
	footer.add_child(summary)
	action(footer, "Iniciar jornada", submit)
	refresh()
	refresh_model()

func page(tabs: TabContainer, caption: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = caption
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(column)
	return column

func row(parent: Control, caption: String, field: Control) -> void:
	var line := HBoxContainer.new()
	parent.add_child(line)
	var label := Label.new()
	label.text = caption
	label.custom_minimum_size.x = 128
	line.add_child(label)
	field.size_flags_horizontal = SIZE_EXPAND_FILL
	field.custom_minimum_size.y = 34
	line.add_child(field)

func option(parent: Control, caption: String, key: String, values: Array) -> void:
	var select := OptionButton.new()
	for value in values:
		select.add_item(value)
	select.select(profile[key])
	select.item_selected.connect(func(index: int):
		profile[key] = index
		refresh()
		if key in ["body","cut","hair","skin","style","shirt"] and not preview_pending:
			preview_pending = true
			refresh_model.call_deferred())
	row(parent, caption, select)

func action(parent: Control, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 36
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func remaining() -> int:
	var points := Profile.POINTS
	for value in profile.skills.values():
		points -= value
	return points

func change_rank(key: String, change: int) -> void:
	var rank: int = profile.skills[key]+change
	if rank < 0 or rank > Profile.LIMIT or (change > 0 and remaining() <= 0):
		return
	profile.skills[key] = rank
	refresh()

func refresh() -> void:
	if not is_instance_valid(summary):
		return
	origin_text.text = Profile.ORIGIN_LINES[profile.origin]
	var points := remaining()
	points_label.text = "%d pontos disponíveis · máximo de %d por habilidade" % [points,Profile.LIMIT]
	for key in rank_labels:
		var rank: int = profile.skills[key]
		rank_labels[key].text = str(rank)
		rank_buttons[key][0].disabled = rank == 0
		rank_buttons[key][1].disabled = rank == Profile.LIMIT or points == 0
	summary.text = "%s · %s · %s" % [profile.name, Profile.ORIGINS[profile.origin],Profile.AMBITIONS[profile.ambition]]

func submit() -> void:
	profile.name = profile.name.strip_edges()
	if not Profile.valid(profile):
		summary.text = "Dê um nome ao seu personagem."
		name_input.grab_focus()
		return
	completed.emit(profile.duplicate(true))

func build_preview(parent: Control) -> void:
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = 220
	parent.add_child(column)
	var surface := SubViewportContainer.new()
	surface.custom_minimum_size = Vector2(220,292)
	surface.stretch = true
	column.add_child(surface)
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.size = Vector2i(220,292)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	surface.visibility_changed.connect(func():
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if surface.is_visible_in_tree() else SubViewport.UPDATE_DISABLED)
	surface.add_child(viewport)
	preview_stage = Node3D.new()
	viewport.add_child(preview_stage)
	var atmosphere := WorldEnvironment.new()
	atmosphere.environment = Environment.new()
	atmosphere.environment.background_mode = Environment.BG_COLOR
	atmosphere.environment.background_color = Color("#493d32")
	atmosphere.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	atmosphere.environment.ambient_light_color = Color("#f7e3ca")
	atmosphere.environment.ambient_light_energy = .55
	preview_stage.add_child(atmosphere)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38,-24,0)
	sun.light_energy = .8
	preview_stage.add_child(sun)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 2.16
	camera.position = Vector3(.20,1.12,-4.0)
	preview_stage.add_child(camera)
	camera.look_at(Vector3(0,.88,0))
	camera.current = true
	action(column, "Girar personagem", func():
		preview_turn += PI*.25
		if is_instance_valid(preview):
			preview.rotation.y = preview_turn)

func refresh_model() -> void:
	preview_pending = false
	if is_instance_valid(preview):
		preview_stage.remove_child(preview)
		preview.queue_free()
	preview = Visual.new()
	preview_stage.add_child(preview)
	preview.setup(Color(Profile.SHIRTS[profile.shirt]), Color(Profile.SKIN[profile.skin]),
		Color(Profile.HAIR[profile.hair]), Profile.clothing(profile), profile.body, 2, 1.0)
	preview.rotation.y = preview_turn
