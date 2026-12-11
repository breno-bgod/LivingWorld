extends AcceptDialog
const Art = preload("res://scripts/illustrated_buildings.gd")
const Illustrated = preload("res://scripts/illustrated_vegetation.gd")
const Recipes = preload("res://scripts/modular_recipes.gd")
const Parts = preload("res://scripts/modular_parts.gd")
const CATEGORIES := ["Residências","Comércio","Especiais","Defesa","Decoração","Modulares","Peças modulares"]
signal visit_requested(id: String)
var district
var filter: OptionButton
var options: OptionButton
var preview: TextureRect
var info: Label
var ids: Array[String] = []

func setup(exhibition: Node3D) -> void:
	district=exhibition
	title="Catálogo de construções e peças modulares"
	min_size=Vector2i(430,430)
	ok_button_text="Fechar"
	add_button("Visitar no mapa",true,"visit")
	custom_action.connect(func(action: StringName):
		if action==&"visit" and options.selected>=0 and options.selected<ids.size():
			visit_requested.emit(ids[options.selected])
	)
	var layout := VBoxContainer.new()
	add_child(layout)
	filter=OptionButton.new()
	filter.add_item("Todas as categorias")
	for category in CATEGORIES: filter.add_item(category)
	layout.add_child(filter)
	options=OptionButton.new()
	layout.add_child(options)
	preview=TextureRect.new()
	preview.custom_minimum_size=Vector2(400,300)
	preview.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	layout.add_child(preview)
	info=Label.new()
	info.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(info)
	filter.item_selected.connect(func(_index: int): rebuild())
	options.item_selected.connect(func(_index: int): update_preview())
	rebuild()

func rebuild() -> void:
	ids.clear()
	options.clear()
	var catalog: Array=Art.ENTRIES.duplicate()
	catalog.append_array(Recipes.ENTRIES)
	catalog.append_array(Parts.entries())
	for entry in catalog:
		if filter.selected>0 and entry[2]!=CATEGORIES[filter.selected-1]: continue
		ids.append(entry[0])
		options.add_item(entry[1])
	if not ids.is_empty(): options.select(0)
	update_preview()

func update_preview() -> void:
	if options.selected<0 or options.selected>=ids.size(): return
	var id := ids[options.selected]
	if Recipes.has_recipe(id):
		preview.texture=Illustrated.art(str(Recipes.PREVIEW[id]))
		info.text="Receita 3D a 45° · prévia de uma peça, não da montagem. "+("Visita disponível." if district.plots.has(id) else "Sem terreno reservado.")
		return
	preview.texture=Illustrated.art(id)
	var availability := "Modelo 3D disponível para visitar." if district.plots.has(id) else "Sem local seco reservado para este modelo 3D."
	if id.begins_with("mod_"): availability="Peça de kit · consulte as receitas para visitar uma montagem."
	if preview.texture==null: availability="Textura ausente. Instale o pacote local correspondente."
	info.text="%d de %d · %s" % [options.selected+1,ids.size(),availability]
