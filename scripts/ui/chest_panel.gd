extends ColorRect

const ThemeArt = preload("res://scripts/ui/kenney_theme.gd")
const Items = preload("res://scripts/inventory/item_catalog.gd")

var hud
var record: Dictionary = {}
var window: PanelContainer
var columns: Array[PanelContainer] = []
var lists: Array[VBoxContainer] = []
var counts: Array[Label] = []
var feedback: Label
var session := 0

func setup(owner_ui) -> void:
	hud = owner_ui
	color = Color(.061, .045, .028, .78)
	mouse_filter = MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	window = PanelContainer.new()
	window.add_theme_stylebox_override("panel", ThemeArt.panel(17, true))
	add_child(window)
	window.set_anchors_and_offsets_preset(PRESET_CENTER)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	window.add_child(content)
	var header := HBoxContainer.new()
	content.add_child(header)
	hud.make_icon(header, "box", 30, hud.GOLD)
	var title: Label = hud.text_label("Baú de madeira", 28, hud.PAPER, true)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	header.add_child(title)
	var close_button: Button = hud.small_button(header, "Fechar · Esc", close)
	close_button.size_flags_vertical = SIZE_SHRINK_CENTER
	content.add_child(HSeparator.new())

	var sides := HBoxContainer.new()
	sides.add_theme_constant_override("separation", 10)
	sides.size_flags_vertical = SIZE_EXPAND_FILL
	content.add_child(sides)
	make_side(sides, true)
	make_side(sides, false)
	content.add_child(HSeparator.new())
	feedback = hud.text_label("", 13, hud.GOLD)
	content.add_child(feedback)
	resized.connect(layout_panel)
	layout_panel()
	hide()

func layout_panel() -> void:
	var width := minf(size.x - 32.0, 830.0)
	var height := minf(size.y - 36.0, 535.0)
	window.offset_left = -width * .5
	window.offset_right = width * .5
	window.offset_top = -height * .5
	window.offset_bottom = height * .5

func make_side(sides: HBoxContainer, bag: bool) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", ThemeArt.surface(9))
	sides.add_child(card)
	columns.append(card)
	wire_drop(card, bag)

	var inner := VBoxContainer.new()
	card.add_child(inner)
	var header := HBoxContainer.new()
	inner.add_child(header)
	hud.make_icon(header, "pack" if bag else "box", 21, hud.GOLD)
	var title: Label = hud.text_label("Mochila" if bag else "Conteúdo do baú", 20, hud.PAPER, true)
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	header.add_child(title)
	var count: Label = hud.text_label("", 12, hud.MUTED)
	count.size_flags_vertical = SIZE_SHRINK_CENTER
	header.add_child(count)
	counts.append(count)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inner.add_child(scroll)
	wire_drop(scroll, bag)
	var items := VBoxContainer.new()
	items.size_flags_horizontal = SIZE_EXPAND_FILL
	items.add_theme_constant_override("separation", 5)
	scroll.add_child(items)
	wire_drop(items, bag)
	lists.append(items)

func open(chest: Dictionary) -> void:
	record = chest
	session += 1
	feedback.text = "Arraste para transferir a pilha · Shift ao arrastar move uma unidade"
	refresh()
	hud.game.furnishings.set_lid(record, true)
	show()

func close() -> void:
	if not record.is_empty():
		hud.game.furnishings.set_lid(record, false)
	record = {}
	hide()

func wire_drop(control: Control, bag: bool, drag: Callable = Callable()) -> void:
	control.set_drag_forwarding(drag, can_drop.bind(bag), drop.bind(bag))

func refresh() -> void:
	if record.is_empty():
		return
	fill_side(0, hud.game.bag)
	fill_side(1, record.contents)

func fill_side(index: int, inventory: Dictionary) -> void:
	var list := lists[index]
	for old in list.get_children():
		list.remove_child(old)
		old.queue_free()
	var names: Array[String] = []
	var total := 0
	for item in inventory:
		var quantity := int(inventory[item])
		if quantity > 0:
			total += quantity
			names.append(item)
	names.sort()
	counts[index].text = "%d itens" % total
	var from_bag := index == 0
	if names.is_empty():
		var empty: Label = hud.text_label("Arraste itens para cá", 14, hud.MUTED)
		empty.custom_minimum_size.y = 46
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(empty)
	for item in names:
		add_row(list, item, int(inventory[item]), from_bag)

func add_row(list: VBoxContainer, item: String, count: int, from_bag: bool) -> void:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", ThemeArt.panel(6))
	row.tooltip_text = item
	list.add_child(row)
	wire_drop(row, from_bag, take_drag.bind(item, count, from_bag))
	var parts := HBoxContainer.new()
	parts.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_child(parts)
	var texture := Items.icon(item)
	if texture != null:
		var art := TextureRect.new()
		art.texture = texture
		art.custom_minimum_size = Vector2(28, 28)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.mouse_filter = MOUSE_FILTER_IGNORE
		art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		parts.add_child(art)
	else:
		hud.make_icon(parts, Items.glyph(item), 22, hud.GOLD)
	var label: Label = hud.text_label(item, 14, hud.PAPER)
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	parts.add_child(label)
	parts.add_child(hud.text_label("×%d" % count, 13, hud.GOLD))
	var one: Button = hud.small_button(parts, "Guardar 1" if from_bag else "Pegar 1", move_item.bind(item, 1, from_bag))
	one.add_theme_font_size_override("font_size", 12)
	wire_drop(one, from_bag)

func take_drag(_position: Vector2, item: String, available: int, from_bag: bool) -> Variant:
	if record.is_empty():
		return null
	var amount := 1 if Input.is_physical_key_pressed(KEY_SHIFT) else available
	var preview: Label = hud.text_label("%s ×%d" % [item, amount], 14, hud.PAPER)
	preview.add_theme_stylebox_override("normal", ThemeArt.surface(7))
	set_drag_preview(preview)
	return {"chest_session":session, "item":item, "amount":amount, "from_bag":from_bag}

func can_drop(_position: Vector2, data: Variant, to_bag: bool) -> bool:
	return visible and not record.is_empty() and data is Dictionary and data.get("chest_session") == session and data.get("item") is String and data.get("amount") is int and data.get("from_bag") is bool and data.from_bag != to_bag

func drop(position: Vector2, data: Variant, to_bag: bool) -> void:
	if can_drop(position, data, to_bag):
		move_item(data.item, data.amount, data.from_bag)

func move_item(item: String, requested: int, from_bag: bool) -> void:
	if not visible:
		return
	var amount: int = hud.game.furnishings.transfer(record, item, requested, from_bag)
	if amount <= 0:
		feedback.text = "O item não está disponível ou o baú está fora de alcance."
		return
	feedback.text = ("Guardado no baú" if from_bag else "Levado para a mochila") + " · %s ×%d" % [item, amount]
	refresh()
	hud.refresh_shortcuts()
