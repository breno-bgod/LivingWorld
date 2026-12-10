extends RefCounted
# Selected local assets from ten reference sheets. No source artwork in Git.
const Illustrated=preload("res://scripts/illustrated_vegetation.gd")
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
# Art has a baked perspective. These are conservative display adjustments,
# not measured source angles or a reconstruction of hidden faces.
const TARGET_ELEVATION := 45.0
const TARGET_AZIMUTH := 45.0
const VERTICAL_SCALE := {"market":.96,"bakery":.94,"dock":.96}
const DISPLAY_NAMES := {"stall_blue":"Banca azul","stall_red":"Banca vermelha","stall_green":"Banca verde","stall_purple":"Banca roxa","crate":"Caixa","barrel":"Barril","produce_red":"Frutas vermelhas","produce_green":"Hortaliças","bench":"Banco","banner":"Bandeira","lantern":"Lanterna","table":"Mesa","oven":"Forno aceso","oven_empty":"Forno apagado","shelf":"Prateleira","bread_display":"Expositor de pão","bread":"Pão","flour":"Farinha","sign":"Placa","door":"Porta","window":"Janela","roof_sample":"Amostra de telhado","boat":"Barco","net":"Rede","rope":"Corda","crane":"Guindaste","platform_sample":"Amostra de plataforma","stairs_sample":"Amostra de escada","rose":"Rosácea","tower":"Torre","wall_sample":"Amostra de parede","floor_sample":"Amostra de piso","altar":"Altar","organ":"Órgão","statue":"Estátua","fountain":"Fonte","bookcase":"Estante","well":"Poço","bed":"Cama","cabinet":"Armário","screen":"Biombo","chest":"Baú","bottle":"Frasco","mortar":"Almofariz","chair":"Cadeira","chandelier":"Lustre","globe":"Globo","pool":"Piscina","plant":"Planta","towel":"Toalha"}

static func id(kit: String, part: String) -> String:
	return "mod_"+kit+"_"+part

static func entries() -> Array:
	var result: Array=[]
	for kit in KITS:
		for part in KITS[kit]:
			result.append([id(kit,part),LABELS[kit]+" · "+DISPLAY_NAMES.get(part,part),"Peças modulares"])
	return result

static func add_prop(parent: Node3D, kit: String, part: String, anchor: Vector3, height: float, width_scale: float=1.0) -> MeshInstance3D:
	var name := id(kit,part)
	var h := WorldScale.prop_height(part,height)*float(VERTICAL_SCALE.get(kit,1.0))
	var frame := Basis(Vector3.UP,deg_to_rad(TARGET_AZIMUTH))*Basis(Vector3.RIGHT,-deg_to_rad(TARGET_ELEVATION))
	# Anchor in actual world space, not screen pixels. Preserve painted proportions.
	var card := Illustrated.card(parent,name,Vector3.ZERO,h,width_scale,Color.WHITE,false,false)
	if card!=null:
		# Preserve the fixed view even inside a rotated or elevated recipe.
		card.global_transform=Transform3D(frame*Basis.from_scale(Vector3(h*width_scale,h,h)),parent.to_global(anchor)+frame.y*h*.5)
	return card
