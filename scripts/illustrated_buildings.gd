extends RefCounted
const Recipes = preload("res://scripts/modular_recipes.gd")
const Parts = preload("res://scripts/modular_parts.gd")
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

static func roof_color(id: String) -> Color:
	for entry in [
		["purple", Color("#79567f")], ["teal", Color("#4f786f")], ["green", Color("#5d795d")],
		["blue", Color("#506782")], ["gray", Color("#73746b")], ["thatch", Color("#a88c51")],
		["burgundy", Color("#854956")], ["yellow", Color("#a18450")],
	]:
		if id.contains(entry[0]):
			return entry[1]
	return Color("#88543e")

static func attach_house(house: Node3D, index: int, saved_art: String = "") -> void:
	# Olime Road A7: casas do Kit Casa guardam a receita em building_art
	# ("kit_casa:<receita>") e nao recebem a recoloracao pixel do legado.
	if house.get_meta("kit_casa", false):
		house.set_meta("building_art", "kit_casa:" + str(house.get_meta("kit_recipe", "")))
		return
	var id := saved_art if is_house(saved_art) else house_choice(index)
	house.set_meta("building_art", id)
	for child in house.get_children():
		if child is MeshInstance3D and child.get_meta("roof", false):
			Geo.pixel_surface(child, roof_color(id), 2)

static func build_exhibit(root: Node3D, id: String, size: Vector2) -> void:
	var height := WorldScale.building_height(id)
	var roof := roof_color(id)
	var masonry := Color("#828880")
	if id.begins_with("building_market_"):
		Parts.add_prop(root, "stall_green" if id.ends_with("teal") else "stall_red",
			Vector3.ZERO, height, 1.12)
	elif id == "building_wagon":
		add_wagon(root, size, roof)
	elif id.begins_with("building_castle_"):
		block(root, Vector3(0,height*.25,0), Vector3(size.x*.79,height*.50,size.y*.73), masonry, 0)
		for x in [-size.x*.33,size.x*.33]:
			for z in [-size.y*.30,size.y*.30]:
				tower(root, Vector3(x,0,z), minf(size.x,size.y)*.13, height*.69, roof, masonry)
		facade(root, Vector3(0,0,size.y*.367), size.x*.66, height*.5)
	elif id.begins_with("building_tower_") or id == "building_windmill":
		var radius := minf(size.x,size.y)*.35
		tower(root, Vector3.ZERO, radius, height*.74, roof, masonry)
		facade(root, Vector3(0,0,radius), radius*2.0, height*.56)
		if id == "building_windmill":
			var hub := Vector3(0,height*.62,radius+.18)
			for i in range(4):
				var angle := float(i) * PI * .5 + .48
				var arm := Vector3(cos(angle),sin(angle),0)
				Geo.limb(root, hub, hub+arm*1.75,.06,.055,Color("#775842"))
				var blade := Geo.box(root, hub+arm*1.39,Vector3(.85,.35,.055),Color("#bdb396"))
				blade.rotation.z = angle
	else:
		var width := size.x*.88
		var depth := size.y*.86
		var wall := Color("#bda888") if not id.contains("stone") else masonry
		var wall_height := minf(height*.65, 3.10 if height < 6.0 else 4.65)
		var pitch := atan2(height-wall_height,width*.5)
		block(root, Vector3.UP*wall_height*.5, Vector3(width,wall_height,depth), wall,
			0 if id.contains("stone") else 3)
		Recipes.gabled_roof(root, Vector3.UP*wall_height, width, depth, pitch, 3, roof)
		facade(root, Vector3(0,0,depth*.5), width, wall_height)
		for x in [-width*.43,width*.43]:
			for z in [-depth*.45,depth*.45]:
				Geo.box(root, Vector3(x,wall_height*.5,z),Vector3(.14,wall_height,.15),Color("#6c5140"))
		if id.contains("church") or id.contains("tower") or id.contains("spire"):
			tower(root, Vector3(-width*.30,0,-depth*.26), minf(width,depth)*.21, height*.79, roof, masonry)
		elif id.contains("dome") or id.contains("observatory"):
			var dome := Geo.ball(root, Vector3(0,height*.87,0), minf(width,depth)*.29, roof, 12)
			dome.scale.y = .78
		elif id.contains("shop") or id.contains("bakery") or id.contains("forge"):
			var awning := Geo.box(root, Vector3(0,2.17,depth*.5+.35),Vector3(width*.70,.084,.82),roof.lightened(.11))
			awning.rotation.x = .18
			Geo.solid(awning)

static func block(root: Node3D, center: Vector3, size: Vector3, color: Color, style: int) -> void:
	var mesh := Geo.box(root, center, size, color)
	Geo.pixel_surface(mesh, color, style)
	Geo.solid(mesh)

static func facade(root: Node3D, front: Vector3, width: float, height: float) -> void:
	var wood := Color("#6f503a")
	var door_height := minf(1.95,height*.81)
	var door := Geo.box(root, front+Vector3(0,door_height*.5,.034),Vector3(.80,door_height,.073),wood)
	Geo.pixel_surface(door, wood, 1)
	for offset in [-.32,.32]:
		var frame := front + Vector3(width*offset,minf(1.64,height*.59),.064)
		Geo.box(root,frame,Vector3(.64,.74,.095),wood)
		Geo.box(root,frame+Vector3(0,.023,.056),Vector3(.45,.53,.027),Color("#465e63"))
		Geo.box(root,frame+Vector3(0,.023,.075),Vector3(.042,.53,.035),wood)
		Geo.box(root,frame+Vector3(0,-.385,.068),Vector3(.71,.076,.113),wood)

static func tower(root: Node3D, at: Vector3, radius: float, wall: float, roof: Color, masonry: Color) -> void:
	var tower_mesh := CylinderMesh.new()
	tower_mesh.height = wall
	tower_mesh.top_radius = radius*.93
	tower_mesh.bottom_radius = radius
	tower_mesh.radial_segments = 12
	var body := Geo.mesh(root,tower_mesh,at+Vector3.UP*wall*.5,masonry)
	Geo.pixel_surface(body,masonry)
	var hull := CylinderShape3D.new()
	hull.radius = radius
	hull.height = wall
	Geo.solid_shape(root,hull,Transform3D(Basis.IDENTITY,body.position))
	var cap := CylinderMesh.new()
	cap.height = radius * 2.12
	cap.top_radius = .035
	cap.bottom_radius = radius*1.17
	cap.radial_segments = 12
	var cover := Geo.mesh(root,cap,at+Vector3.UP*(wall+cap.height*.5),roof)
	Geo.pixel_surface(cover,roof,2)

static func add_wagon(root: Node3D, size: Vector2, fabric: Color) -> void:
	var wood := Color("#785741")
	block(root,Vector3(0,.58,0),Vector3(size.x*.67,.34,size.y*.83),wood,1)
	for x in [-size.x*.37,size.x*.37]:
		for z in [-size.y*.29,size.y*.29]:
			var wheel := Geo.limb(root,Vector3(x-.048,.39,z),Vector3(x+.048,.39,z),.38,.38,wood)
			Geo.pixel_surface(wheel,wood,1)
		var plank := Geo.box(root,Vector3(x*.86,.89,0),Vector3(.09,.43,size.y*.81),wood)
		Geo.solid(plank)
	var hood := Geo.ball(root,Vector3(0,1.42,0),.72,fabric.lightened(.21),12)
	hood.scale = Vector3(1.25,1.0,1.45)
	Geo.box_collider(root,Vector3(0,1.42,0),Vector3(size.x*.62,1.30,size.y*.78))
