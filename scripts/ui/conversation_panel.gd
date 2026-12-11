extends PanelContainer

const Art = preload("res://scripts/ui/kenney_theme.gd")
const Talk = preload("res://scripts/life/conversation.gd")
var game
var target: Dictionary
var name_label: Label
var answer_label: Label

func setup(world, hud: Control) -> void:
	game = world
	hud.add_child(self)
	add_theme_stylebox_override("panel", Art.panel(16, true))
	set_anchors_and_offsets_preset(PRESET_CENTER)
	hud.resized.connect(fit)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	name_label = hud.text_label("", 26, hud.PAPER, true)
	name_label.size_flags_horizontal = SIZE_EXPAND_FILL
	header.add_child(name_label)
	hud.small_button(header, "Encerrar", close)
	answer_label = hud.text_label("", 18, hud.PAPER)
	answer_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	answer_label.custom_minimum_size.y = 62
	column.add_child(answer_label)
	column.add_child(HSeparator.new())
	var choices := GridContainer.new()
	choices.columns = 2
	column.add_child(choices)
	for topic in Talk.OPTIONS:
		var button: Button = hud.small_button(choices, Talk.OPTIONS[topic], choose.bind(topic))
		button.custom_minimum_size.y = 44
		button.size_flags_horizontal = SIZE_EXPAND_FILL
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hide()
	fit()

func fit() -> void:
	var width := minf(650.0, get_parent().size.x-28.0)
	offset_left = -width*.5
	offset_right = width*.5
	offset_top = -157
	offset_bottom = 157

func open(resident: Dictionary) -> void:
	target = resident
	name_label.text = resident.person.name
	answer_label.text = Talk.opening(resident.person)
	show()

func choose(topic: String) -> void:
	if not visible or target.is_empty():
		return
	answer_label.text = Talk.answer(target.person, target.people, topic, game.day, target.community, game.character_profile)

func close() -> void:
	target = {}
	hide()
