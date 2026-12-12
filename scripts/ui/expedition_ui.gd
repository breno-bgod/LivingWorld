extends Control

const KenneyTheme = preload("res://scripts/ui/kenney_theme.gd")
const MapCanvas = preload("res://scripts/ui/map_canvas.gd")
const Icon = preload("res://scripts/ui/hud_icon.gd")
const InvSlot = preload("res://scripts/ui/inventory_slot.gd")
const StoragePanel = preload("res://scripts/ui/chest_panel.gd")
const BagPanel = preload("res://scripts/ui/backpack_panel.gd")
const Conversation = preload("res://scripts/ui/conversation_panel.gd")
const MobileStick = preload("res://scripts/ui/mobile_stick.gd")
const MobileAction = preload("res://scripts/ui/mobile_action.gd")
const Compass = preload("res://scripts/ui/compass_strip.gd")
const Medallion = preload("res://scripts/ui/player_medallion.gd")
const Flora = preload("res://scripts/flora.gd")
const PAPER := KenneyTheme.PAPER
const MUTED := KenneyTheme.MUTED
const GOLD := KenneyTheme.GOLD
const PANEL := Color("#2a2219")
const EDGES := Color("#99754e")

var touch_controls := OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()
var conversation: Conversation
var mobile_actions: GridContainer
var dock: PanelContainer
var compass_frame: PanelContainer
var calendar: HBoxContainer
var navigation_buttons: Array[Button] = []
var resources: PanelContainer
var conditions: PanelContainer
var weather_chips: HBoxContainer
var compass: Compass
var time_label: Label
var day_label: Label
var season_label: Label
var vital_bars: Array[ProgressBar] = []
var vital_counts: Array[Label] = []
var wet_label: Label
var wet_bar: ProgressBar
var shelter_label: Label
var objectives_frame: PanelContainer
var objectives_body: VBoxContainer
var objectives_key: Label
var tutorial_frame: PanelContainer
var tutorial_title: Label
var tutorial_prompt: Label
var tutorial_finish: Button
var objective_icons: Array[Icon] = []
var objective_rows: Array[Label] = []
var mini_zoom_in: Button
var mini_zoom_out: Button
var resource_counts: Array[Label] = []
var torch_buttons: Array[Button] = []
var slots: Array[InvSlot] = []
var explored_bar: ProgressBar
var explored_caption: Label
var temperature_label: Label
var weather_label: Label
var weather_icon: Icon
var next_readout_at := 0

var game
var location: Label
var information: Label
var backpack: BagPanel
var chest: StoragePanel
var modal_scrim: ColorRect
var context_frame: PanelContainer
var context_title: Label
var context_action: Button
var context_key: Label
var context_progress: ProgressBar
var current_interaction := ""
var hint: Dictionary = {}
var next_hint_at := 0
var status: Label
var status_frame: PanelContainer
var mini_map: MapCanvas
var atlas: MapCanvas
var atlas_overlay: ColorRect
var map_percent: Label
var joystick: MobileStick
var sprint_button: Button
var actions: Dictionary = {}
var last_notice := ""
var hide_notice_at := 0
var heading_font: SystemFont

func setup(world) -> void:
	game = world
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading_font = SystemFont.new()
	heading_font.font_names = PackedStringArray(["Georgia", "Noto Serif", "DejaVu Serif"])
	theme = make_theme()
	build_hud()
	build_map()
	build_backpack()
	chest = StoragePanel.new()
	add_child(chest)
	chest.setup(self)
	conversation = Conversation.new()
	conversation.setup(game, self)
	resized.connect(layout_hud)
	layout_hud()
	refresh_shortcuts()

static func make_theme() -> Theme:
	return KenneyTheme.make()

static func box(color: Color, border: Color, radius: int, padding: int, shadow: bool = false) -> StyleBoxFlat:
	var shape := StyleBoxFlat.new()
	shape.bg_color = color
	shape.border_color = border
	shape.set_border_width_all(1)
	shape.set_corner_radius_all(radius)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		shape.set_content_margin(side, padding)
	if shadow:
		shape.shadow_color = Color(.068, .039, .019, .66)
		shape.shadow_size = 5
		shape.shadow_offset = Vector2(0, 3)
	return shape

func text_label(contents: String, font_size: int, color: Color, is_title: bool = false) -> Label:
	var label := Label.new()
	label.text = contents
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if is_title:
		label.add_theme_font_override("font", heading_font)
	return label

func frame(parent: Control, preset: Control.LayoutPreset, bounds: Rect2, padding: int = 10) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(panel)
	panel.add_theme_stylebox_override("panel", KenneyTheme.panel(padding))
	panel.set_anchors_and_offsets_preset(preset)
	panel.offset_left = bounds.position.x
	panel.offset_top = bounds.position.y
	panel.offset_right = bounds.end.x
	panel.offset_bottom = bounds.end.y
	return panel

