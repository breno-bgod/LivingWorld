extends Node3D

const Geo = preload("res://scripts/geometry.gd")
const Support = preload("res://scripts/surface_support.gd")
const Wood = preload("res://scripts/world_wood.gd")
const Fire = preload("res://scripts/frontier/campfire.gd")
const Props = preload("res://scripts/inventory/prop_models.gd")
const MAX_WORKS := 84
const TYPES := {
	"bench": {"name": "Bancada de criação", "wood": 3, "stone": 1, "days": .58},
	"boat": {"name": "Barco de pesca", "wood": 12, "stone": 0, "days": 1.4},
	"fire": {"name": "Fogueira", "wood": 1, "stone": 1, "days": .65},
	"shelter": {"name": "Abrigo", "wood": 7, "stone": 0, "days": 1.15},
	"garden": {"name": "Horta", "wood": 2, "stone": 0, "days": 1.25},
	"road": {"name": "Trilha de pedra", "wood": 0, "stone": 2, "days": 1.25},
	"bridge": {"name": "Ponte de madeira", "wood": 6, "stone": 2, "days": 2.0},
	"workshop": {"name": "Oficina", "wood": 5, "stone": 2, "days": 2.3},
}
const TIMBER := Color("#8d6648")
const ROCK := Color("#918a72")
var terrain
var records: Array[Dictionary] = []
var models: Dictionary = {}

func inspect(kind: String, first: Vector2, second: Vector2) -> String:
	if not TYPES.has(kind) or records.size() >= MAX_WORKS:
		return "Não há espaço para outro projeto nesta campanha."
	var linear := kind in ["road", "bridge"]
	if not on_map(first) or (linear and not on_map(second)):
		return "Marque a obra dentro do mapa."
	if terrain.depth(first.x,first.y) > .06 or (linear and terrain.depth(second.x,second.y) > .06):
		return "Os pontos de apoio precisam estar em terra seca."
	if not linear:
		for record in records:
			if record.kind in ["road", "bridge"]:
				if Geometry2D.get_closest_point_to_segment(first, record.a, record.b).distance_to(first) < 2.3:
					return "Deixe espaço para a passagem."
			elif first.distance_to(record.a) < 3.5:
				return "Já há uma obra nesse espaço."
		var ground: float = terrain.height(first.x,first.y)
		for offset in [Vector2(-1.3,-1.2), Vector2(-1.3,1.2), Vector2(1.3,-1.2), Vector2(1.3,1.2)]:
			var point: Vector2 = first + offset
			if terrain.depth(point.x,point.y) > .10 or absf(terrain.height(point.x,point.y) - ground) > 1.05:
				return "Procure um terreno seco e mais firme para a base."
		return ""
	var length := first.distance_to(second)
	if length < 3.0 or length > (31.0 if kind == "bridge" else 18.0):
		return "Marque pontos separados por 3 a %d metros." % (31 if kind == "bridge" else 18)
	var start: float = terrain.height(first.x,first.y)
	var finish: float = terrain.height(second.x,second.y)
	if absf(finish - start) / length > (.25 if kind == "bridge" else .20):
		return "O desnível entre as pontas é grande demais."
	var wet := false
	for i in range(13):
		var fraction := float(i) / 12.0
		var p := first.lerp(second,fraction)
		var surface: float = terrain.height(p.x,p.y)
		var water: float = terrain.water_level(p.x,p.y)
		wet = wet or water - surface > .14
		if kind == "road" and (water - surface > .09 or absf(surface - lerpf(start,finish,fraction)) > 1.45):
			return "Há água ou um barranco no traçado. Procure outro caminho ou marque uma ponte."
		if kind == "bridge" and maxf(water+.04,surface-.16) > lerpf(start,finish,fraction)+.11:
			return "A passagem da ponte está baixa. Escolha apoios mais altos."
	if kind == "bridge" and not wet:
		return "Use uma trilha em terra seca. A ponte precisa cruzar água."
	return ""

static func on_map(point: Vector2) -> bool:
	return point.is_finite() and Rect2(6,6,1012,1012).has_point(point)

func order(kind: String, a: Vector2, b: Vector2, camp: int, day: int, supplied: bool) -> Dictionary:
	var spec: Dictionary = TYPES[kind]
	var record := {
		"id":records.size(), "kind":kind, "a":a, "b":b if kind in ["road","bridge"] else a,
		"camp":camp,"day":day,"supplied":supplied,"delivered":supplied,"work":0.0,"complete":false,
		"wood":int(spec.wood), "stone":int(spec.stone),
	}
	records.append(record)
	refresh_model(record)
	return record

