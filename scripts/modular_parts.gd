extends RefCounted
# Selected local assets from ten reference sheets. No source artwork in Git.
const Geo = preload("res://scripts/geometry.gd")
const Barrel = preload("res://assets/village/barrel.scn")
const WorldScale=preload("res://scripts/world_scale.gd")
const KITS := {
	"market": ["stall_blue", "stall_red", "stall_green", "stall_purple", "crate", "barrel", "produce_red", "produce_green", "bench", "banner", "lantern", "table"],
	"bakery": ["oven", "oven_empty", "shelf", "bread_display", "table", "barrel", "bread", "flour", "sign", "door", "window", "roof_sample"],
	"dock": ["barrel", "crate", "boat", "net", "rope", "bench", "table", "crane", "door", "window", "platform_sample", "stairs_sample"],
	"church": ["door", "window", "rose", "tower", "roof_sample", "wall_sample", "floor_sample"],
	"monastery": ["bench", "altar", "organ", "statue", "fountain", "bookcase"],
	"house_blue": ["well", "barrel", "bed", "door", "window", "table", "lantern"],
	"healer": ["bed", "cabinet", "table", "screen", "chest", "bottle", "mortar"],
	"council": ["table", "chair", "bookcase", "banner", "chandelier", "globe"],
	"bathhouse": ["pool", "bench", "barrel", "lantern", "plant", "towel"],
	"herbalist": ["cabinet", "shelf", "table", "bed", "plant", "bottle", "mortar"]
}
const LABELS := {"market":"Mercado","bakery":"Padaria","dock":"Doca","church":"Igreja","monastery":"Mosteiro","house_blue":"Casa azul","healer":"Enfermaria","council":"Conselho","bathhouse":"Termas","herbalist":"Herbalista"}
const DISPLAY_NAMES := {"stall_blue":"Banca azul","stall_red":"Banca vermelha","stall_green":"Banca verde","stall_purple":"Banca roxa","crate":"Caixa","barrel":"Barril","produce_red":"Frutas vermelhas","produce_green":"Hortaliças","bench":"Banco","banner":"Bandeira","lantern":"Lanterna","table":"Mesa","oven":"Forno aceso","oven_empty":"Forno apagado","shelf":"Prateleira","bread_display":"Expositor de pão","bread":"Pão","flour":"Farinha","sign":"Placa","door":"Porta","window":"Janela","roof_sample":"Amostra de telhado","boat":"Barco","net":"Rede","rope":"Corda","crane":"Guindaste","platform_sample":"Amostra de plataforma","stairs_sample":"Amostra de escada","rose":"Rosácea","tower":"Torre","wall_sample":"Amostra de parede","floor_sample":"Amostra de piso","altar":"Altar","organ":"Órgão","statue":"Estátua","fountain":"Fonte","bookcase":"Estante","well":"Poço","bed":"Cama","cabinet":"Armário","screen":"Biombo","chest":"Baú","bottle":"Frasco","mortar":"Almofariz","chair":"Cadeira","chandelier":"Lustre","globe":"Globo","pool":"Piscina","plant":"Planta","towel":"Toalha"}

static func id(kit: String, part: String) -> String:
	return "mod_"+kit+"_"+part

static func entries() -> Array:
	var result: Array=[]
	for kit in KITS:
		for part in KITS[kit]:
			result.append([id(kit,part),LABELS[kit]+" · "+DISPLAY_NAMES.get(part,part),"Peças modulares"])
	return result

