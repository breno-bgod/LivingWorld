extends Node3D

const Geo = preload("res://scripts/geometry.gd")
const SurfaceSupport = preload("res://scripts/surface_support.gd")
const NAME := "Posto da Salina"
const FIELDS = ["salt_stock","coins","received_logs"]
const STEP := 8.0

var terrain
var origin: Vector3
var market: Vector3
var trail := PackedVector3Array()
var salt_stock := 8
var coins := 24
var received_logs := 0
var sign: Label3D

func setup(ground: Node3D, start: Vector3) -> void:
	terrain = ground
	origin = start
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(-18,-18,37,37)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(-18,19):
		for z in range(-18,19):
			var cell := Vector2i(x,z)
			var at := point(cell)
			var clear: bool = terrain.depth(at.x,at.z)<=.16
			for offset in [Vector2(-3,0),Vector2(3,0),Vector2(0,-3),Vector2(0,3)]:
				if terrain.depth(at.x+offset.x,at.z+offset.y)>.20: clear=false
			if not clear and cell!=Vector2i.ZERO:
				grid.set_point_solid(cell)
	for candidate in [Vector2i(-14,-2),Vector2i(-10,8),Vector2i(3,13),Vector2i(-10,-8),Vector2i(13,2)]:
		if grid.is_point_solid(candidate): continue
		var route := grid.get_id_path(Vector2i.ZERO,candidate)
		if route.size()<8: continue
		for cell in route:
			trail.append(point(cell))
		market = trail[-1]
		break
	if trail.is_empty(): return
	for i in range(2,trail.size()-1,2):
		var heading := trail[i+1]-trail[i]
		var at := trail[i]+Vector3(-heading.z,0,heading.x).normalized()*1.35
		at.y = SurfaceSupport.area(terrain, Vector2(at.x, at.z), Vector2(.085, .085))
		Geo.solid(Geo.box(self,at+Vector3(0,.44,0),Vector3(.17,.88,.17),Color("#5f4733")))
		var arrow := Geo.box(self,at+Vector3(0,.89,0),Vector3(.62,.23,.12),Color("#ccaa60"))
		arrow.rotation.y = atan2(-heading.z,heading.x)
		Geo.ball(self,at+Vector3(0,1.03,0),.13,Color("#e4cb81"),5)
	var root := Node3D.new()
	add_child(root)
	market.y = SurfaceSupport.area(terrain, Vector2(market.x, market.z), Vector2(1.42,.77))
	root.position = market
	Geo.solid(Geo.box(root,Vector3(0,.52,0),Vector3(2.4,.88,.92),Color("#99715c")))
	for offset in [Vector2(-2.8,-2.6),Vector2(2.8,-2.6)]:
		var bed := Vector3(offset.x,0,offset.y)
		bed.y = SurfaceSupport.area(terrain, Vector2(market.x+bed.x, market.z+bed.z), Vector2(1.25,.825)) - market.y
		Geo.solid(Geo.box(root,bed+Vector3(0,.09,0),Vector3(2.5,.18,1.65),Color("#817767")))
		Geo.box(root,bed+Vector3(0,.20,0),Vector3(2.25,.055,1.39),Color("#cbd6c8"))
	for x in [-1.05,1.05]:
		Geo.solid(Geo.box(root,Vector3(x,1.0,-.38),Vector3(.16,2.0,.16),Color("#755644")))
	Geo.solid(Geo.box(root,Vector3(0,2.02,0),Vector3(2.85,.16,1.53),Color("#578987")))
	for i in range(4):
		Geo.box(root,Vector3(-.71+float(i)*.46,1.07,-.05),Vector3(.29,.19,.31),Color("#e6e0cb"))
	sign = Label3D.new()
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.font_size = 28
	sign.pixel_size = .007
	sign.visibility_range_end = 38.0
	sign.position.y = 2.55
	root.add_child(sign)
	update_sign()

func point(cell: Vector2i) -> Vector3:
	var at := origin+Vector3(cell.x,0,cell.y)*STEP
	at.y = SurfaceSupport.area(terrain, Vector2(at.x, at.z), Vector2(.085, .085))
	return at

func nearby(at: Vector3, radius: float = 4.0) -> bool:
	return not trail.is_empty() and at.distance_squared_to(market)<=radius*radius

func directions(at: Vector3) -> String:
	if trail.is_empty(): return "Nenhuma trilha até a Salina nesta geração."
	if nearby(at,7.0): return "Você está no Posto da Salina."
	var next := trail[1]
	var best := INF
	for i in trail.size()-1:
		var gap := at.distance_squared_to(trail[i])
		if gap<best:
			best = gap
			next = trail[i+1]
	var delta := next-at
	var direction := "leste" if delta.x>=0.0 else "oeste"
	if absf(delta.z)>absf(delta.x): direction = "sul" if delta.z>=0.0 else "norte"
	return "Salina a %.0f m · siga a trilha para %s." % [at.distance_to(market),direction]

func buy_salt(bag: Dictionary, wallet, at: Vector3) -> String:
	if not nearby(at): return "Aproxime-se do posto."
	if terrain.depth(market.x,market.z)>.30: return "O posto fechou por causa da cheia."
	if salt_stock<1 or wallet.coins<3: return "O sal custa 3 moedas e depende do estoque do posto."
	salt_stock -= 1
	wallet.coins -= 3
	coins += 3
	bag["Sal"] = int(bag.get("Sal",0))+1
	update_sign()
	return "Você comprou 1 sal por 3 moedas."

func sell_log(bag: Dictionary, wallet, at: Vector3) -> String:
	if not nearby(at): return "Aproxime-se do posto."
	if terrain.depth(market.x,market.z)>.30: return "O posto fechou por causa da cheia."
	if coins<6 or int(bag.get("Madeira",0))<1: return "A venda exige 1 tora e 6 moedas no caixa do posto."
	bag["Madeira"] -= 1
	wallet.coins += 6
	coins -= 6
	received_logs += 1
	update_sign()
	return "Você vendeu 1 tora por 6 moedas."

func daily() -> void:
	salt_stock = mini(12,salt_stock+2)
	# The stand receives revenue for the logs sent on to its salt works.
	if received_logs>0:
		received_logs -= 1
		coins += 3
	update_sign()

func update_sign() -> void:
	if is_instance_valid(sign):
		sign.text = "%s · %d sal · %d toras" % [NAME,salt_stock,received_logs]