func advance(record: Dictionary, labor: float) -> bool:
	if record.complete or not record.delivered:
		return false
	var a: Vector2 = record.a
	var b: Vector2 = record.b
	if maxf(terrain.depth(a.x,a.y),terrain.depth(b.x,b.y)) > .18:
		return false
	var total: float = TYPES[record.kind].days
	record.work = minf(total,float(record.work) + labor)
	if record.work < total:
		return false
	if record.kind == "road" and not terrain.grade_road(a,b):
		return false
	if record.kind == "bridge":
		record["low"] = terrain.height(a.x,a.y) + .105
		record["high"] = terrain.height(b.x,b.y) + .105
	record.complete = true
	if record.kind in ["road","bridge"]:
		terrain.campaign_routes.append(record)
	refresh_model(record)
	return true

func refresh_model(record: Dictionary) -> void:
	var previous: Node3D = models.get(record.id)
	if is_instance_valid(previous):
		previous.hide()
		Geo.disable_solids(previous)
		previous.queue_free()
	var root := Node3D.new()
	root.name = "Obra_%s_%d" % [record.kind,record.id]
	add_child(root)
	models[record.id] = root
	if not record.complete:
		stake(root, record.a)
		if record.b != record.a:
			stake(root, record.b)
		return
	match record.kind:
		"road": pavement(root, record.a, record.b)
		"bridge": bridge(root, record)
		"garden": garden(root, record.a)
		"bench", "boat":
			root.position = Vector3(record.a.x, terrain.height(record.a.x,record.a.y), record.a.y)
			Props.furniture(root, "Mesa de madeira" if record.kind == "bench" else "Barco de pesca")
		"fire": Fire.build(root, Vector3(record.a.x, terrain.height(record.a.x, record.a.y), record.a.y))
		"shelter", "workshop":
			cabin(root, record.a, record.kind == "workshop")
			if record.get("bed", false):
				var bed := Node3D.new()
				root.add_child(bed)
				bed.position = Vector3(-.66, .02, -.27)
				Props.furniture(bed, "Cama de madeira")

func stake(root: Node3D, at: Vector2) -> void:
	var p := Vector3(at.x,terrain.height(at.x,at.y),at.y)
	Geo.limb(root,p,p+Vector3.UP*.69,.044,.033,TIMBER)
	Geo.box(root,p+Vector3(.14,.57,0),Vector3(.27,.13,.043),Color("#d8a862"))

func pavement(root: Node3D, a: Vector2, b: Vector2) -> void:
	var count := maxi(3,ceili(a.distance_to(b) / .47))
	var yaw := -(b-a).angle()
	for i in range(count):
		var p := a.lerp(b,(float(i)+.5)/count)
		for side in [-1.0, 1.0]:
			var point: Vector2 = p + (b-a).normalized().orthogonal() * side * .39
			var frame := Support.ground_pose(terrain,point,Vector2(.21,.35),yaw)
			var slab := Geo.box(root,Vector3.ZERO,Vector3(.43,.078,.73),ROCK.lightened(.028 * (i%3)))
			slab.transform = frame * Transform3D(Basis.IDENTITY,Vector3(0,.005,0))
			Geo.pixel_surface(slab,ROCK.lightened(.033*(i%3)))

func bridge(root: Node3D, record: Dictionary) -> void:
	var a: Vector2 = record.a
	var b: Vector2 = record.b
	var from := Vector3(a.x,record.low,a.y)
	var to := Vector3(b.x,record.high,b.y)
	var x := (to-from).normalized()
	var z := x.cross(Vector3.UP).normalized()
	var frame := Basis(x,z.cross(x).normalized(),z)
	root.transform = Transform3D(frame,(from+to)*.5)
	var length := from.distance_to(to)
	Geo.box_collider(root,Vector3(0,-.075,0),Vector3(length,.15,1.80))
	for side in [-1.0, 1.0]:
		var beam := Geo.box(root,Vector3(0,-.15,side*.69),Vector3(length,.19,.15),TIMBER.darkened(.26))
		Geo.pixel_surface(beam,TIMBER.darkened(.26),1)
		for x_offset in [-.42,-.14,.14,.42]:
			var global := root.to_global(Vector3(x_offset*length,-.17,side*.68))
			var bottom: float = terrain.height(global.x,global.z)
			if global.y > bottom+.08:
				Geo.limb(root,root.to_local(Vector3(global.x,bottom-.08,global.z)),root.to_local(global),.10,.092,TIMBER)
	for side in [-1.0,1.0]:
		var rail := Geo.box(root,Vector3(0,.72,side*.855),Vector3(length*.90,.095,.088),TIMBER.darkened(.20))
		Geo.pixel_surface(rail,TIMBER.darkened(.20),1)
		Geo.box_collider(root,rail.position,Vector3(length*.90,.30,.086))
		for i in range(ceili(length/2.25)):
			var offset := lerpf(-.45,.45,float(i)/maxf(1.0,ceili(length/2.25)-1.0))*length
			Geo.box(root,Vector3(offset,.33,side*.855),Vector3(.108,.82,.108),TIMBER)
	var count := ceili(length/.29)
	for i in range(count):
		var width := length/count
		var plank := Geo.box(root,Vector3(-length*.5+width*(i+.5),-.045,0),Vector3(width-.012,.09,1.80),TIMBER.lightened(.07*(i%3)))
		Geo.pixel_surface(plank,TIMBER.lightened(.07*(i%3)),1)

