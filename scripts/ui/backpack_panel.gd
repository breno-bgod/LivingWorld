extends ColorRect

const KenneyTheme = preload("res://scripts/ui/kenney_theme.gd")
const InvSlot = preload("res://scripts/ui/inventory_slot.gd")
const Items = preload("res://scripts/inventory/item_catalog.gd")
const Loadout = preload("res://scripts/inventory/player_loadout.gd")
const Preview = preload("res://scripts/ui/character_preview.gd")
const TAB_CRAFT := "Fabricar"
const TAB_EQUIPPED := "Equipados"

var hud
var shell: PanelContainer
var scroll: ScrollContainer
var tally: Label
var gear_line: Label
var preview: Preview
var grid: GridContainer
var filter_buttons: Dictionary = {}
var empty: Label
var feedback: Label
var snapshot: Dictionary = {}
var shown_gear: Dictionary = {}
var quick_slots: Array[InvSlot] = []
var tab := "Tudo"

func setup(owner_ui, close: Callable) -> void:
	hud = owner_ui
	color = Color(.061, .045, .028, .78)
	mouse_filter = MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	shell = PanelContainer.new()
	add_child(shell)
	shell.set_anchors_and_offsets_preset(PRESET_CENTER)
	shell.add_theme_stylebox_override("panel", KenneyTheme.panel(17, true))
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 9)
	shell.add_child(content)
	var header := HBoxContainer.new()
	content.add_child(header)
	hud.make_icon(header, "pack", 34, hud.GOLD)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	header.add_child(words)
	words.add_child(hud.text_label("Mochila", 27, hud.PAPER, true))
	tally = hud.text_label("", 13, hud.MUTED)
	words.add_child(tally)
	var done: Button = hud.small_button(header, "Fechar · Esc", close)
	done.size_flags_vertical = SIZE_SHRINK_CENTER

	var filters := HFlowContainer.new()
	filters.add_theme_constant_override("h_separation", 4)
	filters.add_theme_constant_override("v_separation", 4)
	content.add_child(filters)
	var group := ButtonGroup.new()
	for name in Items.CATEGORIES + [TAB_EQUIPPED,TAB_CRAFT]:
		var button: Button = hud.small_button(filters, name, select_tab.bind(name))
		filter_buttons[name] = button
		button.button_group = group
		button.toggle_mode = true
		button.set_pressed_no_signal(name == tab)
	gear_line = hud.text_label("", 13, hud.GOLD)
	gear_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(gear_line)
	content.add_child(HSeparator.new())

	empty = hud.text_label("", 15, hud.MUTED)
	content.add_child(empty)
	feedback = hud.text_label("", 13, hud.GOLD)
	feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(feedback)
	feedback.hide()

	var wardrobe := HBoxContainer.new()
	wardrobe.size_flags_vertical = SIZE_EXPAND_FILL
	wardrobe.add_theme_constant_override("separation",12)
	content.add_child(wardrobe)
	preview = Preview.new()
	preview.hide()
	wardrobe.add_child(preview)
	scroll = ScrollContainer.new()
	scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	wardrobe.add_child(scroll)
	grid = GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 7)
	grid.add_theme_constant_override("v_separation", 7)
	scroll.add_child(grid)

	content.add_child(HSeparator.new())
	content.add_child(hud.text_label("Arraste itens para os atalhos · Botão direito para limpar", 13, hud.MUTED))
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 3)
	content.add_child(bar)
	for index in range(Loadout.SHORTCUTS):
		var button := InvSlot.new()
		bar.add_child(button)
		button.bind_slot(hud, index, "", "", str((index+1)%10), hud.GOLD, Callable(), true)
		quick_slots.append(button)
	resized.connect(layout_panel)
	layout_panel()
	hide()

func select_tab(which: String) -> void:
	tab = which
	filter_buttons[tab].set_pressed_no_signal(true)
	scroll.scroll_vertical = 0
	feedback.hide()
	refresh(hud.game.bag, true)

func refresh_shortcuts() -> void:
	for button in quick_slots:
		button.refresh()