func small_button(parent: Control, title: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 30
	parent.add_child(button)
	button.pressed.connect(callback)
	return button

func build_hud() -> void:
	build_compass()
	build_player_strip()
	build_objectives()
	build_tutorial()
	build_navigation()
	build_joystick()
	build_resources()
	build_dock()
	build_environment()
	build_action_feedback()
	if touch_controls:
		build_mobile_actions()

func build_compass() -> void:
	compass_frame = frame(self, PRESET_CENTER_TOP, Rect2(-150, 16, 300, 36), 0)
	compass = Compass.new()
	compass.mouse_filter = MOUSE_FILTER_IGNORE
	compass_frame.add_child(compass)
	calendar = HBoxContainer.new()
	place(calendar, PRESET_TOP_RIGHT, Rect2(-478, 16, 286, 32))
	calendar.alignment = BoxContainer.ALIGNMENT_END
	calendar.mouse_filter = MOUSE_FILTER_IGNORE
	time_label = chip(calendar, "sun", "", Color("#ffc76e"))
	day_label = chip(calendar, "calendar", "", Color("#ddb483"))
	season_label = chip(calendar, "leaf", "", Color("#b9d483"))

func build_player_strip() -> void:
	var portrait := Medallion.new()
	place(portrait, PRESET_TOP_LEFT, Rect2(17, 16, 78, 78))
	portrait.setup(game.player)
	var identity := frame(self, PRESET_TOP_LEFT, Rect2(102, 16, 254, 166), 8)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	column.mouse_filter = MOUSE_FILTER_IGNORE
	identity.add_child(column)
	location = text_label("", 16, PAPER, true)
	location.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(location)
	add_vital(column, "heart", "Vida", Color("#e66559"))
	add_vital(column, "bolt", "Energia", Color("#50c8c6"))
	add_vital(column, "bolt", "Fôlego", Color("#9fd356"))
	add_vital(column, "food", "Fome", Color("#ecb250"), "G", game.eat_carried_food)
	add_vital(column, "water", "Sede", Color("#62bdec"), "H", game.drink_water)
	add_vital(column, "bolt", "Sono", Color("#b8a4e8"))

func add_vital(parent: VBoxContainer, symbol: String, title: String, color: Color, key: String = "", use: Callable = Callable()) -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 5)
	parent.add_child(row)
	make_icon(row, symbol, 17, color)
	var name := text_label(title, 13, PAPER)
	name.custom_minimum_size.x = 46
	row.add_child(name)
	var bar := meter(row, color, 8)
	bar.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.size_flags_vertical = SIZE_SHRINK_CENTER
	var count := text_label("", 11, PAPER)
	count.custom_minimum_size.x = 49
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(count)
	vital_bars.append(bar)
	vital_counts.append(count)
	if use.is_valid() and touch_controls:
		var button := small_button(row, key, use)
		button.focus_mode = FOCUS_NONE
		button.custom_minimum_size = Vector2(20, 18)
		button.add_theme_font_size_override("font_size", 11)
		button.add_theme_color_override("font_color", KenneyTheme.DARK_TEXT)
		button.add_theme_color_override("font_hover_color", KenneyTheme.DARK_TEXT)
		button.add_theme_color_override("font_pressed_color", KenneyTheme.DARK_TEXT)
		for state in ["normal", "hover", "pressed"]:
			button.add_theme_stylebox_override(state, KenneyTheme.keycap())
		button.tooltip_text = "Comer uma fruta · 100 = saciado [G]" if symbol == "food" else "Beber água · 100 = hidratado [H]"
	elif use.is_valid():
		row.add_child(key_hint(key))
	else:
		var spacer := Control.new()
		spacer.mouse_filter = MOUSE_FILTER_IGNORE
		spacer.custom_minimum_size.x = 20
		row.add_child(spacer)

func update_vitals() -> void:
	var state = game.survival
	# Fase 12: montado, a barra de Folego mostra o folego da
	# montaria (galope drena ele, nao o do jogador).
	var folego: float = float(game.taming_state.get("mount_stamina", 100.0)) if game.is_mounted() else game.stamina
	var amounts: Array[float] = [state.health, state.energy, folego, state.food, state.hydration, state.sleep_reserve]
	for index in amounts.size():
		var value := amounts[index]
		# Fase 13: a barra de Fôlego usa o máximo da raça do jogador.
		var cap := game.stamina_max() if index == 2 and not game.is_mounted() else 100.0
		vital_bars[index].value = value / cap
		vital_counts[index].text = "%d/%d" % [roundi(value), roundi(cap)]
		vital_counts[index].modulate = Color("#ffb48d") if value < 25.0 else Color.WHITE

