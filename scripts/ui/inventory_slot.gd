extends Button

const Icon = preload("res://scripts/ui/hud_icon.gd")
const Items = preload("res://scripts/inventory/item_catalog.gd")
const KenneyTheme = preload("res://scripts/ui/kenney_theme.gd")

var game
var index := -1
var item_source := ""
var assignment_only := false
var fallback: Callable
var base_icon: Icon
var base_label: Label
var base_tooltip := ""
var item_icon: TextureRect
var quantity: Label
var shown_item := ""
var shown_count := -1
var shown_equipped := false

func bind_slot(ui, number: int, glyph: String, title: String, key: String, color: Color, action: Callable, editor: bool = false) -> void:
	game = ui.game
	index = number
	assignment_only = editor
	fallback = action
	focus_mode = Control.FOCUS_ALL if editor else Control.FOCUS_NONE
	custom_minimum_size = Vector2(48 if editor else 53, 51 if editor else 54)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_contents = true
	toggle_mode = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	KenneyTheme.action(self, false)
	base_tooltip = "%s [%s]" % [title, key] if not title.is_empty() else "Atalho %s" % key
	tooltip_text = base_tooltip
	base_icon = ui.make_icon(self, glyph, 24, color)
	base_icon.visible = not glyph.is_empty()
	ui.place(base_icon, Control.PRESET_FULL_RECT, Rect2(10, 5, -20, -22), self)
	item_icon = TextureRect.new()
	item_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	item_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	item_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.place(item_icon, Control.PRESET_FULL_RECT, Rect2(12, 4, -24, -23), self)
	base_label = ui.text_label(title, 12 if not editor else 11, ui.PAPER)
	base_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	base_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ui.place(base_label, Control.PRESET_BOTTOM_WIDE, Rect2(4, -18, -8, 16), self)
	quantity = ui.text_label("", 10, ui.PAPER)
	quantity.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ui.place(quantity, Control.PRESET_TOP_RIGHT, Rect2(-37, 3, 33, 14), self)
	ui.badge(self, key, false)
	set_meta("base_glyph", glyph)
	set_meta("base_title", title)
	set_meta("base_color", color)
	pressed.connect(activate)
	refresh(true)

func refresh(force: bool = false) -> void:
	var item: String = game.loadout.shortcuts.get(index, "")
	var count: int = int(game.bag.get(item, 0))
	var equipped: bool = game.loadout.has_equipped(item, game.bag)
	if not force and item == shown_item and count == shown_count and equipped == shown_equipped:
		if not item.is_empty() or assignment_only:
			set_pressed_no_signal(equipped)
		return
	shown_item = item
	shown_count = count
	shown_equipped = equipped
	var texture := Items.icon(item)
	item_icon.texture = texture
	item_icon.visible = texture != null
	var glyph: String = get_meta("base_glyph") if item.is_empty() else Items.glyph(item)
	base_icon.setup(glyph, 24, get_meta("base_color"))
	base_icon.queue_redraw()
	base_icon.visible = texture == null and not glyph.is_empty()
	base_label.text = Items.short_name(item) if not item.is_empty() else get_meta("base_title")
	quantity.text = str(count) if count < 100 else "99+"
	quantity.visible = not item.is_empty()
	modulate = Color(.69, .64, .55) if not item.is_empty() and count == 0 else Color.WHITE
	tooltip_text = base_tooltip if item.is_empty() else "%s · %d na mochila
Arraste para mover · Botão direito limpa" % [item, count]
	set_pressed_no_signal(equipped)

func activate() -> void:
	if assignment_only:
		refresh(true)
		return
	var item: String = game.loadout.shortcuts.get(index, "")
	if item.is_empty() and fallback.is_valid():
		fallback.call()
	elif not item.is_empty() and not game.interface_open():
		game.use_inventory_item(item, true)
	refresh(true)

func _get_drag_data(_position: Vector2) -> Variant:
	var item: String = item_source if index < 0 else game.loadout.shortcuts.get(index, "")
	if item.is_empty() or (index < 0 and int(game.bag.get(item, 0)) < 1):
		return null
	var preview := Label.new()
	preview.text = item
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.add_theme_stylebox_override("normal", KenneyTheme.surface(8))
	set_drag_preview(preview)
	return {"livingworld_item": item, "slot": index}

func _can_drop_data(_position: Vector2, data: Variant) -> bool:
	if index < 0 or not data is Dictionary:
		return false
	var item: Variant = data.get("livingworld_item", "")
	var source: Variant = data.get("slot", -1)
	if not item is String or item.is_empty() or not source is int:
		return false
	if source >= 0:
		return game.loadout.shortcuts.get(source, "") == item
	return int(game.bag.get(item, 0)) > 0

func _drop_data(position: Vector2, data: Variant) -> void:
	if _can_drop_data(position, data) and game.loadout.assign(index, data.livingworld_item, game.bag, data.get("slot", -1)):
		game.expedition_ui.refresh_shortcuts()

func _gui_input(event: InputEvent) -> void:
	if index >= 0 and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		game.loadout.shortcuts.erase(index)
		game.expedition_ui.refresh_shortcuts()
		accept_event()
