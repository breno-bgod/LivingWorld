extends PanelContainer

const KenneyTheme = preload("res://scripts/ui/kenney_theme.gd")
const Works = preload("res://scripts/frontier/works.gd")
var game
var campaign
var hud
var tabs: TabContainer
var ledger: Label
var resident: Label
var diary_text: Label
var work_list: Label
var feedback: Label

func setup(world, ui) -> void:
	game = world
	hud = ui
	campaign = world.campaign
	set_anchors_and_offsets_preset(PRESET_CENTER)
	var root := get_parent() as Control
	root.resized.connect(fit_width)
	fit_width()
	set_anchor_and_offset(SIDE_TOP,.11,0)
	set_anchor_and_offset(SIDE_BOTTOM,.87,0)
	add_theme_stylebox_override("panel", KenneyTheme.panel(18, true))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation",10)
	add_child(column)
	var bar := HBoxContainer.new()
	column.add_child(bar)
	var title: Label = hud.text_label("Campanha",26,hud.PAPER,true)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.add_child(title)
	hud.small_button(bar, "Fechar · Esc", func(): hide())
	column.add_child(HSeparator.new())
	tabs = TabContainer.new()
	tabs.size_flags_vertical = SIZE_EXPAND_FILL
	column.add_child(tabs)

	var projects := page("Obras")
	var icons := {"shelter": "village", "garden": "leaf", "road": "stone", "bridge": "board", "workshop": "axe", "fire": "torch", "bench": "axe", "boat": "fish"}
	for kind in Works.TYPES:
		if kind == "boat":
			continue
		var spec: Dictionary = Works.TYPES[kind]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", KenneyTheme.surface(7))
		projects.add_child(card)
		var row := HBoxContainer.new()
		card.add_child(row)
		hud.make_icon(row, icons[kind], 24, hud.GOLD)
		var cost := PackedStringArray()
		if spec.wood>0: cost.append("%d madeira" % spec.wood)
		if spec.stone>0: cost.append("%d pedra" % spec.stone)
		var text := VBoxContainer.new()
		text.add_theme_constant_override("separation", 0)
		text.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(text)
		text.add_child(hud.text_label(spec.name, 16, hud.PAPER, true))
		text.add_child(hud.text_label(" + ".join(cost), 13, hud.MUTED))
		var mark: Button = hud.small_button(row, "Marcar no terreno", func():
			hide()
			game.status.text = campaign.begin_placement(kind)
		)
		mark.size_flags_vertical = SIZE_SHRINK_CENTER
	work_list = wrapped_label(projects)
	var camp := page("Acampamento e trocas")
	ledger = wrapped_label(camp)
	var actions := GridContainer.new()
	actions.columns = 2
	camp.add_child(actions)
	hud.small_button(actions,"Juntar-se ao grupo / sair",func(): respond(campaign.get_allegiance()))
	hud.small_button(actions,"Descansar até amanhã",func(): respond(campaign.rest()))
	hud.small_button(actions,"Vender um recurso",func(): respond(campaign.player_trade("sell")))
	hud.small_button(actions,"Comprar comida",func(): respond(campaign.player_trade("buy")))
	hud.small_button(actions,"Doar alimento",func(): respond(campaign.player_trade("help")))
	hud.small_button(actions,"Fabricar ferramentas",func(): respond(campaign.craft()))
	resident = wrapped_label(camp)
	var diary := page("Diário")
	diary_text = wrapped_label(diary)
	feedback = hud.text_label("",14,hud.GOLD)
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(feedback)
	feedback.hide()
	hide()

func fit_width() -> void:
	var width := minf(620.0, (get_parent() as Control).size.x-32.0)
	offset_left = -width*.5
	offset_right = width*.5

func page(title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 8)
	scroll.add_child(content)
	return content

func wrapped_label(parent: Control) -> Label:
	var label: Label = hud.text_label("",15,hud.PAPER)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

func open(tab: int) -> void:
	feedback.hide()
	tabs.current_tab = tab
	refresh()
	show()

func respond(message: String) -> void:
	feedback.text = message
	feedback.show()
	refresh()

func refresh() -> void:
	var lines: Array[String] = []
	for work in campaign.works.records.slice(-9):
		var name: String = Works.TYPES[work.kind].name
		if work.complete:
			lines.append(name+" · pronta")
		elif not work.delivered:
			lines.append(name+" · aguardando materiais")
		else:
			lines.append("%s · %d%%" % [name,roundi(100.0*work.work/float(Works.TYPES[work.kind].days))])
	work_list.text = "\n".join(lines) if not lines.is_empty() else "Nenhuma obra marcada. Caminhe até o local para trabalhar depois de entregar os materiais."
	var id: int = campaign.near_camp(campaign.player_point(),12.0)
	if id >= 0:
		var info: Dictionary = campaign.camps[id]
		ledger.text = "%s · %d moradores\nComida %d · Água %d · Madeira %d · Pedra %d · Suas moedas %d" % [
			info.name,campaign.population(game.society,id).size(),info.food,info.water,info.wood,info.stone,game.society.sandbox.coins]
		if not info.danger.is_empty():
			ledger.text += "\nEm dificuldade · "+info.danger
		var profiles: Array[String] = []
		for person in campaign.population(game.society,id):
			var goal: String = preload("res://scripts/life/goals.gd").ambition_name(person)
			profiles.append("%s · %s\n%s" % [person.name,goal,person.get("decision_reason","Observando o terreno.")])
		resident.text = "\n\n".join(profiles)
	else:
		var remote: Dictionary = game.continent.nearby(game.player.position,12.0)
		ledger.text = "%s · Comida %d · Suas moedas %d" % [remote.name,remote.food,game.society.sandbox.coins] if not remote.is_empty() else "Você está viajando · %d moedas" % game.society.sandbox.coins
		resident.text = "Aproxime-se de pessoas para conversar e negociar."
	diary_text.text = campaign.diary()
