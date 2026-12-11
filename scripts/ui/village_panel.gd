extends PanelContainer

const KenneyTheme = preload("res://scripts/ui/kenney_theme.gd")
const Icon = preload("res://scripts/ui/hud_icon.gd")
const FarmCycle = preload("res://scripts/farm_cycle.gd")
const Fish = preload("res://scripts/fish_ecology.gd")
const Flora = preload("res://scripts/flora.gd")
const Geo = preload("res://scripts/geometry.gd")
const SocialMemory = preload("res://scripts/social_memory.gd")
const Finance = preload("res://scripts/economy/finance.gd")
var game
var hud
var tabs: TabContainer
var pages: Array[VBoxContainer] = []
var scrolls: Array[ScrollContainer] = []
var metrics: Array[Label] = []
var result: Label
var title: Label

func setup(world, owner_ui) -> void:
	game = world
	hud = owner_ui
	set_anchors_and_offsets_preset(PRESET_CENTER)
	offset_left = -354
	offset_right = 354
	set_anchor_and_offset(SIDE_TOP, .09, 0)
	set_anchor_and_offset(SIDE_BOTTOM, .91, 0)
	add_theme_stylebox_override("panel", KenneyTheme.panel(18, true))
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 11)
	add_child(content)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	content.add_child(header)
	var emblem := Icon.new()
	emblem.setup("village", 33, hud.GOLD)
	emblem.size_flags_vertical = SIZE_SHRINK_CENTER
	header.add_child(emblem)
	title = hud.text_label("Vila inicial", 28, hud.PAPER, true)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	header.add_child(title)
	var close: Button = hud.small_button(header, "Voltar  Esc", game.toggle_village)
	close.size_flags_vertical = SIZE_SHRINK_CENTER
	var overview := HBoxContainer.new()
	overview.add_theme_constant_override("separation", 8)
	content.add_child(overview)
	for pair in [["people","Moradores"], ["food","Comida"], ["board","Toras / tábuas"], ["coin","Suas moedas"]]:
		add_metric(overview, pair[0], pair[1])

	tabs = TabContainer.new()
	tabs.size_flags_vertical = SIZE_EXPAND_FILL
	content.add_child(tabs)
	for page in ["Resumo", "Obras", "Moradores", "Estoque e trocas"]:
		var scroll := ScrollContainer.new()
		scroll.name = page
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		tabs.add_child(scroll)
		scrolls.append(scroll)
		var box := VBoxContainer.new()
		box.size_flags_horizontal = SIZE_EXPAND_FILL
		box.add_theme_constant_override("separation", 7)
		scroll.add_child(box)
		pages.append(box)
	result = hud.text_label("", 14, hud.GOLD)
	result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result.hide()
	content.add_child(result)
	hide()

func add_metric(parent: HBoxContainer, glyph: String, caption: String) -> void:
	var tile := PanelContainer.new()
	tile.size_flags_horizontal = SIZE_EXPAND_FILL
	tile.add_theme_stylebox_override("panel", KenneyTheme.surface(8))
	parent.add_child(tile)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	tile.add_child(row)
	var icon := Icon.new()
	icon.setup(glyph, 22, hud.GOLD)
	icon.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(icon)
	var labels := VBoxContainer.new()
	labels.add_theme_constant_override("separation", 0)
	row.add_child(labels)
	labels.add_child(hud.text_label(caption, 11, hud.MUTED))
	var number: Label = hud.text_label("", 19, hud.PAPER, true)
	metrics.append(number)
	labels.add_child(number)

func open() -> void:
	result.hide()
	result.text = ""
	refresh()
	show()

func refresh() -> void:
	var focus := get_viewport().gui_get_focus_owner()
	var focus_key := str(focus.get_meta("village_action", "")) if is_instance_valid(focus) else ""
	var offsets: Array[int] = []
	for i in pages.size():
		offsets.append(scrolls[i].scroll_vertical)
		for old in pages[i].get_children():
			pages[i].remove_child(old)
			old.queue_free()
	var society = game.society
	var state = society.sandbox
	var person: Dictionary = state.nearest_person(game.player.position)
	var house: Node3D = state.nearest_house(game.player.position)
	metrics[0].text = str(society.people.filter(func(p): return p.alive).size())
	metrics[1].text = str(floori(society.food) + society.economy.farm.preserved)
	metrics[2].text = "%d / %d" % [society.timber, society.economy.planks]
	metrics[3].text = str(state.coins)
	add_overview(pages[0])
	add_building(pages[1], house, person)
	add_residents(pages[2], person)
	add_trade(pages[3])
	for i in offsets.size():
		scrolls[i].set_deferred("scroll_vertical", offsets[i])
	if not focus_key.is_empty():
		for child in pages[tabs.current_tab].get_children():
			if child.get_meta("village_action", "") == focus_key:
				child.call_deferred("grab_focus")
				break