func build_objectives() -> void:
	objectives_frame = frame(self, PRESET_TOP_LEFT, Rect2(18, 196, 238, 0), 8)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	objectives_frame.add_child(column)
	var objectives_toggle := small_button(column, "", toggle_objectives)
	objectives_toggle.focus_mode = FOCUS_NONE
	objectives_toggle.custom_minimum_size.y = 26
	var title := HBoxContainer.new()
	title.mouse_filter = MOUSE_FILTER_IGNORE
	objectives_toggle.add_child(title)
	title.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	title.offset_left = 6
	title.offset_right = -6
	make_icon(title, "journal", 18, GOLD)
	var caption := text_label("Objetivos", 15, GOLD)
	caption.size_flags_horizontal = SIZE_EXPAND_FILL
	title.add_child(caption)
	objectives_key = text_label("", 11, MUTED)
	title.add_child(objectives_key)
	objectives_body = VBoxContainer.new()
	column.add_child(objectives_body)
	objectives_body.add_theme_constant_override("separation", 6)
	objectives_body.add_child(text_label("Primeiros passos", 16, GOLD, true))
	# Fase 9: 5 linhas — 3 objetivos clássicos + 2 missões de aventura.
	for index in 5:
		var row := HBoxContainer.new()
		objectives_body.add_child(row)
		objective_icons.append(make_icon(row, "square", 15, MUTED))
		var label := text_label("", 13, PAPER)
		objective_rows.append(label)
		row.add_child(label)
	var works := small_button(objectives_body, "Ver obras [P]", show_projects)
	works.focus_mode = FOCUS_NONE
	works.custom_minimum_size.y = 26
	update_objectives_key()
	var diagnostics := frame(self, PRESET_TOP_LEFT, Rect2(18, 153, 370, 0), 8)
	information = text_label("", 13, PAPER)
	diagnostics.add_child(information)
	diagnostics.hide()

## Fase 10: painel do tutorial no topo, centro, abaixo da bussola.
## Nao cobre objetivos (esquerda), minimapa (direita), joystick
## (baixo, esquerda) nem botoes de toque (baixo, direita).
func build_tutorial() -> void:
	tutorial_frame = frame(self, PRESET_CENTER_TOP, Rect2(-300, 58, 600, 108), 10)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	column.mouse_filter = MOUSE_FILTER_IGNORE
	tutorial_frame.add_child(column)
	tutorial_title = text_label("", 16, GOLD, true)
	column.add_child(tutorial_title)
	tutorial_prompt = text_label("", 15, PAPER)
	tutorial_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tutorial_prompt.custom_minimum_size.y = 36
	column.add_child(tutorial_prompt)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(row)
	tutorial_finish = small_button(row, "Concluir", func(): game.finish_tutorial())
	tutorial_finish.focus_mode = FOCUS_NONE
	tutorial_finish.custom_minimum_size = Vector2(120, 30)
	var skip := small_button(row, "Pular tutorial", func(): game.skip_tutorial())
	skip.focus_mode = FOCUS_NONE
	skip.custom_minimum_size = Vector2(140, 30)
	tutorial_frame.hide()


func update_tutorial() -> void:
	if tutorial_frame == null or not is_instance_valid(game):
		return
	var info: Dictionary = game.tutorial_prompt()
	tutorial_frame.visible = bool(info.get("visible", false))
	if not tutorial_frame.visible:
		return
	tutorial_title.text = "Tutorial · passo %d/%d — %s" % [int(info.get("step", 1)), int(info.get("total", 1)), String(info.get("title", ""))]
	tutorial_prompt.text = String(info.get("prompt", ""))
	tutorial_finish.visible = bool(info.get("can_finish", false))


func build_navigation() -> void:
	mini_map = MapCanvas.new()
	place(mini_map, PRESET_TOP_RIGHT, Rect2(-184, 16, 166, 166))
	mini_map.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mini_map.setup(game.exploration, game, true)
	var open_map := Button.new()
	place(open_map, PRESET_TOP_RIGHT, Rect2(-172, 30, 141, 141))
	open_map.flat = true
	for state in ["normal", "hover", "pressed", "focus"]:
		open_map.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	open_map.focus_mode = FOCUS_NONE
	open_map.tooltip_text = "Mapa de exploração [M]"
	open_map.pressed.connect(game.toggle_exploration)
	var map_key := round_button(Vector2(-113, 180), PRESET_TOP_RIGHT, 26, "", "", "Abrir mapa de exploração [M]", game.toggle_exploration, GOLD)
	map_key.text = "M"
	mini_zoom_in = round_button(Vector2(-52, 128), PRESET_TOP_RIGHT, 33, "", "", "Aproximar minimapa", func(): mini_map.zoom_by(.75), GOLD)
	mini_zoom_in.text = "+"
	mini_zoom_out = round_button(Vector2(-52, 165), PRESET_TOP_RIGHT, 33, "", "", "Afastar minimapa", func(): mini_map.zoom_by(1.33), GOLD)
	mini_zoom_out.text = "−"

	var entries := [
		["pack", "B", "Mochila", game.toggle_backpack],
		["axe", "P", "Obras", show_projects],
		["journal", "J", "Diário" if game.campaign != null else "Objetivos", show_journal],
		["people", "V", "Acampamento e trocas" if game.campaign != null else "Vila", game.toggle_village],
		["gear", "Esc", "Menu da partida", game.toggle_menu],
	]
	for index in entries.size():
		var entry: Array = entries[index]
		navigation_buttons.append(round_button(Vector2(-65, 218 + 52 * index), PRESET_TOP_RIGHT, 45, entry[0], entry[1], entry[2], entry[3], GOLD))


