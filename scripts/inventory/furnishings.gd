extends Node3D

const Items = preload("res://scripts/inventory/item_catalog.gd")
const Props = preload("res://scripts/inventory/prop_models.gd")
const Geo = preload("res://scripts/geometry.gd")
const MAX_PLACED := 120
const CHEST := "Baú de madeira"
const OPEN_RADIUS := 2.65

var game
var cursor: MeshInstance3D
var pending := "":
	set(value):
		pending = value
		set_process(not pending.is_empty())
		if is_instance_valid(cursor):
			cursor.visible = not pending.is_empty()
var records: Array[Dictionary] = []

func _ready() -> void:
	cursor = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = .35
	ring.outer_radius = .42
	cursor.mesh = ring
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color("#e8bd70")
	cursor.material_override = ink
	cursor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cursor)
	cursor.hide()
	set_process(false)

func _process(_delta: float) -> void:
	if game == null:
		return
	var tip := placement_point()
	cursor.position = Vector3(tip.x, game.terrain.height(tip.x, tip.z)+.09, tip.z)

func occupies(point: Vector2, clearance: float) -> bool:
	for record in records:
		var location: Vector3 = record.point
		var dims: Vector3 = Items.FURNITURE[record.item]
		if Vector2(location.x, location.z).distance_to(point) < maxf(dims.x, dims.z)*.52 + clearance:
			return true
	return false

func placement_point() -> Vector3:
	return game.player.position + game.player.facing*2.0

func confirm() -> String:
	var item := pending
	if not Items.FURNITURE.has(item):
		return "Escolha um móvel na mochila."
	if int(game.bag.get(item, 0)) <= 0:
		pending = ""
		return "Esse móvel acabou."
	if records.size() >= MAX_PLACED:
		return "Recolha um móvel antes de posicionar outro."
	var spot := placement_point()
	var dims: Vector3 = Items.FURNITURE[item]
	if item == "Barco de pesca" and not near_water(Vector2(spot.x,spot.z)):
		return "Escolha uma margem com água ao alcance."
	var margin := maxf(dims.x, dims.z)*.55
	var yaw: float = atan2(game.player.facing.x, game.player.facing.z)
	var low := INF
	var high := -INF
	for side: Vector2 in [Vector2.ZERO, Vector2(-.5,-.5), Vector2(-.5,.5), Vector2(.5,-.5), Vector2(.5,.5)]:
		var offset := (Vector2(dims.x, dims.z)*side).rotated(-yaw)
		var edge := Vector2(spot.x,spot.z)+offset
		if edge.x < 1.0 or edge.y < 1.0 or edge.x > game.terrain.SIZE-1.0 or edge.y > game.terrain.SIZE-1.0:
			return "Escolha um ponto dentro do mapa."
		if game.terrain.depth(edge.x,edge.y) > .07:
			return "Escolha terra firme para apoiar o móvel."
		var ground: float = game.terrain.height(edge.x,edge.y)
		low = minf(low, ground)
		high = maxf(high, ground)
	if high-low > .22:
		return "O móvel precisa de terreno mais plano."
	spot.y = high
	if occupies(Vector2(spot.x,spot.z), margin):
		return "Outro móvel ocupa esse espaço."
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := BoxShape3D.new()
	shape.size = dims + Vector3(.12,0,.12)
	query.shape = shape
	query.transform = Transform3D(Basis(Vector3.UP, yaw), spot+Vector3.UP*(dims.y*.5+.035))
	query.collision_mask = Geo.STRUCTURE_LAYER
	if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
		return "Outro objeto ocupa esse espaço."
	for person in game.society.people:
		if person.alive and is_instance_valid(person.actor) and person.actor.global_position.distance_to(spot) < margin+.35:
			return "Espere o morador sair desse espaço."
	add_prop(item, spot, yaw)
	game.bag[item] = int(game.bag[item])-1
	if game.bag[item] <= 0:
		game.bag.erase(item)
	pending = ""
	game.flora.invalidate()
	return "Posicionado · %s" % item

func near_water(point: Vector2) -> bool:
	for side in range(12):
		var shore := point+Vector2.from_angle(side*TAU/12.0)*4.0
		if game.terrain.depth(shore.x,shore.y) > .35:
			return true
	return false

func prop_in_reach(item: String, limit: float = 2.6) -> bool:
	return records.any(func(record): return record.item == item and game.player.position.distance_to(record.point) < limit)