func heading(page: VBoxContainer, name: String) -> void:
	page.add_child(hud.text_label(name, 19, hud.PAPER, true))

func details(page: VBoxContainer, lines: Array[String]) -> void:
	var text: Label = hud.text_label("\n".join(lines), 14, hud.MUTED)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(text)

func action(page: VBoxContainer, label: String, callback: Callable) -> void:
	var button: Button = hud.small_button(page, label, func():
		result.text = str(callback.call())
		result.visible = not result.text.is_empty()
		refresh()
	)
	button.custom_minimum_size.y = 39
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.set_meta("village_action", label)

func add_overview(page: VBoxContainer) -> void:
	var society = game.society
	var village = society.sandbox
	heading(page, "Acontecendo na vila")
	var lines: Array[String] = []
	if not str(village.news).is_empty():
		lines.append(str(village.news))
	lines.append("Água %.0f  ·  Peixes %d  ·  Alimentos frescos %d  ·  Conservas %d" % [society.water, society.community_fish, floori(society.food), society.economy.farm.preserved])
	lines.append("Reputação   Ajuda %d  ·  Intimidação %d" % [village.generosity, village.intimidation])
	if village.leader >= 0: lines.append("Liderança: " + society.people[village.leader].name)
	if village.rival >= 0: lines.append("Rival: " + society.people[village.rival].name)
	if village.partner >= 0: lines.append("Seu par: " + society.people[village.partner].name)
	if not game.discoveries.is_empty(): lines.append("Lugares descobertos: " + ", ".join(game.discoveries))
	details(page, lines)
	if society.economy.nearby(game.player.position, society.center, 16.0):
		heading(page, "Conselho")
		details(page, [society.council.report])
		if society.council.vote_day >= 0:
			details(page, ["Votação marcada para o dia %d." % (society.council.vote_day + 1)])
		else:
			action(page, "Propor conservas", society.council.propose.bind("food", game.day))
			action(page, "Propor prioridade às moradias", society.council.propose.bind("homes", game.day))
	var remote: Dictionary = game.continent.nearby(game.player.position)
	if not remote.is_empty():
		action(page, "Conhecer " + str(remote.name), game.show_remote_region.bind(remote.id))

func add_building(page: VBoxContainer, house: Node3D, person: Dictionary) -> void:
	var society = game.society
	var village = society.sandbox
	heading(page, "Obras da vila")
	if society.sites.is_empty():
		details(page, ["Nenhuma obra em andamento."])
	else:
		for site in society.sites:
			var project: Node3D = site.house
			details(page, ["%s · %s" % [project.get_meta("style"), site.marker.text]])
	for variant in Geo.HOUSE_STYLES.size():
		action(page, "Encomendar %s · %d tábuas" % [Geo.HOUSE_STYLES[variant], village.BUILD_BOARDS], village.build.bind(game.player.position, variant))
	if not is_instance_valid(house):
		return
	heading(page, "Casa próxima")
	var lines: Array[String] = ["%s · qualidade %d%%" % [house.get_meta("style", "Casa"), roundi(house.get_meta("build_quality", 70.0))]]
	var owner: int = house.get_meta("owner_id", -1)
	if owner >= 0: lines.append("Proprietário: " + str(society.people[owner].name))
	if house.get_meta("player_owned", false):
		var tenant: int = house.get_meta("tenant", -1)
		if tenant >= 0: lines.append("Inquilino: " + str(society.people[tenant].name))
		details(page, lines)
		action(page, "Ajustar aluguel · %d moedas/dia" % house.get_meta("rent_rate", village.RENT), village.cycle_rent.bind(house))
		action(page, "Morar nesta casa", village.settle.bind(house))
		if not person.is_empty():
			action(page, "Alugar à família próxima", village.rent.bind(house, person))
		if house.get_meta("player_home", false):
			action(page, "Descansar até amanhã", game.rest_at_home.bind(house))
			if village.partner >= 0:
				action(page, "Adotar uma criança", village.adopt.bind(house))
	else:
		details(page, lines)
		action(page, "Comprar casa · %d moedas" % village.HOUSE_PRICE, village.buy.bind(house))