static func add_prop(parent: Node3D, part: String, anchor: Vector3, height: float, width_scale: float = 1.0) -> Node3D:
	var root := Node3D.new()
	root.name = part
	parent.add_child(root, true)
	root.position = anchor
	var h := WorldScale.prop_height(part, height)
	var w := width_scale
	var wood := Color("#7d5a43")
	var plank := Color("#9f7954")
	var stone := Color("#858b86")
	match part:
		"barrel":
			var model := Barrel.instantiate() as Node3D
			root.add_child(model)
			model.scale = Vector3(h * .78,h,h * .78)
			Geo.box_collider(root, Vector3.UP * h * .5, model.scale)
		"crate", "produce_red", "produce_green":
			var size := Vector3(h * 1.28 * w,h * .76,h * 1.06)
			timber(root, Vector3.UP * size.y * .5, size, plank, true)
			for side in [-1.0, 1.0]:
				timber(root, Vector3(side * size.x * .38,size.y * .5,size.z * .51),
					Vector3(.053,size.y,.042), wood)
			if part != "crate":
				var color := Color("#a65549") if part == "produce_red" else Color("#6b8a52")
				for i in range(7):
					var angle := float(i) * 2.39996
					Geo.ball(root, Vector3(cos(angle) * size.x * .32,size.y + h * .08,sin(angle) * size.z * .28),
						h * .15, color.lightened(.018 * i), 7)
		"table", "bench", "bread_display":
			var width := h * (2.45 if part == "bench" else 1.43) * w
			var depth := h * (.75 if part == "bench" else .65)
			var top := h * (.75 if part == "bread_display" else 1.0)
			counter(root, width, depth, top, wood, plank)
			if part == "bread_display":
				for i in range(6):
					var loaf := Geo.ball(root, Vector3((float(i % 3) - 1.0) * width * .26,top + .07,(floorf(i / 3.0) - .5) * depth * .45),
						h * .095, Color("#bc874d"), 8)
					loaf.scale = Vector3(1.16,.57,.70)
		"shelf":
			var width := h * .78 * w
			for x in [-width * .50,width * .50]:
				timber(root, Vector3(x,h*.5,0), Vector3(.075,h,h*.30), wood, true)
			for y in [.21,.49,.78,.98]:
				timber(root, Vector3(0,h*y,0), Vector3(width,.07,h*.30), plank, true)
		"stall_blue", "stall_red", "stall_green", "stall_purple":
			stall(root, part, h, w)
		"oven", "oven_empty":
			var base := timber(root, Vector3(0,h*.24,0), Vector3(h*.88,h*.48,h*.70), stone,true)
			Geo.pixel_surface(base, stone)
			var dome := Geo.ball(root, Vector3(0,h*.54,0), h*.44, stone, 11)
			dome.scale = Vector3(1.0,1.03,.82)
			Geo.pixel_surface(dome, stone)
			Geo.box_collider(root, Vector3(0,h*.55,0), Vector3(h*.64,h*.55,h*.58))
			Geo.box(root, Vector3(0,h*.51,h*.369), Vector3(h*.42,h*.31,.07), Color("#514039"))
			Geo.box(root, Vector3(0,h*.45,h*.408), Vector3(h*.23,h*.10,.04),
				Color("#ac6b43") if part == "oven" else Color("#362e2c"))
		"flour":
			var sack := Geo.ball(root, Vector3(0,h*.42,0), h*.47, Color("#baac84"), 8)
			sack.scale = Vector3(.8, .92, .82)
			Geo.ball(root, Vector3(0,h*.83,0), h*.16, Color("#8f805f"), 8)
		"banner":
			Geo.box(root, Vector3(0,-h*.5,0), Vector3(h*.68,h,.035), Color("#9c5b4c"))
			timber(root, Vector3(0,.02,0), Vector3(h*.78,.062,.056), wood)
		"sign":
			timber(root, Vector3.UP*h*.5, Vector3(.09,h,.09), wood, true)
			timber(root, Vector3(0,h*.84,.024), Vector3(h*.40,h*.24,.07), plank)
		"boat":
			var length := h * 3.28 * w
			var beam := h * 1.40
			timber(root, Vector3(0,h*.13,0), Vector3(beam*.73,h*.26,length*.73), wood, true)
			for side in [-1.0,1.0]:
				var gunwale := timber(root, Vector3(side*beam*.39,h*.42,0),
					Vector3(beam*.235,h*.51,length*.78), plank, true)
				gunwale.rotation.z = -side * .25
			for end in [-1.0,1.0]:
				var cap := Geo.box(root, Vector3(0,h*.36,end*length*.40),Vector3(beam*.74,h*.51,length*.20), wood)
				cap.rotation.x = end * .26
				Geo.pixel_surface(cap, wood, 1)
				Geo.solid(cap)
			for z in [-.2,.2]:
				timber(root, Vector3(0,h*.50,z*length), Vector3(beam*.84,.075,h*.28), plank, true)
		"crane":
			timber(root, Vector3(0,h*.5,0), Vector3(h*.12,h,h*.12), wood, true)
			timber(root, Vector3(h*.37,h*.91,0), Vector3(h*.86,h*.095,h*.095), plank)
			Geo.limb(root, Vector3(0,h*.53,0), Vector3(h*.55,h*.86,0), .04,.04,wood)
			Geo.limb(root, Vector3(h*.73,h*.9,0), Vector3(h*.73,h*.39,0), .021,.021, Color("#9f8c67"))
			Geo.box(root, Vector3(h*.73,h*.36,0), Vector3(.10,.08,.07), stone)
		"net":
			Geo.limb(root, Vector3(-h*.43,0,0), Vector3(-h*.43,h,0),.036,.033,wood)
			Geo.limb(root, Vector3(h*.43,0,0), Vector3(h*.43,h,0),.036,.033,wood)
			for i in range(7):
				var shift := (float(i) / 6.0 - .5) * h * .75
				Geo.limb(root, Vector3(shift,h*.28,0), Vector3(shift,h*.89,0),.012,.012,plank)
				Geo.limb(root, Vector3(-h*.40,h*.59+shift*.77,0), Vector3(h*.40,h*.59+shift*.77,0),.012,.012,plank)
		"rope":
			var coil := TorusMesh.new()
			coil.inner_radius = h*.31
			coil.outer_radius = h*.66
			coil.rings = 14
			coil.ring_segments = 8
			for y in [.06,.15,.23]:
				Geo.mesh(root, coil, Vector3.UP * y * h, plank)
	return root