func build_resources() -> void:
	resources = frame(self, PRESET_BOTTOM_LEFT, Rect2(18, -64, 176, 44), 4)
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 4)
	resources.add_child(row)
	var materials := [
		["wood", "Madeira", Color("#d4a16b")],
		["stone", "Pedra", Color("#c5c6bf")],
		["berry", "Frutas", Color("#efa28e")],
	]
	for item in materials:
		var button := small_button(row, "", game.toggle_backpack)
		button.focus_mode = FOCUS_NONE
		button.tooltip_text = item[1] + " na mochila [B]"
		button.custom_minimum_size = Vector2(52, 34)
		KenneyTheme.action(button, false)
		var counter := HBoxContainer.new()
		counter.mouse_filter = MOUSE_FILTER_IGNORE
		counter.alignment = BoxContainer.ALIGNMENT_CENTER
		counter.add_theme_constant_override("separation", 3)
		place(counter, PRESET_FULL_RECT, Rect2(0, 0, 0, 0), button)
		make_icon(counter, item[0], 18, item[2])
		var value := text_label("0", 12, PAPER)
		counter.add_child(value)
		resource_counts.append(value)
	resources.visible = not joystick.visible

func build_dock() -> void:
	dock = frame(self, PRESET_CENTER_BOTTOM, Rect2(-303, -104, 606, 66), 5)
	dock.add_theme_stylebox_override("panel", KenneyTheme.surface(5))
	var toolbar := HBoxContainer.new()
	toolbar.add_theme_constant_override("separation", 4)
	dock.add_child(toolbar)
	slot(toolbar, "gather", "hand", "Coletar", "E", "1", Color("#edcf99"), func(): game.begin_action("gather"))
	slot(toolbar, "chop", "axe", "Cortar", "C", "2", Color("#d9c2a2"), func(): game.begin_action("chop"))
	slot(toolbar, "fish", "fish", "Pescar", "R", "3", Color("#abd4ce"), func(): game.begin_action("fish"))
	slot(toolbar, "dodge", "jump", "Esquiva", "Espaço", "4", Color("#d9cc98"), func(): game.combat_verb("dodge"))
	slot(toolbar, "fight", "fight", "Ataque leve", "Mouse esq.", "5", Color("#dfa990"), func(): game.combat_verb("light"))
	slot(toolbar, "heavy", "fight", "Ataque pesado", "Mouse dir.", "6", Color("#c97b5a"), func(): game.combat_verb("heavy"))
	sprint_button = slot(toolbar, "sprint", "run", "Correr", "Shift", "7", Color("#d6ddb0"), func(): game.running = not game.running)
	var torch := slot(toolbar, "", "torch", "Tocha", "T", "8", Color("#ffc279"), toggle_torch)
	torch.toggle_mode = true
	torch_buttons.append(torch)
	slot(toolbar, "", "map", "Mapa", "M", "9", Color("#d0ce9d"), game.toggle_exploration)
	slot(toolbar, "", "pack", "Mochila", "B", "0", Color("#e9c68a"), game.toggle_backpack)
	var progress := frame(self, PRESET_CENTER_BOTTOM, Rect2(-277, -31, 554, 18), 3)
	var layer := Control.new()
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	progress.add_child(layer)
	explored_bar = ProgressBar.new()
	style_meter(explored_bar, Color("#8da65c"), 9)
	place(explored_bar, PRESET_FULL_RECT, Rect2(0, 0, 0, 0), layer)
	explored_caption = text_label("", 11, PAPER)
	explored_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	explored_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	explored_caption.add_theme_color_override("font_outline_color", Color("#18170f"))
	explored_caption.add_theme_constant_override("outline_size", 4)
	place(explored_caption, PRESET_FULL_RECT, Rect2(0, -2, 0, 0), layer)

func build_environment() -> void:
	conditions = frame(self, PRESET_BOTTOM_RIGHT, Rect2(-199, -119, 179, 53), 6)
	var details := VBoxContainer.new()
	details.add_theme_constant_override("separation", 1)
	details.mouse_filter = MOUSE_FILTER_IGNORE
	conditions.add_child(details)
	wet_label = text_label("", 12, Color("#a5d9e9"))
	details.add_child(wet_label)
	wet_bar = meter(details, Color("#64b5d3"), 4)
	shelter_label = text_label("", 12, MUTED)
	details.add_child(shelter_label)
	weather_chips = HBoxContainer.new()
	weather_chips.alignment = BoxContainer.ALIGNMENT_END
	weather_chips.mouse_filter = MOUSE_FILTER_IGNORE
	place(weather_chips, PRESET_BOTTOM_RIGHT, Rect2(-278, -58, 258, 38))
	temperature_label = chip(weather_chips, "temperature", "", Color("#eca76c"))
	weather_label = chip(weather_chips, "sun", "", Color("#dbce9a"))
	weather_icon = weather_label.get_parent().get_child(0) as Icon