func add_prop(item: String, point: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	add_child(root)
	root.position = point
	root.rotation.y = yaw
	Props.furniture(root, item)
	var record := {"item":item, "point":point, "yaw":yaw, "node":root}
	if item == CHEST:
		record["contents"] = {}
		set_lid(record, false, true)
	records.append(record)

func reclaim() -> String:
	var nearest := -1
	var distance := 2.6
	for i in records.size():
		var gap: float = game.player.position.distance_to(records[i].point)
		if gap < distance:
			nearest = i
			distance = gap
	if nearest < 0:
		return "Aproxime-se de um móvel que você posicionou."
	var record := records[nearest]
	if record.item == CHEST and not record.contents.is_empty():
		return "Esvazie o baú antes de recolhê-lo."
	remove_child(record.node)
	record.node.queue_free()
	records.remove_at(nearest)
	game.add_item(record.item)
	game.flora.invalidate()
	return "Recolhido · %s" % record.item

func snapshot() -> Array:
	var saved: Array = []
	for record in records:
		var entry := {"item":record.item, "point":record.point, "yaw":record.yaw}
		if record.item == CHEST:
			entry["contents"] = record.contents.duplicate()
		saved.append(entry)
	return saved

func restore(saved: Array) -> void:
	for record in records:
		remove_child(record.node)
		record.node.queue_free()
	records.clear()
	pending = ""
	for record in saved:
		if records.size() >= MAX_PLACED:
			break
		if not record is Dictionary or not Items.FURNITURE.has(record.get("item", "")):
			continue
		var point: Variant = record.get("point")
		var yaw: Variant = record.get("yaw", 0.0)
		if point is Vector3 and point.is_finite() and point.x>=0 and point.z>=0 and point.x<=game.terrain.SIZE and point.z<=game.terrain.SIZE and (yaw is float or yaw is int) and is_finite(float(yaw)):
			add_prop(record.item, point, float(yaw))
			if record.item == CHEST:
				var source: Variant = record.get("contents", {})
				if source is Dictionary:
					var contents: Dictionary = records[-1].contents
					for name in source:
						if name is String and not name.is_empty() and source[name] is int and source[name] > 0:
							contents[name] = source[name]


func chest_in_reach(record: Dictionary) -> bool:
	if record.is_empty() or not records.has(record) or record.item != CHEST or not is_instance_valid(record.node):
		return false
	var origin: Vector3 = game.player.position
	var delta: Vector3 = record.point - origin
	if absf(delta.y) > .9 or Vector2(delta.x, delta.z).length_squared() > OPEN_RADIUS * OPEN_RADIUS:
		return false
	var start := origin + Vector3.UP * .60
	var end: Vector3 = record.point + Vector3.UP * .60
	var query := PhysicsRayQueryParameters3D.create(start, end, Geo.STRUCTURE_LAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or record.node.is_ancestor_of(hit.collider)

func nearest_chest() -> Dictionary:
	var best: Dictionary = {}
	var min_distance := OPEN_RADIUS
	for record in records:
		if record.item != CHEST:
			continue
		var delta: Vector3 = record.point - game.player.position
		delta.y = 0
		var distance := delta.length()
		if distance >= min_distance or (distance > 1.15 and game.player.facing.dot(delta.normalized()) < .30):
			continue
		if chest_in_reach(record):
			best = record
			min_distance = distance
	return best

func set_lid(record: Dictionary, opened: bool, immediate: bool = false) -> void:
	var node: Node3D = record.get("node")
	if not is_instance_valid(node):
		return
	var players := node.find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	var player := players[0] as AnimationPlayer
	var action := "Chest_Opened" if opened else "Chest_Closed"
	if not immediate:
		action = "Chest_Open" if opened else "Chest_Close"
	if player.has_animation(action):
		player.play(action, .12 if not immediate else 0.0)
		if immediate:
			player.advance(0.0)

func transfer(record: Dictionary, item: String, requested: int, from_bag: bool) -> int:
	if requested <= 0 or item.is_empty() or not chest_in_reach(record):
		return 0
	var contents: Dictionary = record.contents
	var source: Dictionary = game.bag if from_bag else contents
	var destination: Dictionary = contents if from_bag else game.bag
	var amount := mini(requested, int(source.get(item, 0)))
	if amount <= 0:
		return 0
	var remaining := int(source[item]) - amount
	destination[item] = int(destination.get(item, 0)) + amount
	if remaining > 0:
		source[item] = remaining
	else:
		source.erase(item)
		if from_bag and Items.EQUIPMENT.has(item):
			var slot: String = Items.EQUIPMENT[item].slot
			if game.loadout.equipped.get(slot, "") == item:
				game.loadout.equipped.erase(slot)
				game.refresh_inventory_gear()
	return amount
