extends Control

const Creator = preload("res://scripts/ui/character_creator.gd")
const KenneyTheme = preload("res://scripts/ui/kenney_theme.gd")
const Save = preload("res://scripts/world_save.gd")
const Cover = preload("res://assets/ui/title_landscape.jpg")
const WORLD := "res://Main.tscn"
const SETTINGS := "user://living_world_settings.cfg"
const SLOTS := [
	[Save.SaveFile.FRONTIER, "Campanha · Manual"],
	[Save.SaveFile.FRONTIER_AUTOSAVE, "Campanha · Automático"],
	[Save.SaveFile.PATH, "Vila inicial · Manual"],
	[Save.SaveFile.AUTOSAVE, "Vila inicial · Automático"],
]
var heading_font: SystemFont
var saves: Array[Dictionary] = []
var home: PanelContainer
var overlay: ColorRect
var detail: PanelContainer
var detail_body: VBoxContainer
var notice: Label
var continue_button: Button
var load_button: Button
var first_focus: Button
var settings := ConfigFile.new()
var changing_scene := false

func _ready() -> void:
	theme = KenneyTheme.make()
	heading_font = SystemFont.new()
	heading_font.font_names = PackedStringArray(["Georgia", "Noto Serif", "DejaVu Serif"])
	settings.load(SETTINGS)
	apply_settings()
	build_background()
	build_home()
	build_overlay()
	refresh_saves()
	first_focus.grab_focus.call_deferred()
	if Save.open_creator_on_title:
		Save.open_creator_on_title = false
		request_new_campaign.call_deferred()

func build_background() -> void:
	var picture := TextureRect.new()
	picture.texture = Cover
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(picture)
	picture.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var veil := TextureRect.new()
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0,.44,.68,1.0])
	ramp.colors = PackedColorArray([Color(0.12,.11,.074,.07),Color(.12,.11,.074,.12),Color(.10,.093,.061,.64),Color(.09,.078,.051,.94)])
	var texture := GradientTexture2D.new()
	texture.gradient = ramp
	texture.fill_to = Vector2.RIGHT
	veil.texture = texture
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(veil)
	veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func build_home() -> void:
	home = PanelContainer.new()
	home.add_theme_stylebox_override("panel", KenneyTheme.panel(24,true))
	add_child(home)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	home.add_child(column)
	var title := label("Living World",54,KenneyTheme.PAPER,true)
	column.add_child(title)
	var description := label("Explore um mundo que muda com você.", 16, KenneyTheme.MUTED)
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(description)
	column.add_child(HSeparator.new())
	continue_button = action(column,"Continuar",continue_game)
	continue_button.add_theme_stylebox_override("normal", KenneyTheme.control(Color(.83,.74,.60),Vector2(12,7)))
	first_focus = continue_button
	var new_button := action(column,"Começar do zero",request_new_campaign)
	load_button = action(column,"Carregar partida",show_load)
	action(column,"Configurações",show_settings)
	action(column,"Controles",show_controls)
	action(column,"Sair",func(): get_tree().quit())
	notice = label("",13,KenneyTheme.GOLD)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.hide()
	column.add_child(notice)
	resized.connect(layout_menu)
	layout_menu()
	new_button.set_meta("first_new", true)

func layout_menu() -> void:
	var width := minf(400.0, size.x-40.0)
	if size.x > 650.0:
		home.set_anchors_and_offsets_preset(PRESET_CENTER_RIGHT)
		home.offset_left = -width-52.0
		home.offset_right = -52.0
	else:
		home.set_anchors_and_offsets_preset(PRESET_CENTER)
		home.offset_left = -width*.5
		home.offset_right = width*.5
	home.offset_top = -224.0
	home.offset_bottom = 224.0

func build_overlay() -> void:
	overlay = ColorRect.new()
	overlay.color = Color(.045,.038,.024,.76)
	overlay.mouse_filter = MOUSE_FILTER_STOP
	add_child(overlay)
	overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var center := CenterContainer.new()
	overlay.add_child(center)
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	detail = PanelContainer.new()
	detail.custom_minimum_size.x = minf(size.x-36.0,560.0)
	detail.add_theme_stylebox_override("panel", KenneyTheme.panel(20,true))
	center.add_child(detail)
	detail_body = VBoxContainer.new()
	detail_body.add_theme_constant_override("separation",10)
	detail.add_child(detail_body)
	overlay.hide()

func refresh_saves() -> void:
	saves.clear()
	for spec in SLOTS:
		var path: String = spec[0]
		if not FileAccess.file_exists(path) and not FileAccess.file_exists(path+".bak"):
			continue
		var entry := Save.read(path)
		if not entry.is_empty() and float(entry.data.player.get("survival", {}).get("health", 100)) > 0.0:
			var stamp := FileAccess.get_modified_time(path+".bak" if entry.backup else path)
			saves.append({"path":path,"title":spec[1],"time":stamp,"entry":entry})
	saves.sort_custom(func(a,b): return a.time>b.time)
	continue_button.disabled = saves.is_empty()
	load_button.disabled = saves.is_empty()
	if saves.is_empty():
		for button in home.get_child(0).get_children():
			if button.has_meta("first_new"):
				first_focus = button
				break
	else:
		first_focus = continue_button