func layout_hud() -> void:
	var compact := size.x < 1100.0
	var short_view := size.y < 620.0
	if compact:
		var center_width := maxf(208.0, minf(286.0, size.x-561.0))
		var center_left := maxf(364.0, (size.x-center_width)*.5)
		place(compass_frame, PRESET_TOP_LEFT, Rect2(center_left, 16, center_width, 36), self)
		place(calendar, PRESET_TOP_LEFT, Rect2(center_left, 56, center_width, 32), self)
		calendar.alignment = BoxContainer.ALIGNMENT_CENTER
	else:
		place(compass_frame, PRESET_CENTER_TOP, Rect2(-150, 16, 300, 36), self)
		place(calendar, PRESET_TOP_RIGHT, Rect2(-478, 16, 286, 32), self)
		calendar.alignment = BoxContainer.ALIGNMENT_END
	var lift := 83 if compact or short_view else 0
	place(resources, PRESET_BOTTOM_LEFT, Rect2(18, -64-lift, 176, 44), self)
	place(conditions, PRESET_BOTTOM_RIGHT, Rect2(-199, -119-lift, 179, 53), self)
	place(weather_chips, PRESET_BOTTOM_RIGHT, Rect2(-278, -58-(0 if touch_controls else lift), 258, 38), self)
	if touch_controls:
		conditions.hide()
		resources.hide()
	for index in navigation_buttons.size():
		var placement := Vector2(-252 + 48 * index, 209) if short_view else Vector2(-65, 218 + 52 * index)
		place(navigation_buttons[index], PRESET_TOP_RIGHT, Rect2(placement, Vector2(45, 45)), self)

func build_action_feedback() -> void:
	context_frame = frame(self, PRESET_CENTER_BOTTOM, Rect2(-190, -171, 380, 55), 7)
	context_frame.grow_vertical = GROW_DIRECTION_BEGIN
	var context_column := VBoxContainer.new()
	context_column.add_theme_constant_override("separation", 4)
	context_frame.add_child(context_column)
	var row := HBoxContainer.new()
	context_column.add_child(row)
	context_title = text_label("", 16, PAPER, true)
	context_title.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(context_title)
	if touch_controls:
		context_action = mobile_button(row, "", func(): game.begin_action(current_interaction))
		context_action.focus_mode = FOCUS_NONE
	else:
		context_key = key_hint("")
		row.add_child(context_key)
	context_progress = meter(context_column, GOLD, 4)
	context_frame.hide()
	status_frame = frame(self, PRESET_CENTER_BOTTOM, Rect2(-220, -162, 440, 42), 8)
	status_frame.grow_vertical = GROW_DIRECTION_BEGIN
	status = text_label("", 15, PAPER)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_frame.add_child(status)
	status_frame.hide()

func place(control: Control, preset: LayoutPreset, rect: Rect2, parent: Control = null) -> void:
	if parent == null:
		parent = self
	if control.get_parent() == null:
		parent.add_child(control)
	control.set_anchors_and_offsets_preset(preset)
	control.offset_left = rect.position.x
	control.offset_top = rect.position.y
	control.offset_right = rect.end.x
	control.offset_bottom = rect.end.y

func make_icon(parent: Control, glyph: String, diameter: int, color: Color) -> Icon:
	var icon := Icon.new()
	icon.setup(glyph, diameter, color)
	icon.size_flags_vertical = SIZE_SHRINK_CENTER
	parent.add_child(icon)
	return icon

func chip(parent: Control, glyph: String, label: String, color: Color) -> Label:
	var shell := PanelContainer.new()
	shell.mouse_filter = MOUSE_FILTER_IGNORE
	shell.add_theme_stylebox_override("panel", KenneyTheme.panel(6))
	parent.add_child(shell)
	var row := HBoxContainer.new()
	row.mouse_filter = MOUSE_FILTER_IGNORE
	shell.add_child(row)
	make_icon(row, glyph, 16, color)
	var text := text_label(label, 13, PAPER)
	row.add_child(text)
	return text

func style_meter(bar: ProgressBar, color: Color, height: int) -> void:
	KenneyTheme.meter(bar, color, height)

func meter(parent: Control, color: Color, height: int) -> ProgressBar:
	var bar := ProgressBar.new()
	style_meter(bar, color, height)
	parent.add_child(bar)
	return bar

func badge(parent: Button, display: String, right: bool) -> Label:
	var label := text_label(display, 11, KenneyTheme.DARK_TEXT)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_stylebox_override("normal", KenneyTheme.keycap())
	var anchor := PRESET_BOTTOM_RIGHT if right else PRESET_TOP_LEFT
	var width := maxi(18, display.length()*7+4)
	var bounds := Rect2(-width, -17, width, 17) if right else Rect2(2, 2, 19, 17)
	place(label, anchor, bounds, parent)
	return label

func round_button(origin: Vector2, anchor: LayoutPreset, diameter: int, glyph: String, key: String, title: String, pressed: Callable, color: Color) -> Button:
	var button := Button.new()
	button.focus_mode = FOCUS_NONE
	button.tooltip_text = "%s [%s]" % [title, key] if not key.is_empty() else title
	button.pressed.connect(pressed)
	place(button, anchor, Rect2(origin, Vector2.ONE * diameter))
	KenneyTheme.action(button, true)
	if not glyph.is_empty():
		var icon := Icon.new()
		icon.setup(glyph, roundi(diameter * .58), color)
		place(icon, PRESET_FULL_RECT, Rect2(7, 5, -14, -10), button)
	if not key.is_empty():
		badge(button, key, true)
	return button