static func timber(parent: Node3D, at: Vector3, size: Vector3, color: Color, solid: bool = false) -> MeshInstance3D:
	var mesh := Geo.box(parent, at, size, color)
	Geo.pixel_surface(mesh, color, 1)
	if solid:
		Geo.solid(mesh)
	return mesh

static func counter(parent: Node3D, width: float, depth: float, height: float, wood: Color, plank: Color) -> void:
	timber(parent, Vector3(0,height-.045,0), Vector3(width,.09,depth), plank, true)
	for x in [-width*.35,width*.35]:
		for z in [-depth*.32,depth*.32]:
			timber(parent, Vector3(x,(height-.09)*.5,z), Vector3(.074,height-.09,.074), wood, true)

static func stall(parent: Node3D, part: String, height: float, width_scale: float) -> void:
	var color: Color = {"stall_blue":Color("#4c747e"),"stall_red":Color("#9e604d"),
		"stall_green":Color("#708255"),"stall_purple":Color("#807094")}.get(part,Color("#64817a"))
	var wood := Color("#775641")
	var width := height * 1.01 * width_scale
	var depth := height * .56
	for x in [-width*.43,width*.43]:
		for z in [-depth*.39,depth*.39]:
			timber(parent, Vector3(x,height*.46,z), Vector3(.09,height*.92,.09), wood, true)
	counter(parent, width*.92, depth*.59, height*.42, wood, Color("#af865c"))
	for rib in range(9):
		var x := (float(rib) / 8.0 - .5) * width
		var tint := color.lightened(.24) if rib % 2 == 0 else color
		var roof := Geo.box(parent, Vector3(x,height*.94,0), Vector3(width*.120,.052,depth*1.07), tint)
		roof.rotation.x = -.16
		Geo.box(parent, Vector3(x,height*.86,depth*.52), Vector3(width*.120,height*.105,.047), tint)
