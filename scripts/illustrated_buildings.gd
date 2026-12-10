extends RefCounted
const Illustrated = preload("res://scripts/illustrated_vegetation.gd")
const Geo=preload("res://scripts/geometry.gd")
const WorldScale=preload("res://scripts/world_scale.gd")
const CATEGORIES := ["Residências","Comércio","Especiais","Defesa","Decoração"]
const ENTRIES := [
	["building_castle_keep","Castelo fortificado","Defesa"],
	["building_castle_royal","Castelo real","Defesa"],
	["building_house_orange_timber","Sobrado de telha laranja","Residências"],
	["building_house_thatch","Casa de palha","Residências"],
	["building_tower_blue","Torre circular azul","Defesa"],
	["building_windmill","Moinho de vento","Especiais"],
	["building_church_large","Igreja grande","Especiais"],
	["building_observatory","Observatório","Especiais"],
	["building_house_purple_wood","Casa de madeira roxa","Residências"],
	["building_market_red","Banca vermelha","Comércio"],
	["building_house_purple_garden","Casa roxa com jardim","Residências"],
	["building_house_teal","Casa de telhado turquesa","Residências"],
	["building_shop_blue","Comércio azul","Comércio"],
	["building_wagon","Carroça coberta","Decoração"],
	["building_forge","Forja","Comércio"],
	["building_bakery_red","Padaria vermelha","Comércio"],
	["building_tower_watch","Torre de vigia","Defesa"],
	["building_tower_blue_banner","Torre com bandeira azul","Defesa"],
	["building_house_purple_tall","Sobrado roxo","Residências"],
	["building_tower_square","Torre quadrada","Defesa"],
	["building_house_purple_corner","Casa roxa de esquina","Residências"],
	["building_shop_orange","Comércio laranja","Comércio"],
	["building_church_small","Igreja pequena","Especiais"],
	["building_market_teal","Banca turquesa","Comércio"],
	["building_house_purple_small","Casa roxa pequena","Residências"],
	["building_house_teal_garden","Casa turquesa com jardim","Residências"],
	["building_shop_red","Loja vermelha","Comércio"],
	["building_house_teal_tall","Sobrado turquesa","Residências"],
	["building_house_blue_tall","Sobrado azul","Residências"],
	["building_shop_red_wood","Loja de madeira vermelha","Comércio"],
	["building_house_purple_spire","Casa roxa com pináculo","Residências"],
	["building_house_teal_chimney","Casa turquesa com chaminé","Residências"],
	["building_house_orange_flag","Casa laranja com bandeira","Residências"],
	["building_house_blue_tower","Casa azul com torre","Residências"],
	["building_house_green","Casa verde","Residências"],
	["building_hall_dome","Salão com cúpula","Especiais"],
	["building_house_purple_flag","Casa roxa com bandeira","Residências"],
	["building_shop_purple_tower","Loja roxa com torre","Comércio"],
	["building_house_green_garden","Casa verde com jardim","Residências"],
	["building_house_gray_tower","Casa cinza com torre","Residências"],
	["building_house_blue_flag","Casa azul com bandeira","Residências"],
	["building_house_thatch_wood","Casa de madeira e palha","Residências"],
	["building_shop_thatch_green","Loja de palha com toldo verde","Comércio"],
	["building_house_gray_flag","Casa cinza com bandeira","Residências"],
	["building_shop_gray_blue","Loja cinza com toldo azul","Comércio"],
	["building_shop_teal","Loja turquesa","Comércio"],
	["building_shop_burgundy","Loja bordô","Comércio"],
	["building_house_purple_stone","Casa roxa de pedra","Residências"],
	["building_shop_thatch_red","Loja de palha com toldo vermelho","Comércio"],
	["building_shop_red_small","Loja vermelha pequena","Comércio"],
	["building_shop_gray_green","Loja cinza com toldo verde","Comércio"],
	["building_shop_green_small","Loja verde pequena","Comércio"],
	["building_house_orange_small","Casa laranja pequena","Residências"],
	["building_shop_blue_red","Loja azul com toldo vermelho","Comércio"],
	["building_shop_gray_yellow","Loja cinza com toldo amarelo","Comércio"],
	["building_shop_thatch_plain","Loja de palha","Comércio"],
	["building_shop_green_orange","Loja verde com toldo laranja","Comércio"],
	["building_house_teal_small","Casa turquesa pequena","Residências"]
]