func slot(parent: Control, id: String, glyph: String, title: String, _key: String, number: String, color: Color, pressed: Callable) -> InvSlot:
	var button := InvSlot.new()
	parent.add_child(button)
	button.bind_slot(self, slots.size(), glyph, title, number, color, pressed)
	if not touch_controls:
		button.mouse_filter = MOUSE_FILTER_IGNORE
	if not id.is_empty():
		actions[id] = button
	slots.append(button)
	return button

func refresh_shortcuts() -> void:
	var occupied := 0
	for button in slots:
		button.refresh()
		button.visible = not button.shown_item.is_empty()
		if button.visible:
			occupied += 1
	var show_items := occupied > 0
	if dock.visible != show_items or int(dock.get_meta("slot_count", -1)) != occupied:
		dock.visible = show_items
		dock.set_meta("slot_count", occupied)
		var width := float(occupied*57+10)
		place(dock, PRESET_CENTER_BOTTOM, Rect2(-width*.5,-104,width,66), self)
		var lift := 0 if show_items else 66
		place(status_frame, PRESET_CENTER_BOTTOM, Rect2(-220,-162+lift,440,42), self)
		place(context_frame, PRESET_CENTER_BOTTOM, Rect2(-190,-171+lift,380,55), self)
	if is_instance_valid(backpack):
		backpack.refresh_shortcuts()

func toggle_objectives() -> void:
	if game.interface_open():
		return
	objectives_body.visible = not objectives_body.visible
	game.tutorial_objectives_opened()
	objectives_frame.set_deferred("size", Vector2(objectives_frame.size.x, objectives_frame.get_combined_minimum_size().y))
	update_objectives_key()

func update_objectives_key() -> void:
	var chevron := "−" if objectives_body.visible else "+"
	objectives_key.text = chevron if game.campaign != null else "J  " + chevron

func show_journal() -> void:
	if game.campaign != null:
		game.tutorial_objectives_opened()
		game.show_campaign(2)
	else:
		toggle_objectives()

func show_projects() -> void:
	if game.campaign != null:
		game.show_campaign(0)
		return
	if not game.village_panel.visible:
		game.toggle_village()
	game.village_panel.tabs.current_tab = 1

func toggle_torch() -> void:
	if not game.interface_open():
		game.set_player_torch(not game.torch_enabled)

func handle_hud_key(key: int) -> bool:
	if key == KEY_P and not game.interface_open():
		show_projects()
		return true
	if game.interface_open():
		return false
	match key:
		KEY_F9: toggle_touch_controls()
		KEY_J: toggle_objectives()
		KEY_T: toggle_torch()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0:
			var index := 9 if key == KEY_0 else key - KEY_1
			slots[index].pressed.emit()
		_: return false
	return true

func build_backpack() -> void:
	backpack = BagPanel.new()
	add_child(backpack)
	backpack.setup(self, game.toggle_backpack)
	modal_scrim = ColorRect.new()
	modal_scrim.color = Color(.061, .045, .028, .76)
	modal_scrim.mouse_filter = MOUSE_FILTER_STOP
	add_child(modal_scrim)
	modal_scrim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	modal_scrim.hide()

func set_bag(open: bool) -> void:
	backpack.visible = open
	if open:
		backpack.feedback.hide()
		backpack.refresh(game.bag)
		backpack.layout_panel()

func bag_open() -> bool:
	return backpack.visible
func build_joystick() -> void:
	joystick = MobileStick.new()
	add_child(joystick)
	joystick.add_theme_stylebox_override("panel", box(Color(.11, .18, .14, .68), EDGES, 85, 0))
	place(joystick, PRESET_BOTTOM_LEFT, Rect2(22, -211, 148, 148), self)
	joystick.mouse_filter = MOUSE_FILTER_IGNORE
	joystick.moved.connect(func(direction: Vector2): game.input_vector = direction)
	joystick.visible = touch_controls
	var stick := Panel.new()
	joystick.knob = stick
	joystick.add_child(stick)
	stick.add_theme_stylebox_override("panel", box(Color("#879478"), GOLD, 24, 0))
	stick.size = Vector2(46, 46)
	stick.mouse_filter = MOUSE_FILTER_IGNORE
	joystick.reset()

func mobile_button(parent: Control, title: String, callback: Callable) -> Button:
	var button := MobileAction.new()
	button.text = title
	button.focus_mode = FOCUS_NONE
	parent.add_child(button)
	KenneyTheme.action(button, false)
	button.pressed.connect(callback)
	return button

