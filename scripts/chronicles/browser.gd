extends VBoxContainer
const Genealogy=preload("res://scripts/chronicles/genealogy.gd")
var index:=Genealogy.new()
var archive
var region:=OptionButton.new()
var mode:=OptionButton.new()
var search:=LineEdit.new()
var result:=RichTextLabel.new()
var residents:=OptionButton.new()
var previous:=Button.new()
var following:=Button.new()
var page:=0
var region_ids: Array=["","vila_inicial"]
var names: Array=[]
var kinds:=["","governo","lei","cultura","diplomacia","confederação","construção","fundação","declínio","retorno","população","nascimento","morte","migração","incêndio","enchente","seca","registro"]
var filter_kind:=OptionButton.new()
func setup(continent,village) -> void:
	archive=continent.chronicles
	index.rebuild(continent.regions,village.people)
	custom_minimum_size=Vector2(550,380)
	mode.add_item("Cronologia")
	mode.add_item("Censos anuais")
	mode.add_item("Pessoas e genealogia")
	add_child(mode)
	region.add_item("Todo o continente")
	region.add_item("Vila inicial")
	for r in continent.regions.values():
		region_ids.append(r.id)
		region.add_item(r.name)
	add_child(region)
	for kind in kinds: filter_kind.add_item("Todos os acontecimentos" if kind=="" else kind.capitalize())
	add_child(filter_kind)
	search.placeholder_text="Nome ou identificador do habitante"
	add_child(search)
	add_child(residents)
	var pager:=HBoxContainer.new()
	previous.text="Anterior"
	following.text="Próxima"
	pager.add_child(previous)
	pager.add_child(following)
	add_child(pager)
	result.fit_content=false
	result.size_flags_vertical=Control.SIZE_EXPAND_FILL
	result.custom_minimum_size.y=240
	add_child(result)
	mode.item_selected.connect(func(_i): reset())
	region.item_selected.connect(func(_i): reset())
	filter_kind.item_selected.connect(func(_i): reset())
	search.text_changed.connect(func(_s): reset())
	residents.item_selected.connect(func(i): if i>=0 and i<names.size(): result.text=index.biography(names[i]))
	previous.pressed.connect(func(): page=maxi(0,page-1); refresh())
	following.pressed.connect(func(): page+=1; refresh())
	refresh()
func reset() -> void:
	page=0
	refresh()
func refresh() -> void:
	var selected: String=region_ids[region.selected]
	var personal: bool=mode.selected==2
	filter_kind.visible=mode.selected==0
	search.visible=personal
	residents.visible=personal
	previous.visible=mode.selected!=1
	following.visible=mode.selected!=1
	previous.disabled=page==0
	if personal:
		var matches:=index.search(search.text,selected)
		names=matches.slice(page*60,(page+1)*60)
		residents.clear()
		for uid in names: residents.add_item(index.label(uid))
		following.disabled=matches.size()<=(page+1)*60
		result.text=index.biography(names[0]) if not names.is_empty() else "Nenhum habitante encontrado."
	elif mode.selected==1:
		result.text=archive.yearly(selected)
	else:
		var entries: Array=archive.query(selected,kinds[filter_kind.selected],page*60,61)
		following.disabled=entries.size()<=60
		var lines: Array[String]=["Arquivo iniciado no dia %d. Registros anteriores podem estar incompletos." % archive.baseline,"Página %d" % (page+1)]
		for event in entries.slice(0,60): lines.append("Dia %d · %s · %s\n%s\n" % [event.day,event.region,event.kind,event.text])
		result.text="\n".join(lines)