func open_details(title: String) -> void:
	for child in detail_body.get_children():
		detail_body.remove_child(child)
		child.queue_free()
	var row := HBoxContainer.new()
	detail_body.add_child(row)
	var text := label(title,29,KenneyTheme.PAPER,true)
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(text)
	var back := action(row,"Voltar · Esc",close_details)
	back.custom_minimum_size.y = 35
	back.size_flags_vertical = SIZE_SHRINK_CENTER
	detail_body.add_child(HSeparator.new())
	detail.custom_minimum_size.x = minf(size.x-36.0,560.0)
	home.hide()
	overlay.show()
	back.grab_focus()

func close_details() -> void:
	overlay.hide()
	home.show()
	first_focus.grab_focus()

func show_load() -> void:
	open_details("Carregar partida")
	for save in saves:
		var day: int = int(save.entry.data.world.day)+1
		var title := "%s  ·  Dia %d" % [save.title, day]
		action(detail_body,title,enter_world.bind(save.entry,-1))

func show_controls() -> void:
	open_details("Controles")
	var keys := GridContainer.new()
	keys.columns = 2
	keys.add_theme_constant_override("h_separation",20)
	detail_body.add_child(keys)
	for row in [
		["WASD / setas", "Mover"], ["Shift · Espaço · Q", "Correr · Pular · Mergulhar"],
		["E · C · F · R", "Interagir · Cortar · Pescar · Brigar"],
		["G · H · T", "Comer · Beber · Tocha"],
		["B · M · P", "Mochila · Mapa · Obras"], ["V · J", "Acampamento · Diário"],
		["1 a 0", "Usar itens atribuídos na mochila"], ["Esc", "Pausar ou fechar painel"],
	]:
		keys.add_child(label(row[0],14,KenneyTheme.GOLD))
		keys.add_child(label(row[1],14,KenneyTheme.PAPER))

func show_settings() -> void:
	open_details("Configurações")
	var fullscreen := CheckButton.new()
	fullscreen.text = "Tela cheia"
	fullscreen.button_pressed = get_window().mode == Window.MODE_FULLSCREEN or get_window().mode == Window.MODE_EXCLUSIVE_FULLSCREEN
	fullscreen.toggled.connect(set_fullscreen)
	detail_body.add_child(fullscreen)
	var row := HBoxContainer.new()
	detail_body.add_child(row)
	row.add_child(label("Volume geral",15,KenneyTheme.PAPER))
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.value = float(settings.get_value("audio","master",100.0))
	slider.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(slider)
	slider.value_changed.connect(set_volume)
	slider.drag_ended.connect(func(_changed: bool): settings.save(SETTINGS))
	slider.focus_exited.connect(func(): settings.save(SETTINGS))

func apply_settings() -> void:
	if settings.has_section_key("display","fullscreen"):
		get_window().mode = Window.MODE_FULLSCREEN if bool(settings.get_value("display","fullscreen")) else Window.MODE_WINDOWED
	set_volume(float(settings.get_value("audio","master",100.0)))

func set_fullscreen(fullscreen: bool) -> void:
	get_window().mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
	settings.set_value("display","fullscreen",fullscreen)
	settings.save(SETTINGS)

func set_volume(volume: float) -> void:
	var level := clampf(volume,0,100)
	settings.set_value("audio","master",level)
	AudioServer.set_bus_mute(0,level<=0.0)
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.001,level*.01)))

func request_new_campaign() -> void:
	for save in saves:
		if save.path == Save.SaveFile.FRONTIER_AUTOSAVE:
			open_details("Começar do zero")
			var prompt := label("A nova campanha passará a usar o salvamento automático. Você ainda poderá carregar os salvamentos manuais.",15,KenneyTheme.PAPER)
			prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			detail_body.add_child(prompt)
			action(detail_body,"Criar personagem",new_campaign)
			return
	new_campaign()

func continue_game() -> void:
	if not saves.is_empty():
		enter_world(saves[0].entry,-1)

func new_campaign() -> void:
	open_details("Criar personagem")
	detail.custom_minimum_size.x = minf(size.x-36.0,870.0)
	var creator := Creator.new()
	creator.completed.connect(start_created_campaign)
	detail_body.add_child(creator)

func start_created_campaign(profile: Dictionary) -> void:
	Save.next_player_profile = profile
	enter_world({},randi_range(1,999999))

func enter_world(saved: Dictionary, seed: int) -> void:
	if changing_scene:
		return
	changing_scene = true
	Save.pending = saved
	Save.next_campaign_seed = seed
	var result := get_tree().change_scene_to_file(WORLD)
	if result != OK:
		Save.pending = {}
		Save.next_campaign_seed = -1
		Save.next_player_profile = {}
		changing_scene = false
		close_details()
		notice.text = "Não foi possível abrir o mundo."
		notice.show()

func action(parent: Control, title: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size.y = 40
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func label(line: String, size_px: int, color: Color, serif: bool = false) -> Label:
	var text := Label.new()
	text.text = line
	text.mouse_filter = MOUSE_FILTER_IGNORE
	text.add_theme_font_size_override("font_size",size_px)
	text.add_theme_color_override("font_color",color)
	if serif:
		text.add_theme_font_override("font",heading_font)
	return text

func _unhandled_key_input(event: InputEvent) -> void:
	if overlay.visible and event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		close_details()
		get_viewport().set_input_as_handled()