func build_mobile_actions() -> void:
	# Fase 9.1: botoes de toque no layout Souls, lado direito, alvos
	# grandes e semitransparentes. Todos chamam os MESMOS verbos do
	# desktop (game.combat_verb) — nenhuma implementacao paralela.
	# Joystick virtual fica a esquerda (build_joystick) e alimenta
	# game.input_vector, que tambem da a direcao da esquiva.
	mobile_actions = GridContainer.new()
	mobile_actions.columns = 3
	mobile_actions.add_theme_constant_override("h_separation", 8)
	mobile_actions.add_theme_constant_override("v_separation", 8)
	place(mobile_actions, PRESET_BOTTOM_RIGHT, Rect2(-262, -318, 244, 238), self)
	for entry in [
		["Leve", func(): game.combat_verb("light")],
		["Pesado", func(): game.combat_verb("heavy")],
		["Esquiva", func(): game.combat_verb("dodge")],
		["Defesa", Callable()],
		["Mira", func(): game.combat_verb("lock_on")],
		["Pegar", func(): game.combat_verb("interact")],
		["Correr", func(): game.touch_sprint = not game.touch_sprint],
		["Cortar", func(): game.begin_action("chop")],
		["Pescar", func(): game.begin_action("fish")],
		["Pular", func(): game.begin_body_action("jump")],
		["Mergulhar", func(): game.begin_body_action("dive")],
	]:
		var button := mobile_button(mobile_actions, entry[0], entry[1])
		button.custom_minimum_size = Vector2(76, 52)
		button.modulate = Color(1, 1, 1, .88)
		if entry[0] == "Defesa":
			# Segurar = bloquear; toque no timing = parry (world.gd).
			button.button_down.connect(func(): game.combat_verb("block_start"))
			button.button_up.connect(func(): game.combat_verb("block_end"))
		if entry[0] == "Correr":
			button.toggle_mode = true


## Fase 9.1: forcar os controles de toque (teste no desktop, tecla
## F9). No celular eles ja aparecem sozinhos (touch_controls).
func toggle_touch_controls() -> void:
	touch_controls = not touch_controls
	if touch_controls and mobile_actions == null:
		build_mobile_actions()
	joystick.visible = touch_controls
	if mobile_actions != null:
		mobile_actions.visible = touch_controls
	if not touch_controls:
		joystick.reset()
		game.touch_sprint = false
		game.combat_verb("block_end")

func build_map() -> void:
	atlas_overlay = ColorRect.new()
	atlas_overlay.color = Color(.061, .045, .028, .81)
	atlas_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(atlas_overlay)
	atlas_overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var journal := PanelContainer.new()
	atlas_overlay.add_child(journal)
	journal.set_anchor_and_offset(SIDE_RIGHT, .885, 0)
	journal.set_anchor_and_offset(SIDE_BOTTOM, .935, 0)
	journal.set_anchor_and_offset(SIDE_LEFT, .115, 0)
	journal.set_anchor_and_offset(SIDE_TOP, .065, 0)
	journal.add_theme_stylebox_override("panel", KenneyTheme.panel(16, true))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	journal.add_child(column)
	var header := HBoxContainer.new()
	column.add_child(header)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	header.add_child(words)
	words.add_child(text_label("Mapa de exploração", 32, PAPER, true))
	map_percent = text_label("", 14, MUTED)
	words.add_child(map_percent)
	var close := small_button(header, "Voltar · Esc", game.toggle_exploration)
	close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	atlas = MapCanvas.new()
	atlas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	atlas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(atlas)
	atlas.setup(game.exploration, game, false)
	var footer := HBoxContainer.new()
	column.add_child(footer)
	var legend := text_label("◉ Você     ● Vila     ◆ Lugar descoberto     ● Perigo da região (verde→vermelho)     ░ Desconhecido", 13, MUTED)
	legend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(legend)
	small_button(footer, "−", func(): atlas.zoom_by(1.25))
	small_button(footer, "+", func(): atlas.zoom_by(.80))
	small_button(footer, "Centralizar", atlas.recenter)
	atlas_overlay.hide()

func map_open() -> bool:
	return atlas_overlay.visible

func set_map(open: bool) -> void:
	atlas_overlay.visible = open
	if open:
		atlas.update_player(game.player.position, game.player.facing)
		atlas.recenter()
		atlas.grab_focus()
		tick()

func tick() -> void:
	if mini_map == null or not is_instance_valid(game.village_panel):
		return
	mini_map.update_player(game.player.position, game.player.facing)
	if map_open():
		atlas.update_player(game.player.position, game.player.facing)
		map_percent.text = "%.1f%% explorado   ·   Lugares %d/%d   ·   Arraste para navegar · M/View fecha" % [game.exploration.percent(), game.discovered_poi_count(), game.poi_total_count()]
	if bag_open():
		backpack.refresh(game.bag)
	modal_scrim.visible = game.menu_open or game.village_panel.visible or (game.campaign != null and game.campaign.panel.visible)
	if touch_controls:
		var interactive: bool = not game.interface_open() and not game.paused
		joystick.visible = interactive
		if mobile_actions != null: mobile_actions.visible = interactive
		if not interactive:
			joystick.reset()

	update_vitals()
	sprint_button.set_pressed_no_signal(game.survival.can_sprint() and (game.running or Input.is_physical_key_pressed(KEY_SHIFT)))
	for name in actions:
		if name != "sprint":
			actions[name].set_pressed_no_signal(game.action == name or game.body_actions.state == name)

	var now := Time.get_ticks_msec()
	if now >= next_readout_at:
		next_readout_at = now + 180
		update_readouts()
	for button in torch_buttons:
		button.set_pressed_no_signal(game.torch_enabled)
	refresh_shortcuts()
	update_interaction()
	update_tutorial()