func add_residents(page: VBoxContainer, person: Dictionary) -> void:
	if person.is_empty():
		details(page, ["Aproxime-se de um morador para interagir."])
		return
	var society = game.society
	var village = society.sandbox
	heading(page, str(person.name))
	details(page, ["%d anos  ·  %s  ·  Confiança %d" % [floori(person.age), person.career.capitalize(), person.get("player_trust", 0)]])
	action(page, "Conversar", village.talk.bind(person))
	if person.age >= 18:
		action(page, "Convidar para um encontro", village.flirt.bind(person))
		action(page, "Ameaçar", village.threaten.bind(person))
	if person.career == "desempregado":
		action(page, "Oferecer emprego · 8 moedas", village.hire.bind(person))
	var life: Dictionary = person.get("life", {})
	if not life.is_empty():
		action(page, "Conhecer história e objetivos", game.show_life_profile.bind(person))
	var lines: Array[String] = [person.get("decision_reason","Ainda estou decidindo o que fazer."),"Fome %d%%  ·  Energia %d%%" % [roundi(person.hunger),roundi(person.energy)], Finance.summary(person)]
	if not life.is_empty():
		lines.append("Social %d%%  ·  Lazer %d%%  ·  Estresse %d%%" % [roundi(life.social),roundi(life.leisure),roundi(life.stress)])
	if person.partner >= 0: lines.append("Par: " + society.people[person.partner].name)
	var relatives: Array[String] = []
	for parent in person.parents:
		if parent >= 0: relatives.append(society.people[parent].name)
	if not relatives.is_empty(): lines.append("Pais: " + ", ".join(relatives))
	var mentor: int = person.get("mentor", -1)
	if mentor >= 0: lines.append("Aprendiz de %s · %d dias" % [society.people[mentor].name, person.apprentice_days])
	var skills: Array[String] = []
	for skill in person.get("trade_skills", {}):
		skills.append("%s %d" % [skill.capitalize(), roundi(person.trade_skills[skill])])
	if not skills.is_empty(): lines.append("Ofícios: " + " · ".join(skills))
	details(page, lines)
	var memories: Array[String] = []
	for experience in person.get("experiences", []).slice(-4):
		memories.append(SocialMemory.describe(experience, society.people))
	for memory in person.memory.slice(-3):
		memories.append(memory)
	if not memories.is_empty():
		heading(page, "Lembranças")
		details(page, memories)

func add_trade(page: VBoxContainer) -> void:
	var society = game.society
	var economy = society.economy
	var player = game.player
	var bag: Dictionary = game.bag
	var salina = game.salina
	heading(page, "Recursos e entregas")
	details(page, ["Madeira na mochila: %d  ·  Sal no celeiro: %d" % [bag.get("Madeira", 0), economy.farm.salt], salina.directions(player.position)])
	action(page, "Economia da vila · preços e negócios", game.show_economy_report)
	if economy.nearby(player.position, economy.depot_position):
		action(page, "Entregar tora ao depósito", game.deliver_wood)
	if economy.nearby(player.position, economy.granary_position):
		action(page, "Conservar 4 porções com sal", economy.farm.conserve.bind(economy, bag))
		if int(bag.get("Sal", 0)) > 0:
			action(page, "Doar 1 sal ao celeiro", game.donate_salt)
		if Flora.FRUITS.keys().any(func(crop): return int(bag.get(crop, 0)) > 0):
			action(page, "Entregar frutas ao celeiro", game.deliver_fruit)
		if Fish.SPECIES.any(func(fish): return int(bag.get(fish, 0)) > 0):
			action(page, "Entregar peixes ao celeiro", game.donate_fish)
	else:
		details(page, ["Aproxime-se do celeiro para entregar alimento ou sal."])
	if economy.nearby(player.position, economy.field_position):
		heading(page, "Plantio")
		details(page, [economy.field_label()])
		for crop in FarmCycle.CROPS:
			if economy.farm.suitability(crop, game.day):
				action(page, "Escolher plantio: " + crop, economy.farm.choose.bind(crop, game.day))
	if salina.nearby(player.position):
		heading(page, "Posto da salina")
		action(page, "Comprar sal · 3 moedas", salina.buy_salt.bind(bag, society.sandbox, player.position))
		action(page, "Vender tora · 6 moedas", salina.sell_log.bind(bag, society.sandbox, player.position))