func garden(root: Node3D, at: Vector2) -> void:
	root.transform = Support.ground_pose(terrain,at,Vector2(1.12,.83),0,deg_to_rad(24.0))
	var soil := Geo.box(root,Vector3(0,.036,0),Vector3(2.28,.11,1.70),Color("#735a48"))
	Geo.pixel_surface(soil,Color("#735a48"))
	for side in [-1.0,1.0]:
		var edge := Geo.box(root,Vector3(0,.10,side*.79),Vector3(2.35,.17,.11),TIMBER)
		Geo.pixel_surface(edge,TIMBER,1)
	for i in range(12):
		var at_plant := Vector3((i%4-.5*3.0)*.46,.19,(floorf(i/4.0)-1.0)*.48)
		for j in range(3):
			var plant := Geo.foliage(root,at_plant+Vector3(cos(j*TAU/3.0)*.082,.045,sin(j*TAU/3.0)*.082),
				.13,Color("#728f55").lightened(.046*j))
			plant.scale.y=.67

func cabin(root: Node3D, at: Vector2, workshop: bool) -> void:
	var span := Vector2(1.4,1.24) if not workshop else Vector2(1.72,1.31)
	root.position = Vector3(at.x,Support.area(terrain,at,span)+.03,at.y)
	var roof := Color("#9d815b") if not workshop else Color("#905b4a")
	var ground: float = terrain.height(at.x,at.y)
	var floor := Geo.box(root,Vector3(0,-maxf(.20,root.position.y-ground+.15)*.5,0),
		Vector3(span.x*2,maxf(.20,root.position.y-ground+.15),span.y*2),TIMBER.darkened(.25))
	Geo.pixel_surface(floor,TIMBER.darkened(.25),1)
	Geo.solid(floor)
	for x in [-span.x,span.x]:
		for z in [-span.y,span.y]:
			Wood.cylinder(root,Vector3(x,.93,z),1.86,.093,TIMBER)
			Geo.box_collider(root,Vector3(x,.93,z),Vector3(.19,1.86,.19))
	for x in [-1.0,1.0]:
		var eave := Geo.box(root,Vector3(x*span.x*.54,1.97,.0),Vector3(span.x*1.30,.13,span.y*2.24),roof)
		eave.rotation.z = -x*.47
		Geo.pixel_surface(eave,roof,2 if workshop else 1)
	var rear := Geo.box(root,Vector3(0,.87,-span.y),Vector3(span.x*2,1.74,.11),TIMBER.lightened(.12))
	Geo.pixel_surface(rear,TIMBER.lightened(.12),1)
	Geo.solid(rear)
	if workshop:
		var table := Geo.box(root,Vector3(-.76,.45,-.44),Vector3(1.10,.88,.61),TIMBER)
		Geo.pixel_surface(table,TIMBER,1)
		Geo.solid(table)

func snapshot() -> Array:
	return records.duplicate(true)

func restore(state: Array) -> void:
	terrain.campaign_routes.clear()
	for item in state:
		var record: Dictionary = item.duplicate(true)
		records.append(record)
		if record.complete and record.kind in ["road","bridge"]:
			terrain.campaign_routes.append(record)
		refresh_model(record)

static func valid(state) -> bool:
	if not state is Array or state.size() > MAX_WORKS:
		return false
	for i in state.size():
		var row = state[i]
		if not row is Dictionary or row.get("id") != i or not TYPES.has(row.get("kind")):
			return false
		for key in ["a","b"]:
			if not row.get(key) is Vector2 or not on_map(row[key]):
				return false
		for key in ["camp","day","wood","stone"]:
			if not row.get(key) is int or row[key] < -1:
				return false
		for key in ["supplied","delivered","complete"]:
			if not row.get(key) is bool:
				return false
		if not row.get("work") is float or not is_finite(row.work) or row.work < 0:
			return false
		if row.complete and row.kind == "bridge":
			if not row.get("low") is float or not row.get("high") is float or not is_finite(row.low) or not is_finite(row.high):
				return false
	return true