func refresh(bag: Dictionary, force: bool = false) -> void:
	var gear: Dictionary = hud.game.loadout.equipped
	if not force and snapshot == bag and shown_gear == gear and not tally.text.is_empty():
		return
	snapshot = bag.duplicate()
	shown_gear = gear.duplicate()
	for child in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	var entries: Array[String] = []
	var units := 0
	for key in bag:
		if int(bag[key]) > 0:
			units += int(bag[key])
			entries.append(str(key))
	entries.sort()
	tally.text = "%d unidades · %d tipos" % [units, entries.size()]
	gear_line.text = "%d de %d espaços usados · %d%% de proteção em combate" % [
		gear.size(), Items.GEAR_SLOTS.size(), roundi(100.0*hud.game.loadout.protection(bag))]
	preview.visible = tab == TAB_EQUIPPED
	if tab == TAB_EQUIPPED:
		preview.show_character(hud.game.character_profile,gear)
		for slot in Items.GEAR_SLOTS:
			var item := String(gear.get(slot,""))
			if not item.is_empty():
				add_card(item,int(bag.get(item,0)))
				continue
			var placeholder: Label = hud.text_label(Items.GEAR_SLOTS[slot]+" · vazio",13,hud.MUTED)
			placeholder.custom_minimum_size.y = 52
			placeholder.size_flags_horizontal = SIZE_EXPAND_FILL
			grid.add_child(placeholder)
	elif tab == TAB_CRAFT:
		for item in Items.RECIPES:
			add_card(item, 0, recipe_label(item))
		if hud.game.can_trade_inventory():
			var buy: Button = hud.small_button(grid, "Comprar couro · 2 moedas", buy_leather)
			buy.size_flags_horizontal = SIZE_EXPAND_FILL
	else:
		for item in entries:
			if tab == "Tudo" or Items.group(item) == tab:
				add_card(item, int(bag[item]))
	var no_items := grid.get_child_count() == 0
	empty.text = "Sua mochila está vazia. Use Coletar [E]." if tab == "Tudo" else "Nenhum item nessa categoria."
	empty.visible = no_items
	refresh_shortcuts()

func buy_leather() -> void:
	feedback.text = hud.game.buy_inventory_leather()
	feedback.show()
	refresh(hud.game.bag, true)

func recipe_label(item: String) -> String:
	var recipe: Dictionary = Items.RECIPES[item]
	var costs := PackedStringArray()
	for material in recipe.needs:
		costs.append("%d %s" % [recipe.needs[material], material.to_lower()])
	if recipe.get("workshop", false):
		costs.append("oficina")
	return " · ".join(costs)

func layout_panel() -> void:
	var width := minf(size.x-32.0, 880.0)
	var height := minf(size.y-42.0, 585.0)
	shell.offset_left = -width*.5
	shell.offset_right = width*.5
	shell.offset_top = -height*.5
	shell.offset_bottom = height*.5
	grid.columns = 1 if width < 610 else 2

func add_card(item: String, units: int, recipe: String = "") -> void:
	var card := InvSlot.new()
	card.game = hud.game
	card.item_source = item if recipe.is_empty() else ""
	card.tooltip_text = item
	card.custom_minimum_size.y = 52
	card.size_flags_horizontal = SIZE_EXPAND_FILL
	card.focus_mode = Control.FOCUS_NONE
	card.tooltip_text = item if recipe.is_empty() else item+" · "+recipe
	KenneyTheme.action(card, false)
	grid.add_child(card)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.place(row, Control.PRESET_FULL_RECT, Rect2(10, 4, -20, -8), card)
	var texture := Items.icon(item)
	if texture != null:
		var art := TextureRect.new()
		art.texture = texture
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.custom_minimum_size = Vector2(30, 30)
		art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(art)
	else:
		hud.make_icon(row, Items.glyph(item), 25, hud.GOLD)
	var caption := VBoxContainer.new()
	caption.size_flags_horizontal = SIZE_EXPAND_FILL
	caption.size_flags_vertical = SIZE_SHRINK_CENTER
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.add_theme_constant_override("separation", 0)
	row.add_child(caption)
	var item_name: Label = hud.text_label(item, 14, hud.PAPER)
	item_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	caption.add_child(item_name)
	var equipped: bool = hud.game.loadout.has_equipped(item, hud.game.bag)
	if not recipe.is_empty() or Items.EQUIPMENT.has(item):
		var detail: Label = hud.text_label(recipe if not recipe.is_empty() else gear_detail(item,equipped), 11, hud.MUTED)
		detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		caption.add_child(detail)
	var action := ""
	if not recipe.is_empty():
		action = "Fabricar"
	else:
		if tab != TAB_EQUIPPED:
			var amount: Label = hud.text_label(str(units), 14, hud.GOLD)
			row.add_child(amount)
		if Items.is_food(item):
			action = "Beber" if item == "Água" else "Comer"
		elif Items.EQUIPMENT.has(item):
			action = "Guardar" if equipped else "Equipar"
		elif Items.FURNITURE.has(item):
			action = "Posicionar"
	if not action.is_empty():
		var use: Button = hud.small_button(row, action, on_card_action.bind(item, not recipe.is_empty()))
		use.size_flags_vertical = SIZE_SHRINK_CENTER
		use.add_theme_font_size_override("font_size", 12)

func gear_detail(item: String, equipped: bool) -> String:
	var gear: Dictionary = Items.EQUIPMENT[item]
	var detail := String(Items.GEAR_SLOTS[gear.slot])
	if gear.get("armor",0.0) > 0.0:
		detail += " · %d%% proteção" % roundi(gear.armor*100.0)
	return detail+" · Equipado" if equipped and tab != TAB_EQUIPPED else detail

func on_card_action(item: String, crafting: bool) -> void:
	if crafting:
		feedback.text = hud.game.craft_inventory_item(item)
	else:
		feedback.text = hud.game.use_inventory_item(item)
	feedback.show()
	if visible:
		refresh(hud.game.bag, true)