static func house_choice(index: int) -> String:
	var choices: Array[String] = []
	for entry in ENTRIES:
		if entry[2]=="Residências": choices.append(entry[0])
	return choices[posmod(index,choices.size())]

static func is_house(id: String) -> bool:
	for entry in ENTRIES:
		if entry[0]==id: return entry[2]=="Residências"
	return false

static func footprint(entry: Array) -> Vector2:
	if str(entry[0]).begins_with("building_castle_"): return Vector2(7.0,6.5)
	if str(entry[0]).begins_with("building_tower_"): return Vector2(3.0,3.0)
	if str(entry[0]).begins_with("building_market_") or entry[2]=="Decoração": return Vector2(2.7,2.4)
	if entry[2]=="Especiais": return Vector2(5.0,4.5)
	return Vector2(4.2,3.7)

static func place(parent: Node3D, id: String, footprint_size: Vector2, yaw: float = 0.0) -> MeshInstance3D:
	var tex := Illustrated.art(id)
	if tex == null: return null
	var frame := Basis(Vector3.UP,PI*.25) * Basis(Vector3.RIGHT,-PI*.25)
	var footprint_yaw := Basis(Vector3.UP,yaw)
	var projected_width := absf(frame.x.dot(footprint_yaw.x))*footprint_size.x + absf(frame.x.dot(footprint_yaw.z))*footprint_size.y
	var width := projected_width*.97
	var ratio := float(tex.get_width())/float(tex.get_height())
	var target_height := WorldScale.building_height(id)*.70710678+minf(footprint_size.x,footprint_size.y)*.46
	var height := minf(width/ratio,target_height)
	# Never stretch the artwork; keep the width and height linked.
	var card := Illustrated.card(parent,id,Vector3.ZERO,height,1.0,Color.WHITE,false,false)
	if card == null: return null
	var toward := Vector3(1.0,0.0,1.0).normalized()
	var extent := (absf(toward.dot(footprint_yaw.x))*footprint_size.x+absf(toward.dot(footprint_yaw.z))*footprint_size.y)*.5
	# The base is at the near edge of the actual footprint. The card does
	# not stand above the logical floor.
	var anchor := parent.global_position+toward*extent*.92
	card.global_transform=Transform3D(frame*Basis.from_scale(Vector3(height,height,height)),anchor+frame.y*height*.5)
	card.extra_cull_margin=maxf(2.0,height*.5)
	return card

static func attach_house(house: Node3D, index: int, saved_art: String = "") -> void:
	var id := saved_art if is_house(saved_art) else house_choice(index)
	house.set_meta("building_art",id)
	# Preserve the selected artwork and its roof palette in the real 3D option.
	var roof_color:=Color("#88543e")
	if id.contains("purple"): roof_color=Color("#79567f")
	elif id.contains("teal") or id.contains("green"): roof_color=Color("#4f786f")
	elif id.contains("blue"): roof_color=Color("#506782")
	elif id.contains("gray"): roof_color=Color("#73746b")
	elif id.contains("thatch"): roof_color=Color("#a88c51")
	for child in house.get_children():
		if child is MeshInstance3D and child.get_meta("roof",false): Geo.pixel_surface(child,roof_color,2)
	var card := place(house,id,house.get_meta("footprint"),house.rotation.y)
	if card == null: return
	card.name="IllustratedHouse"
	card.set_meta("phase",3)
	card.hide()