func update_readouts() -> void:
	var clock: float = game.clock
	var day: int = game.day
	time_label.text = "%02d:%02d" % [floori(clock / 60.), floori(fmod(clock, 60.))]
	day_label.text = "Dia %d" % (day % 360 + 1)
	season_label.text = game.WeatherCycle.SEASON_NAMES[game.WeatherCycle.season(day)]
	var wetness: float = game.player.wetness
	wet_bar.value = wetness
	wet_label.text = "Roupas molhadas · %d%%" % roundi(wetness * 100)
	shelter_label.text = "Em abrigo" if game.society.sheltered_at(game.player.position, 1.8) else "Ao ar livre"
	temperature_label.text = "%d°C" % int(game.temperature())
	var night := clock < 360.0 or clock >= 1140.0
	var rain: bool = game.rain_amount > .12
	weather_label.text = ("Neve" if game.landscape_effects.snowfall > .5 else "Chuva") if rain else ("Noite limpa" if night else "Tempo seco")
	weather_icon.symbol = "cloud" if rain else ("moon" if night else "sun")
	weather_icon.tint = Color("#a6c9de") if rain else (Color("#bcc9eb") if night else Color("#ffce76"))
	weather_icon.queue_redraw()
	var woods := int(game.bag.get("Madeira", 0))
	var stones := int(game.bag.get("Pedra", 0))
	var fruits := 0
	for name in Flora.FRUITS:
		fruits += int(game.bag.get(name, 0))
	for i in resource_counts.size():
		resource_counts[i].text = short_count([woods, stones, fruits][i])
	var area: float = game.exploration.percent()
	explored_bar.value = area / 100
	explored_caption.text = "Mapa explorado · %.1f%%" % area

	information.get_parent().visible = game.show_simulation_telemetry
	objectives_frame.visible = not game.show_simulation_telemetry
	var housed: bool = game.society.houses.any(func(house): return house.get_meta("player_owned", false) or house.get_meta("player_home", false))
	var labels := ["Madeira  %d/20" % mini(woods, 20), "Pedra  %d/10" % mini(stones, 10), "Ter uma casa"]
	var goals := [woods >= 20, stones >= 10, housed]
	if game.campaign != null:
		labels = ["Madeira  %d/3" % mini(woods,3), "Beber e comer", "Escolher um abrigo"]
		goals = [woods>=3, game.survival.hydration>=75.0 and game.survival.food>=75.0, game.campaign.player_camp>=0]
	# Fase 9: as 2 próximas missões de aventura completam o painel.
	for line in game.quest_lines():
		if labels.size() >= objective_rows.size():
			break
		labels.append(String(line.get("label", "")))
		goals.append(bool(line.get("done", false)))
	for i in objective_rows.size():
		if i < goals.size():
			objective_rows[i].text = labels[i]
			objective_icons[i].symbol = "check" if goals[i] else "square"
			objective_icons[i].tint = Color("#a6c47b") if goals[i] else MUTED
		else:
			objective_rows[i].text = ""
			objective_icons[i].symbol = "square"
			objective_icons[i].tint = MUTED
		objective_icons[i].queue_redraw()

func short_count(count: int) -> String:
	return str(count) if count < 100 else "99+"

func update_interaction() -> void:
	var now := Time.get_ticks_msec()
	if status.text != last_notice:
		last_notice = status.text
		hide_notice_at = now + 4000
	if game.interface_open():
		context_frame.hide()
		status_frame.hide()
		next_hint_at = 0
		return
	if not game.action.is_empty():
		current_interaction = game.action
		var elapsed: float = game.action_duration(current_interaction, game.action_target)
		context_title.text = "%s  ·  %ds" % [game.ACTION_PROGRESS[current_interaction], ceili(game.action_timer)]
		context_progress.value = 1.0 - float(game.action_timer) / elapsed
		context_progress.show()
		set_interaction_key(game.ACTION_KEYS[current_interaction], "Cancelar")
		context_frame.show()
		status_frame.hide()
		next_hint_at = 0
		return
	context_progress.hide()
	status_frame.visible = not status.text.is_empty() and now < hide_notice_at and not game.ACTION_PROGRESS.values().has(status.text)
	if status_frame.visible:
		context_frame.hide()
		return
	if now >= next_hint_at:
		next_hint_at = now + 240
		hint = game.interaction_hint()
	context_frame.visible = not hint.is_empty()
	if context_frame.visible:
		current_interaction = hint.kind
		context_title.text = hint.name
		if hint.kind == "chest":
			set_interaction_key("E", "Abrir")
		elif hint.kind == "sleep":
			set_interaction_key("E", "Dormir")
		elif hint.kind == "talk":
			set_interaction_key("E", "Conversar")
		else:
			set_interaction_key(game.ACTION_KEYS[hint.kind], game.ACTION_NAMES[hint.kind])


func set_interaction_key(key: String, action: String) -> void:
	if touch_controls:
		context_action.text = action
	else:
		context_key.text = key
		context_key.tooltip_text = action

func key_hint(text: String) -> Label:
	var label := text_label(text, 11, KenneyTheme.DARK_TEXT)
	label.custom_minimum_size = Vector2(20, 17)
	label.size_flags_vertical = SIZE_SHRINK_CENTER
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_stylebox_override("normal", KenneyTheme.keycap())
	return label
