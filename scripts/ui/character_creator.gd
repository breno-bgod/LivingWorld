extends VBoxContainer

const Profile = preload("res://scripts/life/player_profile.gd")
const Preview = preload("res://scripts/ui/character_preview.gd")
const Races = preload("res://scripts/life/races.gd")
signal completed(profile: Dictionary)

var profile := Profile.blank()
var name_input: LineEdit
var rank_labels := {}
var rank_buttons := {}
var points_label: Label
var summary: Label
var origin_text: Label
var race_text: Label
var preview_panel: Preview
var preview: Node3D:
	get: return preview_panel.actor
var preview_pending := false

func _ready() -> void:
	add_theme_constant_override("separation", 10)
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 16)
	add_child(layout)
	preview_panel = Preview.new()
	layout.add_child(preview_panel)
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
	# Fase 13: escolha da raça antes da origem — muda proporções na
	# prévia e os modificadores de corpo/conhecimento.
	var race_labels: Array = []
	for race_id in Races.IDS:
		race_labels.append(Races.label_of(race_id))
	option(identity, "Raça", "race", race_labels)
	race_text = Label.new()
	race_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	identity.add_child(race_text)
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
		if key in ["race","body","cut","hair","skin","style","shirt"] and not preview_pending:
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
	race_text.text = Races.describe(Races.id_at(int(profile.get("race", 0))))
	var points := remaining()
	points_label.text = "%d pontos disponíveis · máximo de %d por habilidade" % [points,Profile.LIMIT]
	for key in rank_labels:
		var rank: int = profile.skills[key]
		rank_labels[key].text = str(rank)
		rank_buttons[key][0].disabled = rank == 0
		rank_buttons[key][1].disabled = rank == Profile.LIMIT or points == 0
	summary.text = "%s · %s · %s · %s" % [profile.name, Races.label_of(Races.id_at(int(profile.get("race", 0)))), Profile.ORIGINS[profile.origin],Profile.AMBITIONS[profile.ambition]]

func submit() -> void:
	profile.name = profile.name.strip_edges()
	if not Profile.valid(profile):
		summary.text = "Dê um nome ao seu personagem."
		name_input.grab_focus()
		return
	completed.emit(profile.duplicate(true))

func refresh_model() -> void:
	preview_pending = false
	preview_panel.show_character(profile)
